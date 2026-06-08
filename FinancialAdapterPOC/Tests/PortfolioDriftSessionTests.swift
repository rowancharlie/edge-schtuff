import Testing
@testable import FinancialAdapterLib
import FoundationModels

@Suite("Portfolio Drift Session")
struct PortfolioDriftSessionTests {

    @Test("Session initializes with clean state")
    @MainActor
    func initialState() {
        let session = PortfolioDriftSession()
        #expect(session.isAnalyzing == false)
        #expect(session.lastReport == nil)
        #expect(session.partialReport == nil)
        #expect(session.errorMessage == nil)
    }

    @Test("Instructions are non-empty and contain key terms")
    func instructionsAreWellFormed() {
        let instructions = PortfolioDriftSession.instructions
        #expect(!instructions.isEmpty)
        #expect(instructions.contains("fetchPortfolio"))
        #expect(instructions.contains("over-allocated"))
        #expect(instructions.contains("under-allocated"))
        #expect(instructions.contains("on-target"))
        #expect(instructions.contains("drift"))
        #expect(instructions.contains("rebalancing"))
    }

    @Test("Instructions mention the ±1% threshold rule")
    func instructionsHaveThreshold() {
        let instructions = PortfolioDriftSession.instructions
        #expect(instructions.contains("±1%"))
    }

    @Test("Instructions mention tax considerations")
    func instructionsMentionTax() {
        let instructions = PortfolioDriftSession.instructions
        #expect(instructions.contains("tax"))
    }

    @Test("Sets error when model unavailable")
    @MainActor
    func setsErrorWhenModelUnavailable() async {
        let session = PortfolioDriftSession()
        // If Apple Intelligence is not available on this machine,
        // analyzeDrift should set an error message
        if !session.isModelAvailable {
            await session.analyzeDrift()
            #expect(session.errorMessage != nil)
            #expect(session.isAnalyzing == false)
            #expect(session.lastReport == nil)
        }
        // If model IS available, we can't easily test without actually running inference
    }

    @Test("Model availability check doesn't crash")
    @MainActor
    func modelAvailabilityCheck() {
        let session = PortfolioDriftSession()
        // Just verify the property is accessible
        _ = session.isModelAvailable
    }
}
