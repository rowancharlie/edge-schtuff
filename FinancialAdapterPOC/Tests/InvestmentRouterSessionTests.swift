import Testing
@testable import FinancialAdapterLib
import FoundationModels

@Suite("Investment Router Session")
struct InvestmentRouterSessionTests {

    @Test("Session initializes with clean state")
    @MainActor
    func initialState() {
        let router = InvestmentRouterSession()
        #expect(router.messages.isEmpty)
        #expect(router.isProcessing == false)
        #expect(router.currentIntent == nil)
        #expect(router.errorMessage == nil)
    }

    @Test("Reset clears all state")
    @MainActor
    func resetClearsState() {
        let router = InvestmentRouterSession()
        router.errorMessage = "test error"
        router.reset()
        #expect(router.messages.isEmpty)
        #expect(router.errorMessage == nil)
        #expect(router.currentIntent == nil)
    }

    @Test("Router instructions are non-empty and contain key terms")
    func instructionsAreWellFormed() {
        let instructions = InvestmentRouterSession.routerInstructions
        #expect(!instructions.isEmpty)
        #expect(instructions.contains("portfolio-drift"))
        #expect(instructions.contains("earnings-analysis"))
        #expect(instructions.contains("risk-assessment"))
        #expect(instructions.contains("general-question"))
    }

    @Test("Router instructions mention classification rules")
    func instructionsHaveClassificationRules() {
        let instructions = InvestmentRouterSession.routerInstructions
        #expect(instructions.contains("reasoning"))
        #expect(instructions.contains("ticker"))
        #expect(instructions.contains("account type"))
    }

    @Test("Router instructions mention key routing keywords")
    func instructionsHaveRoutingKeywords() {
        let instructions = InvestmentRouterSession.routerInstructions
        #expect(instructions.contains("drift"))
        #expect(instructions.contains("rebalance"))
        #expect(instructions.contains("earnings"))
        #expect(instructions.contains("EPS"))
        #expect(instructions.contains("volatility"))
        #expect(instructions.contains("concentration"))
    }

    @Test("Sub-sessions are initialized")
    @MainActor
    func subSessionsExist() {
        let router = InvestmentRouterSession()
        #expect(router.driftSession.lastReport == nil)
        #expect(router.earningsSession.lastReport == nil)
        #expect(router.riskSession.lastReport == nil)
    }

    @Test("Model availability check doesn't crash")
    @MainActor
    func modelAvailabilityCheck() {
        let router = InvestmentRouterSession()
        _ = router.isModelAvailable
    }

    @Test("Sets error when model unavailable")
    @MainActor
    func setsErrorWhenModelUnavailable() async {
        let router = InvestmentRouterSession()
        if !router.isModelAvailable {
            await router.processQuery("Check my portfolio drift")
            #expect(router.errorMessage != nil)
            #expect(router.isProcessing == false)
        }
    }
}
