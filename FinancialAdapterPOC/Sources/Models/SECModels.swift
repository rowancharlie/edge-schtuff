import Foundation

// MARK: - SEC EDGAR API Response Models

/// Response from https://www.sec.gov/files/company_tickers.json
/// Structure: { "0": { "cik_str": 320193, "ticker": "AAPL", "title": "Apple Inc." }, ... }
public struct CompanyTickerEntry: Codable, Sendable {
    public let cikStr: Int
    public let ticker: String
    public let title: String

    enum CodingKeys: String, CodingKey {
        case cikStr = "cik_str"
        case ticker
        case title
    }
}

/// Parsed company info with zero-padded CIK.
public struct SECCompanyInfo: Sendable {
    public let cik: String
    public let ticker: String
    public let name: String

    /// CIK zero-padded to 10 digits for URL construction.
    public var paddedCIK: String {
        String(repeating: "0", count: max(0, 10 - cik.count)) + cik
    }
}

/// Response from https://data.sec.gov/submissions/CIK{padded}.json
public struct CompanySubmissions: Codable, Sendable {
    public let cik: String
    public let entityType: String?
    public let name: String?
    public let filings: FilingsWrapper

    public struct FilingsWrapper: Codable, Sendable {
        public let recent: RecentFilings
    }

    /// SEC returns parallel arrays, not an array of objects.
    public struct RecentFilings: Codable, Sendable {
        public let accessionNumber: [String]
        public let filingDate: [String]
        public let form: [String]
        public let primaryDocument: [String]
        public let primaryDocDescription: [String]?
    }
}

/// A single SEC filing parsed from parallel arrays.
public struct SECFiling: Sendable {
    public let accessionNumber: String
    public let filingDate: String
    public let form: String
    public let primaryDocument: String

    /// Accession number with hyphens stripped for URL paths.
    public var accessionNoDashes: String {
        accessionNumber.replacingOccurrences(of: "-", with: "")
    }
}

/// Response from filing -index.json endpoint.
public struct FilingIndex: Codable, Sendable {
    public let directory: FilingDirectory

    public struct FilingDirectory: Codable, Sendable {
        public let item: [FilingItem]
    }

    public struct FilingItem: Codable, Sendable {
        public let name: String
        public let type: String?
    }
}

/// A fetched earnings press release.
public struct SECEarningsRelease: Sendable {
    public let ticker: String
    public let filingDate: String
    public let plainText: String
    public let accessionNumber: String
}

// MARK: - XBRL Models

/// Response from https://data.sec.gov/api/xbrl/companyconcept/CIK{padded}/us-gaap/{concept}.json
public struct XBRLCompanyConcept: Codable, Sendable {
    public let entityName: String?
    public let units: [String: [XBRLUnit]]

    public struct XBRLUnit: Codable, Sendable {
        public let end: String?       // period end date
        public let val: Double
        public let form: String?
        public let filed: String?
        public let fp: String?         // fiscal period (Q1, Q2, Q3, FY)
        public let fy: Int?            // fiscal year
        public let frame: String?      // e.g. "CY2024Q4I"
    }
}

/// A single quarterly financial data point.
public struct XBRLDataPoint: Sendable, Identifiable {
    public let id: String  // e.g. "2025-Q1"
    public let periodEnd: String
    public let value: Double
    public let fiscalPeriod: String  // Q1, Q2, Q3, FY
    public let fiscalYear: Int
    public let filed: String
}

/// Historical financial data for a company from XBRL.
public struct XBRLFinancials: Sendable {
    public let ticker: String
    public let companyName: String
    public let eps: [XBRLDataPoint]
    public let revenue: [XBRLDataPoint]
    public let netIncome: [XBRLDataPoint]
}
