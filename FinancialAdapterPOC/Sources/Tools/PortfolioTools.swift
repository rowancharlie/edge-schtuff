import FoundationModels

// MARK: - Portfolio Data Tools (Phase 1)

/// Tool that provides the model with current portfolio holdings and target allocations.
public struct FetchPortfolioTool: Tool {
    public let name = "fetchPortfolio"
    public let description = "Returns the user's current portfolio holdings with ticker, company name, current allocation percentage, and target allocation percentage."

    @Generable
    public struct Arguments {
        @Guide(description: "Optional filter by account type: 'all', 'retirement', 'taxable'")
        @Guide(.anyOf(["all", "retirement", "taxable"]))
        public let accountType: String
    }

    public init() {}

    public func call(arguments: Arguments) async throws -> String {
        switch arguments.accountType {
        case "retirement":
            return MockPortfolioData.retirementPortfolio
        case "taxable":
            return MockPortfolioData.taxablePortfolio
        default:
            return MockPortfolioData.allPortfolio
        }
    }
}

// MARK: - Mock Portfolio Data (High-Net-Worth Investor)

/// Mock data for a high-net-worth investor (~$12.8M across accounts).
/// Retirement account is more conservative; taxable is growth-tilted with tax-loss harvesting opportunities.
public enum MockPortfolioData {

    public static let allPortfolio = """
    Portfolio Holdings (all accounts) — Client: Meridian Family Trust
    Total portfolio value: $12,847,500
    Last rebalanced: 2025-08-22

    | Ticker | Company                  | Current % | Target % | Value         |
    |--------|--------------------------|-----------|----------|---------------|
    | AAPL   | Apple Inc.               | 14.2      | 10.0     | $1,824,345    |
    | NVDA   | NVIDIA Corp.             | 11.8      | 8.0      | $1,516,005    |
    | MSFT   | Microsoft Corp.          | 9.1       | 10.0     | $1,169,122    |
    | GOOGL  | Alphabet Inc.            | 5.3       | 6.0      | $680,918      |
    | AMZN   | Amazon.com Inc.          | 4.7       | 5.0      | $603,833      |
    | BRK.B  | Berkshire Hathaway       | 6.5       | 5.0      | $835,088      |
    | JPM    | JPMorgan Chase & Co.     | 3.8       | 4.0      | $488,205      |
    | UNH    | UnitedHealth Group       | 2.9       | 4.0      | $372,578      |
    | SPY    | S&P 500 ETF              | 8.2       | 12.0     | $1,053,495    |
    | QQQ    | Nasdaq-100 ETF           | 5.6       | 4.0      | $719,460      |
    | BND    | Vanguard Bond ETF        | 7.1       | 10.0     | $912,173      |
    | TLT    | iShares 20+ Year Treasury| 4.3       | 6.0      | $552,443      |
    | VWO    | Vanguard EM ETF          | 2.1       | 3.0      | $269,798      |
    | GLD    | SPDR Gold Trust          | 5.4       | 4.0      | $693,765      |
    | VNQ    | Vanguard Real Estate ETF | 3.2       | 3.0      | $411,120      |
    | XOM    | Exxon Mobil Corp.        | 2.6       | 2.0      | $334,035      |
    | COST   | Costco Wholesale         | 1.8       | 1.5      | $231,255      |
    | PG     | Procter & Gamble         | 1.4       | 2.5      | $179,865      |

    Notes: AAPL and NVDA positions have grown significantly since last rebalance due to AI rally.
    Unrealized gains on AAPL: +$612,000 (long-term), NVDA: +$489,000 (short-term).
    Bond allocation 11.4% vs 16.0% target — underweight fixed income.
    """

    public static let retirementPortfolio = """
    Portfolio Holdings (retirement accounts) — Client: Meridian Family Trust
    Account: SEP-IRA + Solo 401(k)
    Total value: $5,230,000
    Last rebalanced: 2025-08-22

    | Ticker | Company                  | Current % | Target % | Value         |
    |--------|--------------------------|-----------|----------|---------------|
    | SPY    | S&P 500 ETF              | 18.5      | 20.0     | $967,550      |
    | MSFT   | Microsoft Corp.          | 12.3      | 10.0     | $643,290      |
    | BND    | Vanguard Bond ETF        | 14.8      | 18.0     | $774,040      |
    | TLT    | iShares 20+ Year Treasury| 8.2       | 10.0     | $428,860      |
    | GOOGL  | Alphabet Inc.            | 6.1       | 6.0      | $319,030      |
    | JPM    | JPMorgan Chase & Co.     | 5.4       | 5.0      | $282,420      |
    | UNH    | UnitedHealth Group       | 4.8       | 6.0      | $251,040      |
    | VWO    | Vanguard EM ETF          | 3.9       | 5.0      | $203,970      |
    | GLD    | SPDR Gold Trust          | 7.2       | 5.0      | $376,560      |
    | AGG    | iShares Core Agg Bond    | 6.5       | 8.0      | $339,950      |
    | VNQ    | Vanguard Real Estate ETF | 4.1       | 4.0      | $214,430      |
    | PG     | Procter & Gamble         | 3.7       | 3.0      | $193,510      |
    | ABBV   | AbbVie Inc.              | 4.5       | 0.0      | $235,350      |

    Notes: No tax consequences for rebalancing within retirement accounts.
    ABBV was an opportunistic buy — no target allocation assigned.
    Fixed income (BND+TLT+AGG) at 29.5% vs 36.0% target — significantly underweight.
    """

