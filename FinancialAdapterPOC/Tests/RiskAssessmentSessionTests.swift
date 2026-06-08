import Testing
@testable import FinancialAdapterLib
import FoundationModels

@Suite("Risk Assessment Session")
struct RiskAssessmentSessionTests {

    @Test("Session initializes with clean state")
    @MainActor
    func initialState() {
        let session = RiskAssessmentSession()
        #expect(session.isAnalyzing == false)
        #expect(session.lastReport == nil)
        #expect(session.partialReport == nil)
        #expect(session.errorMessage == nil)
    }

    @Test("Reset clears all state")
    @MainActor
    func resetClearsState() {
        let session = RiskAssessmentSession()
        session.errorMessage = "test error"
        session.reset()
        #expect(session.lastReport == nil)
        #expect(session.errorMessage == nil)
    }

    @Test("Instructions are non-empty and contain key terms")
    func instructionsAreWellFormed() {
        let instructions = RiskAssessmentSession.instructions
        #expect(!instructions.isEmpty)
        #expect(instructions.contains("fetchPortfolioRiskData"))
        #expect(instructions.contains("concentration"))
        #expect(instructions.contains("volatility"))
        #expect(instructions.contains("correlation"))
        #expect(instructions.contains("sector"))
    }

    @Test("Instructions mention reasoning-before-scoring rule")
    func instructionsHaveReasoningRule() {
        let instructions = RiskAssessmentSession.instructions
        #expect(instructions.contains("reasoning BEFORE"))
    }

    @Test("Instructions mention privacy")
    func instructionsMentionPrivacy() {
        let instructions = RiskAssessmentSession.instructions
        #expect(instructions.contains("on-device"))
        #expect(instructions.contains("no data is transmitted"))
    }

    @Test("Instructions mention scoring scale")
    func instructionsMentionScoringScale() {
        let instructions = RiskAssessmentSession.instructions
        #expect(instructions.contains("1-10"))
        #expect(instructions.contains("low"))
        #expect(instructions.contains("moderate"))
        #expect(instructions.contains("high"))
        #expect(instructions.contains("critical"))
    }

    @Test("Sets error when model unavailable")
    @MainActor
    func setsErrorWhenModelUnavailable() async {
        let session = RiskAssessmentSession()
        if !session.isModelAvailable {
            await session.assessRisk()
            #expect(session.errorMessage != nil)
            #expect(session.isAnalyzing == false)
            #expect(session.lastReport == nil)
        }
    }

    @Test("Model availability check doesn't crash")
    @MainActor
    func modelAvailabilityCheck() {
        let session = RiskAssessmentSession()
        _ = session.isModelAvailable
    }
}
