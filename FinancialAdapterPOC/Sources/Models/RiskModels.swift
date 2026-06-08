import FoundationModels

// MARK: - Risk Assessment Models (Phase 3)

/// A single risk factor assessed in the portfolio.
@Generable
public struct RiskFactor {
    @Guide(description: "Name of the risk factor, e.g. Concentration Risk, Sector Exposure")
    public let name: String

    @Guide(description: "Detailed explanation of the risk and what drives it")
    public let reasoning: String

    @Guide(description: "Risk severity score for this factor")
    @Guide(.range(1...10))
    public let score: Int

    @Guide(description: "Risk level classification")
    @Guide(.anyOf(["low", "moderate", "high", "critical"]))
    public let level: String
}

/// A suggested action to mitigate portfolio risk.
@Generable
public struct RiskMitigation {
    @Guide(description: "Brief reasoning for why this mitigation is recommended")
    public let reasoning: String

    @Guide(description: "Priority of this mitigation action")
    @Guide(.anyOf(["immediate", "short-term", "long-term"]))
    public let priority: String

    @Guide(description: "Specific actionable recommendation")
    public let action: String

    @Guide(description: "Expected risk reduction if implemented")
    @Guide(.anyOf(["significant", "moderate", "minor"]))
    public let expectedImpact: String
}

/// Complete portfolio risk assessment report.
@Generable
public struct RiskAssessmentReport {
    @Guide(description: "2-3 sentence executive summary of portfolio risk profile")
    public let summary: String

    @Guide(description: "Individual risk factor assessments")
    @Guide(.maximumCount(8))
    public let factors: [RiskFactor]

    @Guide(description: "Reasoning about the overall risk score before assigning it")
    public let overallReasoning: String

    @Guide(description: "Overall portfolio risk score")
    @Guide(.range(1...10))
    public let overallScore: Int

    @Guide(description: "Overall risk level classification")
    @Guide(.anyOf(["low", "moderate", "high", "critical"]))
    public let overallLevel: String

    @Guide(description: "Recommended actions to reduce risk")
    @Guide(.maximumCount(5))
    public let mitigations: [RiskMitigation]
}
