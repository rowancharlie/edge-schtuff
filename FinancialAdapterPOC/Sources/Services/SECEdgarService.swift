import Foundation

// MARK: - SEC EDGAR Service

/// Actor-based service for fetching financial data from SEC EDGAR.
/// Free, no auth required. Rate-limited to 10 req/sec per SEC policy.
public actor SECEdgarService {

    public static let shared = SECEdgarService()

    private static let userAgent = "FinancialAdapterPOC research@example.com"
    private static let minInterval: Duration = .milliseconds(150)

    // In-memory caches
    private var tickerMap: [String: SECCompanyInfo]?
    private var filingsCache: [String: [SECFiling]] = [:]
    private var documentCache: [String: String] = [:]  // accession -> plain text
    private var xbrlCache: [String: XBRLFinancials] = [:]

    // Rate limiting
    private var lastRequestTime: ContinuousClock.Instant?

    public init() {}

    // MARK: - Public API

    /// Look up a company by ticker symbol.
    public func lookupCompany(ticker: String) async throws -> SECCompanyInfo? {
        let map = try await loadTickerMap()
        return map[ticker.uppercased()]
    }

    /// Fetch recent 8-K filings (earnings releases) for a ticker.
    public func fetchEarningsFilings(ticker: String, limit: Int = 8) async throws -> [SECFiling] {
        let upperTicker = ticker.uppercased()
        if let cached = filingsCache[upperTicker] {
            return cached
        }

        guard let company = try await lookupCompany(ticker: upperTicker) else {
            throw SECEdgarError.tickerNotFound(upperTicker)
        }

        let url = URL(string: "https://data.sec.gov/submissions/CIK\(company.paddedCIK).json")!
        let data = try await throttledFetch(url: url)
        let submissions = try JSONDecoder().decode(CompanySubmissions.self, from: data)

        let recent = submissions.filings.recent
        var filings: [SECFiling] = []

        for i in 0..<recent.accessionNumber.count {
            guard recent.form[i] == "8-K" else { continue }
            filings.append(SECFiling(
                accessionNumber: recent.accessionNumber[i],
                filingDate: recent.filingDate[i],
                form: recent.form[i],
                primaryDocument: recent.primaryDocument[i]
            ))
            if filings.count >= limit { break }
        }

        filingsCache[upperTicker] = filings
        return filings
    }

    /// Fetch and parse an earnings press release (Exhibit 99.1) from an 8-K filing.
    public func fetchEarningsRelease(ticker: String, filing: SECFiling) async throws -> SECEarningsRelease {
        let cacheKey = filing.accessionNumber
        if let cached = documentCache[cacheKey] {
            return SECEarningsRelease(
                ticker: ticker.uppercased(),
                filingDate: filing.filingDate,
                plainText: cached,
                accessionNumber: filing.accessionNumber
            )
        }

        guard let company = try await lookupCompany(ticker: ticker) else {
            throw SECEdgarError.tickerNotFound(ticker)
        }

        // Try to find Exhibit 99.1 in the filing index
        let exhibit = try await findExhibit(company: company, filing: filing)

        // Fetch the exhibit document
        let docURL = URL(string: "https://www.sec.gov/Archives/edgar/data/\(company.cik)/\(filing.accessionNoDashes)/\(exhibit)")!
        let htmlData = try await throttledFetch(url: docURL)

        guard let html = String(data: htmlData, encoding: .utf8) ?? String(data: htmlData, encoding: .ascii) else {
            throw SECEdgarError.parseError("Could not decode document as text")
        }

        let plainText = HTMLTextExtractor.extractText(from: html)
        documentCache[cacheKey] = plainText

        return SECEarningsRelease(
            ticker: ticker.uppercased(),
            filingDate: filing.filingDate,
            plainText: plainText,
            accessionNumber: filing.accessionNumber
        )
    }

    /// Fetch the most recent earnings press release for a ticker.
    public func fetchLatestEarningsRelease(ticker: String) async throws -> SECEarningsRelease {
        let filings = try await fetchEarningsFilings(ticker: ticker)
        guard let latest = filings.first else {
            throw SECEdgarError.noFilingsFound(ticker)
        }
        return try await fetchEarningsRelease(ticker: ticker, filing: latest)
    }

    /// Fetch XBRL financial data (EPS, Revenue, Net Income) for a ticker.
    public func fetchFinancials(ticker: String) async throws -> XBRLFinancials {
        let upperTicker = ticker.uppercased()
        if let cached = xbrlCache[upperTicker] {
            return cached
        }

        guard let company = try await lookupCompany(ticker: upperTicker) else {
            throw SECEdgarError.tickerNotFound(upperTicker)
        }

        let paddedCIK = company.paddedCIK

        // Try multiple concept names for revenue since companies use different tags
        let eps = try await fetchXBRLConcept(paddedCIK: paddedCIK, concepts: [
            "EarningsPerShareDiluted", "EarningsPerShareBasic",
        ])
        let revenue = try await fetchXBRLConcept(paddedCIK: paddedCIK, concepts: [
            "RevenueFromContractWithCustomerExcludingAssessedTax",
            "Revenues",
            "SalesRevenueNet",
            "RevenueFromContractWithCustomerIncludingAssessedTax",
        ])
        let netIncome = try await fetchXBRLConcept(paddedCIK: paddedCIK, concepts: [
            "NetIncomeLoss",
        ])

        let financials = XBRLFinancials(
            ticker: upperTicker,
            companyName: company.name,
            eps: filterQuarterlyData(eps),
            revenue: filterQuarterlyData(revenue),
            netIncome: filterQuarterlyData(netIncome)
        )

        xbrlCache[upperTicker] = financials
        return financials
    }

    /// Check if we can reach SEC EDGAR.
    public func isAvailable() async -> Bool {
        do {
            let url = URL(string: "https://data.sec.gov")!
            var request = URLRequest(url: url)
            request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
            request.httpMethod = "HEAD"
            request.timeoutInterval = 5
            let (_, response) = try await URLSession.shared.data(for: request)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }

    // MARK: - Private Helpers

    private func loadTickerMap() async throws -> [String: SECCompanyInfo] {
        if let cached = tickerMap { return cached }

        let url = URL(string: "https://www.sec.gov/files/company_tickers.json")!
        let data = try await throttledFetch(url: url)

        let entries = try JSONDecoder().decode([String: CompanyTickerEntry].self, from: data)
        var map: [String: SECCompanyInfo] = [:]
        for (_, entry) in entries {
            map[entry.ticker.uppercased()] = SECCompanyInfo(
                cik: String(entry.cikStr),
                ticker: entry.ticker.uppercased(),
                name: entry.title
            )
        }

        tickerMap = map
        return map
    }

    private func findExhibit(company: SECCompanyInfo, filing: SECFiling) async throws -> String {
        let indexURL = URL(string: "https://www.sec.gov/Archives/edgar/data/\(company.cik)/\(filing.accessionNoDashes)/\(filing.accessionNumber)-index.json")!

        do {
            let data = try await throttledFetch(url: indexURL)
            let index = try JSONDecoder().decode(FilingIndex.self, from: data)

            // Look for Exhibit 99.1 (the press release)
            for item in index.directory.item {
                let name = item.name.lowercased()
                if name.contains("ex99") || name.contains("exhibit99") || name.contains("ex-99") ||
                   name.contains("pressrelease") || name.contains("press-release") {
                    return item.name
                }
            }

            // Fallback: look for any .htm file that's not the 8-K itself
            for item in index.directory.item {
                let name = item.name.lowercased()
                if (name.hasSuffix(".htm") || name.hasSuffix(".html")) && !name.contains("index") {
                    if name != filing.primaryDocument.lowercased() {
                        return item.name
                    }
                }
            }
        } catch {
            // Index endpoint might not exist in expected format — fall back to primary document
        }

        // Last resort: use the primary document
        return filing.primaryDocument
    }

    private func fetchXBRLConcept(paddedCIK: String, concepts: [String]) async throws -> [XBRLCompanyConcept.XBRLUnit] {
        for concept in concepts {
            let url = URL(string: "https://data.sec.gov/api/xbrl/companyconcept/CIK\(paddedCIK)/us-gaap/\(concept).json")!
            do {
                let data = try await throttledFetch(url: url)
                let response = try JSONDecoder().decode(XBRLCompanyConcept.self, from: data)
                // Try USD first, then USD/shares (for EPS)
                if let units = response.units["USD"], !units.isEmpty {
                    return units
                }
                if let units = response.units["USD/shares"], !units.isEmpty {
                    return units
                }
            } catch {
                continue  // Try next concept name
            }
        }
        return []
    }

    /// Filter XBRL data to quarterly 10-Q/10-K entries, deduplicated, sorted by date.
    private func filterQuarterlyData(_ units: [XBRLCompanyConcept.XBRLUnit]) -> [XBRLDataPoint] {
        var seen = Set<String>()
        var points: [XBRLDataPoint] = []

        for unit in units {
            guard let fp = unit.fp, let fy = unit.fy, let end = unit.end, let filed = unit.filed else { continue }
            // Only include quarterly (10-Q) and annual (10-K) filings
            guard let form = unit.form, (form == "10-Q" || form == "10-K") else { continue }
            // Deduplicate by fiscal year + period (the SEC often returns
            // multiple rows for the same period with different frame values)
            let key = "\(fy)-\(fp)"
            guard !seen.contains(key) else { continue }
            seen.insert(key)

            points.append(XBRLDataPoint(
                id: key,
                periodEnd: end,
                value: unit.val,
                fiscalPeriod: fp,
                fiscalYear: fy,
                filed: filed
            ))
        }

        // Sort by fiscal year and period
        return points.sorted { a, b in
            if a.fiscalYear != b.fiscalYear { return a.fiscalYear < b.fiscalYear }
            return a.periodEnd < b.periodEnd
        }
    }

    /// Rate-limited HTTP fetch with required User-Agent header.
    private func throttledFetch(url: URL) async throws -> Data {
        if let last = lastRequestTime {
            let elapsed = ContinuousClock.now - last
            if elapsed < Self.minInterval {
                try await Task.sleep(for: Self.minInterval - elapsed)
            }
        }
        lastRequestTime = .now

        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw SECEdgarError.networkError("Invalid response")
        }
        guard http.statusCode == 200 else {
            throw SECEdgarError.httpError(http.statusCode, url.absoluteString)
        }

        return data
    }
}

// MARK: - Errors

public enum SECEdgarError: Error, LocalizedError {
    case tickerNotFound(String)
    case noFilingsFound(String)
    case parseError(String)
    case networkError(String)
    case httpError(Int, String)

    public var errorDescription: String? {
        switch self {
        case .tickerNotFound(let ticker):
            "Ticker '\(ticker)' not found in SEC EDGAR."
        case .noFilingsFound(let ticker):
            "No 8-K filings found for \(ticker)."
        case .parseError(let detail):
            "Failed to parse SEC document: \(detail)"
        case .networkError(let detail):
            "Network error: \(detail)"
        case .httpError(let code, let url):
            "SEC EDGAR returned HTTP \(code) for \(url)"
        }
    }
}
