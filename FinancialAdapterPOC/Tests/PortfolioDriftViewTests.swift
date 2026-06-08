import Testing
@testable import FinancialAdapterLib

@Suite("Portfolio Drift View Helpers")
struct PortfolioDriftViewTests {

    // Test the data models that the view displays

    @Test("DriftAnalysis status values are valid")
    func validStatusValues() {
        let validStatuses = ["over-allocated", "under-allocated", "on-target"]
        for status in validStatuses {
            let analysis = DriftAnalysis(
                ticker: "TEST",
                reasoning: "Test reasoning",
                status: status,
                driftPercentage: 0.0
            )
            #expect(validStatuses.contains(analysis.status))
        }
    }

    @Test("RebalanceAction action values are valid")
    func validActionValues() {
        let validActions = ["buy", "sell", "hold"]
        for action in validActions {
            let rebalance = RebalanceAction(
                ticker: "TEST",
                reasoning: "Test reasoning",
                action: action,
                adjustmentPercentage: 5.0
            )
            #expect(validActions.contains(rebalance.action))
        }
    }

    @Test("Empty report has no analyses or actions")
    func emptyReport() {
        let report = PortfolioDriftReport(
            summary: "Portfolio is balanced",
            analyses: [],
            actions: []
        )
        #expect(report.analyses.isEmpty)
        #expect(report.actions.isEmpty)
        #expect(!report.summary.isEmpty)
    }

    @Test("Report with mixed drift statuses")
    func mixedDriftReport() {
        let report = PortfolioDriftReport(
            summary: "Mixed drift detected",
            analyses: [
                DriftAnalysis(ticker: "AAPL", reasoning: "Over by 5%", status: "over-allocated", driftPercentage: 5.0),
                DriftAnalysis(ticker: "MSFT", reasoning: "Under by 2%", status: "under-allocated", driftPercentage: -2.0),
                DriftAnalysis(ticker: "GOOGL", reasoning: "On target", status: "on-target", driftPercentage: 0.0),
            ],
            actions: [
                RebalanceAction(ticker: "AAPL", reasoning: "Sell to reduce", action: "sell", adjustmentPercentage: 5.0),
                RebalanceAction(ticker: "MSFT", reasoning: "Buy to increase", action: "buy", adjustmentPercentage: 2.0),
                RebalanceAction(ticker: "GOOGL", reasoning: "No action needed", action: "hold", adjustmentPercentage: 0.0),
            ]
        )
        #expect(report.analyses.count == 3)
        #expect(report.actions.count == 3)

        let overAllocated = report.analyses.filter { $0.status == "over-allocated" }
        let underAllocated = report.analyses.filter { $0.status == "under-allocated" }
        let onTarget = report.analyses.filter { $0.status == "on-target" }
        #expect(overAllocated.count == 1)
        #expect(underAllocated.count == 1)
        #expect(onTarget.count == 1)
    }

    @Test("Drift percentage signs are correct for status")
    func driftPercentageSigns() {
        // Over-allocated should have positive drift
        let over = DriftAnalysis(
            ticker: "AAPL",
            reasoning: "Over",
            status: "over-allocated",
            driftPercentage: 5.0
        )
        #expect(over.driftPercentage > 0)

        // Under-allocated should have negative drift
        let under = DriftAnalysis(
            ticker: "BND",
            reasoning: "Under",
            status: "under-allocated",
            driftPercentage: -5.0
        )
        #expect(under.driftPercentage < 0)

        // On-target should be near zero
        let onTarget = DriftAnalysis(
            ticker: "GOOGL",
            reasoning: "On target",
            status: "on-target",
            driftPercentage: 0.0
        )
        #expect(abs(onTarget.driftPercentage) <= 1.0)
    }
}
