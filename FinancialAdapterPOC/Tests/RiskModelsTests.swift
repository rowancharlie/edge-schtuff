import Testing
@testable import FinancialAdapterLib

@Suite("Risk Models")
struct RiskModelsTests {

    @Test("RiskFactor can be created with valid values")
    func riskFactorCreation() {
        let factor = RiskFactor(
            name: "Concentration Risk",
            reasoning: "Top 2 holdings represent 26% of portfolio",
            score: 7,
            level: "high"
        )
        #expect(factor.name == "Concentration Risk")
        #expect(factor.score == 7)
        #expect(factor.level == "high")
        #expect(!factor.reasoning.isEmpty)
    }

    @Test("RiskMitigation can be created with valid values")
    func riskMitigationCreation() {
        let mitigation = RiskMitigation(
            reasoning: "NVDA position is too large and too volatile",
            priority: "immediate",
            action: "Trim NVDA position by 4% to reduce concentration and volatility",
            expectedImpact: "significant"
        )
        #expect(mitigation.priority == "immediate")
        #expect(mitigation.expectedImpact == "significant")
        #expect(mitigation.action.contains("NVDA"))
    }

    @Test("RiskAssessmentReport can hold factors and mitigations")
    func riskAssessmentReportCreation() {
        let factors = [
            RiskFactor(name: "Concentration", reasoning: "Too concentrated", score: 7, level: "high"),
            RiskFactor(name: "Volatility", reasoning: "High vol holdings", score: 6, level: "high"),
        ]
        let mitigations = [
            RiskMitigation(reasoning: "Reduce tech", priority: "short-term", action: "Sell NVDA", expectedImpact: "significant"),
        ]
        let report = RiskAssessmentReport(
            summary: "Portfolio has elevated risk due to tech concentration",
            factors: factors,
            overallReasoning: "Multiple high-severity factors compound to create elevated risk",
            overallScore: 7,
            overallLevel: "high",
            mitigations: mitigations
        )
        #expect(report.factors.count == 2)
        #expect(report.mitigations.count == 1)
        #expect(report.overallScore == 7)
        #expect(report.overallLevel == "high")
    }

    @Test("RiskAssessmentReport supports all risk levels")
    func riskLevelValues() {
        let levels = ["low", "moderate", "high", "critical"]
        for level in levels {
            let report = RiskAssessmentReport(
                summary: "Test",
                factors: [],
                overallReasoning: "Test",
                overallScore: 5,
                overallLevel: level,
                mitigations: []
            )
            #expect(report.overallLevel == level)
        }
    }

    @Test("RiskMitigation supports all priority values")
    func priorityValues() {
        let priorities = ["immediate", "short-term", "long-term"]
        for priority in priorities {
            let mitigation = RiskMitigation(
                reasoning: "Test",
                priority: priority,
                action: "Test action",
                expectedImpact: "moderate"
            )
            #expect(mitigation.priority == priority)
        }
    }

    @Test("RiskMitigation supports all impact values")
    func impactValues() {
        let impacts = ["significant", "moderate", "minor"]
        for impact in impacts {
            let mitigation = RiskMitigation(
                reasoning: "Test",
                priority: "short-term",
                action: "Test action",
                expectedImpact: impact
            )
            #expect(mitigation.expectedImpact == impact)
        }
    }
}
