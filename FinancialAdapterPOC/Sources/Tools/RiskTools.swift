import FoundationModels

// MARK: - Portfolio Risk Data Tools (Phase 3)

/// Tool that provides the model with portfolio holdings enriched with risk-relevant data.
public struct FetchPortfolioRiskDataTool: Tool {
    public let name = "fetchPortfolioRiskData"
    public let description = "Returns the user's portfolio holdings with risk-relevant data including sector classification, beta, volatility, and correlation metrics."

    @Generable
    public struct Arguments {
        @Guide(description: "Optional filter by account type: 'all', 'retirement', 'taxable'")
        @Guide(.anyOf(["all", "retirement", "taxable"]))
        public let accountType: String
    }

    public init() {}

    public func call(arguments: Arguments) async throws -> String {
        return MockRiskData.portfolioRiskProfile
    }
}

// MARK: - Mock Risk Data

/// Mock portfolio data enriched with risk metrics for each holding.
public enum MockRiskData {

    /// Holdings with sector, beta, volatility, and weight data.
    public static let holdings: [RiskHolding] = [
        RiskHolding(ticker: "AAPL", company: "Apple Inc.", sector: "Technology", weight: 14.2, beta: 1.24, volatility: 26.3, peRatio: 31.2, marketCap: "3.4T"),
        RiskHolding(ticker: "NVDA", company: "NVIDIA Corp.", sector: "Technology", weight: 11.8, beta: 1.72, volatility: 52.1, peRatio: 65.8, marketCap: "3.0T"),
        RiskHolding(ticker: "MSFT", company: "Microsoft Corp.", sector: "Technology", weight: 9.1, beta: 0.92, volatility: 24.8, peRatio: 34.5, marketCap: "3.1T"),
        RiskHolding(ticker: "GOOGL", company: "Alphabet Inc.", sector: "Technology", weight: 5.3, beta: 1.08, volatility: 30.2, peRatio: 24.1, marketCap: "2.1T"),
        RiskHolding(ticker: "AMZN", company: "Amazon.com Inc.", sector: "Consumer Discretionary", weight: 4.7, beta: 1.15, volatility: 33.4, peRatio: 42.3, marketCap: "2.0T"),
        RiskHolding(ticker: "BRK.B", company: "Berkshire Hathaway", sector: "Financials", weight: 6.5, beta: 0.55, volatility: 18.2, peRatio: 21.8, marketCap: "880B"),
        RiskHolding(ticker: "JPM", company: "JPMorgan Chase", sector: "Financials", weight: 3.8, beta: 1.12, volatility: 27.5, peRatio: 12.1, marketCap: "620B"),
        RiskHolding(ticker: "UNH", company: "UnitedHealth Group", sector: "Healthcare", weight: 2.9, beta: 0.74, volatility: 22.1, peRatio: 19.8, marketCap: "460B"),
        RiskHolding(ticker: "SPY", company: "S&P 500 ETF", sector: "Broad Market ETF", weight: 8.2, beta: 1.00, volatility: 18.5, peRatio: 22.0, marketCap: "ETF"),
        RiskHolding(ticker: "QQQ", company: "Nasdaq-100 ETF", sector: "Tech-Heavy ETF", weight: 5.6, beta: 1.18, volatility: 24.0, peRatio: 30.0, marketCap: "ETF"),
        RiskHolding(ticker: "BND", company: "Vanguard Bond ETF", sector: "Fixed Income ETF", weight: 7.1, beta: -0.05, volatility: 6.2, peRatio: 0, marketCap: "ETF"),
        RiskHolding(ticker: "TLT", company: "iShares 20+ Yr Treasury", sector: "Fixed Income ETF", weight: 4.3, beta: -0.30, volatility: 16.8, peRatio: 0, marketCap: "ETF"),
        RiskHolding(ticker: "VWO", company: "Vanguard EM ETF", sector: "Intl Emerging ETF", weight: 2.1, beta: 0.82, volatility: 20.5, peRatio: 14.2, marketCap: "ETF"),
        RiskHolding(ticker: "GLD", company: "SPDR Gold Trust", sector: "Commodities", weight: 5.4, beta: 0.05, volatility: 14.3, peRatio: 0, marketCap: "ETF"),
        RiskHolding(ticker: "VNQ", company: "Vanguard Real Estate ETF", sector: "Real Estate ETF", weight: 3.2, beta: 0.88, volatility: 22.6, peRatio: 35.0, marketCap: "ETF"),
        RiskHolding(ticker: "XOM", company: "Exxon Mobil Corp.", sector: "Energy", weight: 2.6, beta: 0.85, volatility: 25.0, peRatio: 13.5, marketCap: "480B"),
        RiskHolding(ticker: "COST", company: "Costco Wholesale", sector: "Consumer Staples", weight: 1.8, beta: 0.75, volatility: 21.0, peRatio: 50.2, marketCap: "370B"),
        RiskHolding(ticker: "PG", company: "Procter & Gamble", sector: "Consumer Staples", weight: 1.4, beta: 0.42, volatility: 15.3, peRatio: 25.8, marketCap: "380B"),
    ]

