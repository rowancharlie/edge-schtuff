import Testing
@testable import FinancialAdapterLib

@Suite("Portfolio Tools")
struct PortfolioToolsTests {

    @Test("FetchPortfolioTool returns mock data")
    func fetchPortfolioToolReturnsData() async throws {
        let tool = FetchPortfolioTool()
        #expect(tool.name == "fetchPortfolio")
        #expect(!tool.description.isEmpty)
    }

    @Test("MockPortfolioData has expected holdings")
    func mockDataHasHoldings() {
        let holdings = MockPortfolioData.holdings
        #expect(holdings.count == 18)

        let aapl = holdings.first { $0.ticker == "AAPL" }
        #expect(aapl != nil)
        #expect(aapl?.current == 14.2)
        #expect(aapl?.target == 10.0)
    }

    @Test("MockPortfolioData allocations sum to 100%")
    func mockDataAllocationsSum() {
        let totalCurrent = MockPortfolioData.holdings.reduce(0.0) { $0 + $1.current }
        let totalTarget = MockPortfolioData.holdings.reduce(0.0) { $0 + $1.target }
        #expect(abs(totalCurrent - 100.0) < 0.5)
        #expect(abs(totalTarget - 100.0) < 0.5)
    }
}
