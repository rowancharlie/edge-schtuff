import FoundationModels

// MARK: - Portfolio Drift Detection Models (Phase 1)

/// A single holding in the user's portfolio.
@Generable
public struct PortfolioHolding {
    @Guide(description: "Stock ticker symbol (e.g., AAPL, MSFT)")
    public let ticker: String

    @Guide(description: "Full company name")
    public let companyName: String

    @Guide(description: "Current allocation percentage in the portfolio")
    @Guide(.range(0.0...100.0))
    public let currentAllocation: Double

    @Guide(description: "Target allocation percentage")
    @Guide(.range(0.0...100.0))
    public let targetAllocation: Double
}

/// The model's analysis of drift for a single holding.
@Generable
public struct DriftAnalysis {
    @Guide(description: "Stock ticker this analysis applies to")
    public let ticker: String

    @Guide(description: "Brief explanation of the drift status and reasoning")
    public let reasoning: String

    @Guide(description: "Drift classification")
    @Guide(.anyOf(["over-allocated", "under-allocated", "on-target"]))
    public let status: String

    @Guide(description: "How far the holding has drifted from target, as a percentage")
    @Guide(.range(-100.0...100.0))
    public let driftPercentage: Double
}

/// A suggested rebalancing action.
@Generable
public struct RebalanceAction {
    @Guide(description: "Stock ticker to act on")
    public let ticker: String

    @Guide(description: "Reasoning for this recommendation")
    public let reasoning: String

    @Guide(description: "Recommended action")
    @Guide(.anyOf(["buy", "sell", "hold"]))
    public let action: String

    @Guide(description: "Suggested percentage adjustment")
    @Guide(.range(0.0...100.0))
    public let adjustmentPercentage: Double
}

/// Complete portfolio drift report returned by the model.
@Generable
public struct PortfolioDriftReport {
    @Guide(description: "Overall assessment of portfolio health")
    public let summary: String

    @Guide(description: "Drift analysis for each holding")
    @Guide(.maximumCount(20))
    public let analyses: [DriftAnalysis]

    @Guide(description: "Recommended rebalancing actions")
    @Guide(.maximumCount(20))
    public let actions: [RebalanceAction]
}