    /// Sector concentration summary.
    public static let sectorBreakdown: [(sector: String, weight: Double)] = [
        ("Technology", 40.4),
        ("Broad Market ETF", 8.2),
        ("Fixed Income ETF", 11.4),
        ("Financials", 10.3),
        ("Commodities", 5.4),
        ("Consumer Discretionary", 4.7),
        ("Consumer Staples", 3.2),
        ("Real Estate ETF", 3.2),
        ("Healthcare", 2.9),
        ("Energy", 2.6),
        ("Tech-Heavy ETF", 5.6),
        ("Intl Emerging ETF", 2.1),
    ]

    /// Pre-formatted risk profile for the model.
    public static let portfolioRiskProfile = """
    Portfolio Risk Profile — Meridian Family Trust
    Total Value: $12,847,500 | 18 Holdings | Last Rebalanced: 2025-08-22

    HOLDINGS WITH RISK METRICS:
    | Ticker | Sector                | Weight | Beta  | 30d Vol | P/E   |
    |--------|-----------------------|--------|-------|---------|-------|
    | AAPL   | Technology            | 14.2%  | 1.24  | 26.3%   | 31.2  |
    | NVDA   | Technology            | 11.8%  | 1.72  | 52.1%   | 65.8  |
    | MSFT   | Technology            | 9.1%   | 0.92  | 24.8%   | 34.5  |
    | GOOGL  | Technology            | 5.3%   | 1.08  | 30.2%   | 24.1  |
    | AMZN   | Consumer Discretionary| 4.7%   | 1.15  | 33.4%   | 42.3  |
    | BRK.B  | Financials            | 6.5%   | 0.55  | 18.2%   | 21.8  |
    | JPM    | Financials            | 3.8%   | 1.12  | 27.5%   | 12.1  |
    | UNH    | Healthcare            | 2.9%   | 0.74  | 22.1%   | 19.8  |
    | SPY    | Broad Market ETF      | 8.2%   | 1.00  | 18.5%   | 22.0  |
    | QQQ    | Tech-Heavy ETF        | 5.6%   | 1.18  | 24.0%   | 30.0  |
    | BND    | Fixed Income ETF      | 7.1%   | -0.05 | 6.2%    | N/A   |
    | TLT    | Fixed Income ETF      | 4.3%   | -0.30 | 16.8%   | N/A   |
    | VWO    | Intl Emerging ETF     | 2.1%   | 0.82  | 20.5%   | 14.2  |
    | GLD    | Commodities           | 5.4%   | 0.05  | 14.3%   | N/A   |
    | VNQ    | Real Estate ETF       | 3.2%   | 0.88  | 22.6%   | 35.0  |
    | XOM    | Energy                | 2.6%   | 0.85  | 25.0%   | 13.5  |
    | COST   | Consumer Staples      | 1.8%   | 0.75  | 21.0%   | 50.2  |
    | PG     | Consumer Staples      | 1.4%   | 0.42  | 15.3%   | 25.8  |

    SECTOR CONCENTRATION:
    Technology: 40.4% (AAPL 14.2%, NVDA 11.8%, MSFT 9.1%, GOOGL 5.3%)
    Financials: 10.3% (BRK.B 6.5%, JPM 3.8%)
    Fixed Income: 11.4% (BND 7.1%, TLT 4.3%)
    Broad Market: 13.8% (SPY 8.2%, QQQ 5.6%)
    Other: 24.1%

    KEY RISK METRICS:
    - Portfolio Beta: 0.95 (weighted average)
    - Weighted Avg Volatility: 25.8%
    - Top 2 Holdings: 26.0% of portfolio (AAPL + NVDA)
    - Top 5 Holdings: 49.1% of portfolio
    - Tech Sector Exposure: 40.4% (direct) + 5.6% (QQQ overlap) = ~46%
    - Fixed Income: 11.4% vs 16.0% target (underweight)
    - International Exposure: 2.1% (very low diversification)
    - Correlation: AAPL-NVDA 0.72, AAPL-MSFT 0.81, NVDA-QQQ 0.89

    NOTES:
    - NVDA has exceptionally high volatility (52.1%) and beta (1.72)
    - Portfolio is heavily concentrated in US large-cap tech
    - Bond allocation significantly below target
    - Very limited international diversification
    - High correlation among top holdings amplifies concentration risk
    """
}

/// A single holding with risk-relevant data.
public struct RiskHolding: Sendable {
    public let ticker: String
    public let company: String
    public let sector: String
    public let weight: Double
    public let beta: Double
    public let volatility: Double
    public let peRatio: Double
    public let marketCap: String
}
