import Testing
@testable import FinancialAdapterLib

@Suite("Portfolio Models")
struct PortfolioModelsTests {

    @Test("DriftAnalysis can be created with valid values")
    func driftAnalysisCreation() {
        let analysis = DriftAnalysis(
            ticker: "AAPL",
            reasoning: "Apple is 5% above target allocation",
            status: "over-allocated",
            driftPercentage: 5.0
        )
        #expect(analysis.ticker == "AAPL")
        #expect(analysis.status == "over-allocated")
        #expect(analysis.driftPercentage == 5.0)
    }

    @Test("RebalanceAction can be created with valid values")
    func rebalanceActionCreation() {
        let action = RebalanceAction(
            ticker: "NVDA",
            reasoning: "NVIDIA is significantly over-allocated, consider selling",
            action: "sell",
            adjustmentPercentage: 5.0
        )
        #expect(action.ticker == "NVDA")
        #expect(action.action == "sell")
        #expect(action.adjustmentPercentage == 5.0)
    }

    @Test("PortfolioDriftReport can hold analyses and actions")
    func portfolioDriftReportCreation() {
        let analyses = [
            DriftAnalysis(
                ticker: "AAPL",
                reasoning: "Over target by 5%",
                status: "over-allocated",
                driftPercentage: 5.0
            ),
            DriftAnalysis(
                ticker: "GOOGL",
                reasoning: "On target",
                status: "on-target",
                driftPercentage: 0.0
            ),
        ]
        let actions = [
            RebalanceAction(
                ticker: "AAPL",
                reasoning: "Sell to reduce allocation",
                action: "sell",
                adjustmentPercentage: 5.0
            ),
        ]
        let report = PortfolioDriftReport(
            summary: "Portfolio has moderate drift",
            analyses: analyses,
            actions: actions
        )
        #expect(report.analyses.count == 2)
        #expect(report.actions.count == 1)
        #expect(report.summary.contains("moderate"))
    }

    @Test("PortfolioHolding captures allocation data")
    func portfolioHoldingCreation() {
        let holding = PortfolioHolding(
            ticker: "BND",
            companyName: "Vanguard Bond ETF",
            currentAllocation: 5.0,
            targetAllocation: 10.0
        )
        #expect(holding.ticker == "BND")
        #expect(holding.currentAllocation == 5.0)
        #expect(holding.targetAllocation == 10.0)
    }
}
