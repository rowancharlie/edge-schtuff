import FoundationModels

// MARK: - Earnings Transcript Tools (Phase 2)

/// Tool that provides the model with earnings press release text.
/// Fetches real data from SEC EDGAR, falls back to mock data if offline.
public struct FetchEarningsTranscriptTool: Tool {
    public let name = "fetchEarningsTranscript"
    public let description = "Returns an earnings press release for a given company ticker. Fetches real data from SEC EDGAR (8-K Exhibit 99.1). Works with any publicly traded US company."

    @Generable
    public struct Arguments {
        @Guide(description: "Stock ticker symbol (e.g. AAPL, NVDA, MSFT, GOOGL, AMZN)")
        public let ticker: String
    }

    public init() {}

    public func call(arguments: Arguments) async throws -> String {
        let ticker = arguments.ticker.uppercased()

        // Try SEC EDGAR first
        do {
            let release = try await SECEdgarService.shared.fetchLatestEarningsRelease(ticker: ticker)
            let truncated = HTMLTextExtractor.truncateForContext(release.plainText)
            return "\(ticker) — 8-K filed \(release.filingDate)\n\n\(truncated)"
        } catch {
            // Fall back to mock data for known tickers
            let mockText = MockEarningsData.transcript(for: ticker)
            if !mockText.starts(with: "No transcript") {
                return "[Offline — using mock data]\n\n\(mockText)"
            }
            return "Could not fetch earnings data for \(ticker): \(error.localizedDescription)"
        }
    }
}

// MARK: - Data Source Tracking

/// Tracks whether data came from EDGAR or mock.
public enum EarningsDataSource: Sendable {
    case edgar(filingDate: String, accession: String)
    case mock
    case unavailable
}

// MARK: - Mock Earnings Transcripts

/// Mock earnings call transcript excerpts for three major companies.
/// Each is ~300-400 words, used as offline fallback data.
public enum MockEarningsData {

    public static let availableTickers = ["AAPL", "NVDA", "MSFT"]

    public static let aaplTranscript = """
    Apple Inc. (AAPL) — Q1 FY2026 Earnings Call Transcript (Excerpt)
    CEO Tim Cook, CFO Kevan Parekh

    Tim Cook: Good afternoon. We're thrilled to report an outstanding quarter. Revenue came in at \
    $94.9 billion, up 5% year-over-year, setting an all-time Q1 record. iPhone revenue was $46.2 \
    billion, driven by exceptionally strong demand for the iPhone 16 Pro models, particularly in \
    emerging markets where we saw double-digit growth.

    Our Services business reached a new all-time record of $24.2 billion, up 14% year-over-year. \
    We now have over 1 billion paid subscriptions across our platform. Apple Intelligence features \
    launched across all our newest devices have driven meaningful upgrade cycles.

    Kevan Parekh: Earnings per share came in at $1.64, beating consensus estimates of $1.58. Gross \
    margin expanded to 46.9%, up 70 basis points from the year-ago quarter, reflecting favorable \
    product mix and services growth.

    We returned $29 billion to shareholders through dividends and buybacks this quarter. Our board \
    has authorized an additional $100 billion share repurchase program.

    Looking ahead, we are raising our Q2 revenue guidance to $89-93 billion, above the prior \
    consensus of $87.5 billion. We expect gross margin between 46.5% and 47.5%. We see continued \
    strength in iPhone and Services, with Apple Intelligence as a significant tailwind for upgrades.

    Tim Cook: We're investing heavily in AI infrastructure. Our on-device intelligence approach is \
    resonating with privacy-conscious consumers, and we see this as a multi-year growth driver. We \
    opened two new retail stores in India and three in China this quarter, reflecting our commitment \
    to geographic expansion.

    Risks we're monitoring include currency headwinds from a strong dollar and potential supply \
    chain constraints in memory components. However, we believe our diversified supplier base \
    positions us well to navigate any disruptions.
    """

