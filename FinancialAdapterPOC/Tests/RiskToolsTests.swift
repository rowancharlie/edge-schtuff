import Testing
@testable import FinancialAdapterLib

@Suite("Risk Tools")
struct RiskToolsTests {

    @Test("FetchPortfolioRiskDataTool has correct metadata")
    func toolMetadata() {
        let tool = FetchPortfolioRiskDataTool()
        #expect(tool.name == "fetchPortfolioRiskData")
        #expect(!tool.description.isEmpty)
        #expect(tool.description.contains("risk"))
    }

    @Test("MockRiskData has expected number of holdings")
    func holdingsCount() {
        #expect(MockRiskData.holdings.count == 18)
    }

    @Test("MockRiskData holdings have valid weights summing to ~100%")
    func holdingsWeightsSum() {
        let total = MockRiskData.holdings.reduce(0.0) { $0 + $1.weight }
        #expect(abs(total - 100.0) < 0.5)
    }

    @Test("MockRiskData sector breakdown has expected sectors")
    func sectorBreakdown() {
        let sectors = MockRiskData.sectorBreakdown
        #expect(!sectors.isEmpty)
        let techSector = sectors.first { $0.sector == "Technology" }
        #expect(techSector != nil)
        #expect(techSector!.weight > 35.0) // Tech should be heavily overweight
    }

    @Test("MockRiskData holdings include risk metrics")
    func holdingsHaveRiskMetrics() {
        let nvda = MockRiskData.holdings.first { $0.ticker == "NVDA" }
        #expect(nvda != nil)
        #expect(nvda!.beta > 1.5) // NVDA should have high beta
        #expect(nvda!.volatility > 40.0) // NVDA should have high volatility
        #expect(nvda!.sector == "Technology")
    }

    @Test("MockRiskData portfolio risk profile is substantial")
    func portfolioProfileIsSubstantial() {
        let profile = MockRiskData.portfolioRiskProfile
        #expect(profile.count > 500)
        #expect(profile.contains("CONCENTRATION"))
        #expect(profile.contains("Beta"))
        #expect(profile.contains("Volatility"))
        #expect(profile.contains("Correlation"))
    }

    @Test("MockRiskData includes bond holdings with negative beta")
    func bondHoldingsHaveNegativeBeta() {
        let bonds = MockRiskData.holdings.filter { $0.sector == "Fixed Income ETF" }
        #expect(bonds.count >= 2)
        for bond in bonds {
            #expect(bond.beta <= 0.0)
        }
    }

    @Test("MockRiskData sector weights sum to ~100%")
    func sectorWeightsSum() {
        let total = MockRiskData.sectorBreakdown.reduce(0.0) { $0 + $1.weight }
        #expect(abs(total - 100.0) < 1.0)
    }
}
