import Testing
@testable import FinancialAdapterLib
import FoundationModels

@Suite("Earnings Signal Session")
struct EarningsSignalSessionTests {

    @Test("Session initializes with clean state")
    @MainActor
    func initialState() {
        let session = EarningsSignalSession()
        #expect(session.isAnalyzing == false)
        #expect(session.isFetchingData == false)
        #expect(session.lastReport == nil)
        #expect(session.partialReport == nil)
        #expect(session.errorMessage == nil)
        #expect(session.transcriptText == nil)
        #expect(session.xbrlFinancials == nil)
    }

    @Test("Reset clears all state")
    @MainActor
    func resetClearsState() {
        let session = EarningsSignalSession()
        session.errorMessage = "test error"
        session.reset()
        #expect(session.lastReport == nil)
        #expect(session.errorMessage == nil)
        #expect(session.transcriptText == nil)
    }

    @Test("Instructions are non-empty and contain key terms")
    func instructionsAreWellFormed() {
        let instructions = EarningsSignalSession.instructions
        #expect(!instructions.isEmpty)
        #expect(instructions.contains("fetchEarningsTranscript"))
        #expect(instructions.contains("revenue"))
        #expect(instructions.contains("EPS"))
        #expect(instructions.contains("guidance"))
        #expect(instructions.contains("Sentiment"))
    }

    @Test("Instructions mention reasoning-before-classification rule")
    func instructionsHaveReasoningRule() {
        let instructions = EarningsSignalSession.instructions
        #expect(instructions.contains("reasoning BEFORE"))
    }

    @Test("Instructions mention signal extraction")
    func instructionsMentionSignals() {
        let instructions = EarningsSignalSession.instructions
        #expect(instructions.contains("signals"))
        #expect(instructions.contains("surprises"))
    }

    @Test("Sets error when model unavailable")
    @MainActor
    func setsErrorWhenModelUnavailable() async {
        let session = EarningsSignalSession()
        if !session.isModelAvailable {
            await session.analyzeEarnings(ticker: "AAPL")
            #expect(session.errorMessage != nil)
            #expect(session.isAnalyzing == false)
            #expect(session.lastReport == nil)
        }
    }

    @Test("Model availability check doesn't crash")
    @MainActor
    func modelAvailabilityCheck() {
        let session = EarningsSignalSession()
        _ = session.isModelAvailable
    }
}