    public static let nvdaTranscript = """
    NVIDIA Corporation (NVDA) — Q4 FY2025 Earnings Call Transcript (Excerpt)
    CEO Jensen Huang, CFO Colette Kress

    Jensen Huang: Thank you. NVIDIA delivered a record quarter that exceeded all expectations. \
    Revenue reached $35.1 billion, up an extraordinary 122% year-over-year. The AI revolution is \
    in full swing, and NVIDIA is at the center of it.

    Data Center revenue hit $30.8 billion, up 158% year-over-year, driven by unprecedented demand \
    for Hopper and Blackwell GPU architectures. Every major cloud provider, sovereign AI initiative, \
    and enterprise is building NVIDIA-accelerated infrastructure.

    Colette Kress: Earnings per share were $0.89, significantly beating the consensus estimate of \
    $0.74. Gross margin was 73.0%, reflecting the premium value of our Blackwell platform. \
    Operating income reached $21.9 billion, with an operating margin of 62.4%.

    We are raising full-year guidance substantially. For Q1 FY2026, we expect revenue of $43 \
    billion, plus or minus 2%, well above the consensus of $38.5 billion. This reflects the \
    Blackwell architecture ramp and continued Hopper demand.

    Jensen Huang: The Blackwell platform is ramping faster than any product in our history. We \
    shipped over 200,000 Blackwell GPUs this quarter and expect to double that next quarter. \
    Sovereign AI is a new growth vector — 15 countries have committed to building national AI \
    infrastructure using NVIDIA platforms.

    Our automotive revenue grew 55% to $570 million as autonomous driving platforms gained \
    traction. NVIDIA DRIVE is now designed into vehicles from 25 manufacturers.

    The risks include geopolitical export restrictions affecting China revenue, which declined 12% \
    year-over-year. We're also monitoring supply constraints on CoWoS advanced packaging. However, \
    total addressable demand continues to significantly exceed supply, and we expect this dynamic \
    to persist through FY2026.
    """

    public static let msftTranscript = """
    Microsoft Corporation (MSFT) — Q2 FY2026 Earnings Call Transcript (Excerpt)
    CEO Satya Nadella, CFO Amy Hood

    Satya Nadella: Good afternoon. Microsoft delivered solid results this quarter with revenue of \
    $62.0 billion, up 12% year-over-year. Our Intelligent Cloud segment continues to be the growth \
    engine, and we're seeing AI adoption across every customer segment.

    Azure and other cloud services revenue grew 29%, though this was a deceleration from 34% in \
    the prior quarter. The slowdown reflects the natural maturation of some large enterprise \
    migrations, but AI services within Azure grew over 70% and now represent 13 percentage points \
    of Azure growth.

    Amy Hood: Earnings per share were $3.23, in line with consensus estimates of $3.22. Gross \
    margin was 69.4%, down 40 basis points year-over-year due to higher infrastructure costs \
    associated with AI capacity buildout.

    Operating income was $24.3 billion, with an operating margin of 39.2%. Free cash flow was \
    $18.7 billion. We returned $9.8 billion to shareholders through dividends and buybacks.

    For Q3, we are maintaining our guidance range of $63.0-64.2 billion in revenue. We expect \
    Azure growth to reaccelerate to 31-32% as new AI capacity comes online. Operating margins \
    should remain in the 39-40% range.

    Satya Nadella: Copilot adoption is accelerating. Microsoft 365 Copilot now has over 700,000 \
    paying organizations, up from 400,000 last quarter. GitHub Copilot surpassed 1.8 million \
    paid subscribers. We're seeing AI shift from experimentation to production deployment.

    Productivity and Business Processes revenue was $28.3 billion, up 14%. LinkedIn revenue \
    growth reaccelerated to 9% as AI-driven features boosted engagement. Gaming revenue was \
    flat at $5.6 billion as the Activision Blizzard integration normalizes.

    We continue to monitor competitive dynamics in cloud AI, particularly around open-source \
    models. Our strategy is to offer customers the broadest model selection through Azure AI, \
    while differentiating on enterprise integration and security.
    """

    /// Returns the transcript for a given ticker, or a fallback message.
    public static func transcript(for ticker: String) -> String {
        switch ticker {
        case "AAPL": aaplTranscript
        case "NVDA": nvdaTranscript
        case "MSFT": msftTranscript
        default: "No transcript available for \(ticker)."
        }
    }

    /// Summary data for each ticker for test verification.
    public static let transcriptSummaries: [(ticker: String, revenue: String, sentiment: String)] = [
        ("AAPL", "$94.9 billion", "bullish"),
        ("NVDA", "$35.1 billion", "bullish"),
        ("MSFT", "$62.0 billion", "neutral"),
    ]
}