    public static let taxablePortfolio = """
    Portfolio Holdings (taxable accounts) — Client: Meridian Family Trust
    Account: Individual brokerage + Joint brokerage
    Total value: $7,617,500
    Last rebalanced: 2025-08-22

    | Ticker | Company                  | Current % | Target % | Value     | Unrealized G/L  | Holding Period |
    |--------|--------------------------|-----------|----------|-----------|------------------|----------------|
    | AAPL   | Apple Inc.               | 24.0      | 15.0     | $1,828,200| +$612,000        | Long-term      |
    | NVDA   | NVIDIA Corp.             | 19.9      | 12.0     | $1,515,883| +$489,000        | Short-term     |
    | BRK.B  | Berkshire Hathaway       | 11.0      | 8.0      | $837,925  | +$203,000        | Long-term      |
    | QQQ    | Nasdaq-100 ETF           | 9.4       | 6.0      | $716,045  | +$187,000        | Long-term      |
    | AMZN   | Amazon.com Inc.          | 7.9       | 8.0      | $601,783  | +$98,000         | Long-term      |
    | XOM    | Exxon Mobil Corp.        | 4.4       | 3.0      | $335,170  | -$42,000         | Short-term     |
    | GLD    | SPDR Gold Trust          | 4.2       | 4.0      | $319,935  | +$61,000         | Long-term      |
    | COST   | Costco Wholesale         | 3.0       | 2.0      | $228,525  | +$55,000         | Long-term      |
    | SPY    | S&P 500 ETF              | 1.1       | 5.0      | $83,793   | +$12,000         | Long-term      |
    | BND    | Vanguard Bond ETF        | 1.8       | 8.0      | $137,115  | -$8,000          | Short-term     |
    | PFE    | Pfizer Inc.              | 2.1       | 0.0      | $159,968  | -$67,000         | Long-term      |
    | META   | Meta Platforms Inc.      | 5.7       | 8.0      | $434,198  | +$142,000        | Long-term      |
    | VWO    | Vanguard EM ETF          | 1.3       | 2.0      | $99,028   | -$11,000         | Short-term     |
    | CRM    | Salesforce Inc.          | 4.2       | 4.0      | $319,935  | +$78,000         | Long-term      |

    Notes: Significant concentration in AAPL (24%) and NVDA (20%) — 44% in two positions.
    NVDA gains are short-term — selling would trigger ordinary income tax rates.
    Tax-loss harvesting candidates: XOM (-$42K), PFE (-$67K), VWO (-$11K), BND (-$8K).
    PFE has no target allocation — consider full liquidation to harvest $67K loss.
    SPY and BND severely underweight in taxable — redirect new contributions here.
    """

    public static let holdings: [(ticker: String, company: String, current: Double, target: Double)] = [
        ("AAPL", "Apple Inc.", 14.2, 10.0),
        ("NVDA", "NVIDIA Corp.", 11.8, 8.0),
        ("MSFT", "Microsoft Corp.", 9.1, 10.0),
        ("GOOGL", "Alphabet Inc.", 5.3, 6.0),
        ("AMZN", "Amazon.com Inc.", 4.7, 5.0),
        ("BRK.B", "Berkshire Hathaway", 6.5, 5.0),
        ("JPM", "JPMorgan Chase & Co.", 3.8, 4.0),
        ("UNH", "UnitedHealth Group", 2.9, 4.0),
        ("SPY", "S&P 500 ETF", 8.2, 12.0),
        ("QQQ", "Nasdaq-100 ETF", 5.6, 4.0),
        ("BND", "Vanguard Bond ETF", 7.1, 10.0),
        ("TLT", "iShares 20+ Year Treasury", 4.3, 6.0),
        ("VWO", "Vanguard EM ETF", 2.1, 3.0),
        ("GLD", "SPDR Gold Trust", 5.4, 4.0),
        ("VNQ", "Vanguard Real Estate ETF", 3.2, 3.0),
        ("XOM", "Exxon Mobil Corp.", 2.6, 2.0),
        ("COST", "Costco Wholesale", 1.8, 1.5),
        ("PG", "Procter & Gamble", 1.4, 2.5),
    ]
}
