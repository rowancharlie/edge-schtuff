import FoundationModels

// MARK: - Earnings Signal Extraction Models (Phase 2)

/// A key financial figure extracted from an earnings transcript.
@Generable
public struct FinancialFigure {
    @Guide(description: "The financial metric name, e.g. Revenue, EPS, Gross Margin")
    public let metric: String

    @Guide(description: "The reported value as stated, e.g. $94.9 billion, $1.64")
    public let reportedValue: String

    @Guide(description: "Context around the figure, e.g. up 5% YoY, record quarter")
    public let context: String

    @Guide(description: "How the figure compared to analyst expectations")
    @Guide(.anyOf(["beat", "met", "missed", "not-stated"]))
    public let vsExpectations: String
}

/// A notable signal or event extracted from the earnings transcript.
@Generable
public struct NotableSignal {
    @Guide(description: "Brief reasoning for why this is a notable signal")
    public let reasoning: String

    @Guide(description: "Category of the signal")
    @Guide(.anyOf([
        "positive-surprise", "negative-surprise", "guidance-change",
        "strategic-shift", "risk-warning", "shareholder-action"
    ]))
    public let category: String

    @Guide(description: "One-line headline summarizing the signal")
    public let headline: String
}

/// Complete earnings signal report extracted from a transcript.
@Generable
public struct EarningsSignalReport {
    @Guide(description: "Stock ticker symbol for this earnings report")
    public let ticker: String

    @Guide(description: "2-3 sentence executive summary of the earnings call")
    public let summary: String

    @Guide(description: "Key financial figures reported")
    @Guide(.maximumCount(10))
    public let figures: [FinancialFigure]

    @Guide(description: "Reasoning about forward guidance direction before classifying")
    public let guidanceReasoning: String

    @Guide(description: "Direction of forward guidance")
    @Guide(.anyOf(["raised", "maintained", "lowered", "not-provided"]))
    public let guidanceDirection: String

    @Guide(description: "Reasoning about overall sentiment before classifying")
    public let sentimentReasoning: String

    @Guide(description: "Overall sentiment of the earnings call")
    @Guide(.anyOf(["bullish", "bearish", "neutral"]))
    public let sentiment: String

    @Guide(description: "Notable signals or events from the call")
    @Guide(.maximumCount(5))
    public let signals: [NotableSignal]
}
