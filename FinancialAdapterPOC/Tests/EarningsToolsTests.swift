import Testing
@testable import FinancialAdapterLib

@Suite("Earnings Tools")
struct EarningsToolsTests {

    @Test("FetchEarningsTranscriptTool has correct metadata")
    func fetchEarningsTranscriptToolMetadata() {
        let tool = FetchEarningsTranscriptTool()
        #expect(tool.name == "fetchEarningsTranscript")
        #expect(!tool.description.isEmpty)
        #expect(tool.description.contains("earnings"))
    }

    @Test("MockEarningsData has three available tickers")
    func mockDataHasTickers() {
        let tickers = MockEarningsData.availableTickers
        #expect(tickers.count == 3)
        #expect(tickers.contains("AAPL"))
        #expect(tickers.contains("NVDA"))
        #expect(tickers.contains("MSFT"))
    }

    @Test("AAPL transcript contains expected financial data")
    func aaplTranscriptContent() {
        let transcript = MockEarningsData.aaplTranscript
        #expect(transcript.contains("AAPL"))
        #expect(transcript.contains("$94.9 billion"))
        #expect(transcript.contains("$1.64"))
        #expect(transcript.contains("$24.2 billion"))
        #expect(transcript.contains("raising"))
    }

    @Test("NVDA transcript contains expected financial data")
    func nvdaTranscriptContent() {
        let transcript = MockEarningsData.nvdaTranscript
        #expect(transcript.contains("NVDA"))
        #expect(transcript.contains("$35.1 billion"))
        #expect(transcript.contains("122%"))
        #expect(transcript.contains("$30.8 billion"))
        #expect(transcript.contains("Blackwell"))
    }

    @Test("MSFT transcript contains expected financial data")
    func msftTranscriptContent() {
        let transcript = MockEarningsData.msftTranscript
        #expect(transcript.contains("MSFT"))
        #expect(transcript.contains("$62.0 billion"))
        #expect(transcript.contains("29%"))
        #expect(transcript.contains("Azure"))
        #expect(transcript.contains("maintaining"))
    }

    @Test("All transcripts are substantial in length")
    func transcriptsAreSubstantial() {
        // Each transcript should be ~300-400 words (roughly 1500-2500 chars)
        #expect(MockEarningsData.aaplTranscript.count > 1000)
        #expect(MockEarningsData.nvdaTranscript.count > 1000)
        #expect(MockEarningsData.msftTranscript.count > 1000)
    }

    @Test("Transcript summaries match available tickers")
    func transcriptSummariesMatchTickers() {
        let summaries = MockEarningsData.transcriptSummaries
        #expect(summaries.count == 3)
        for summary in summaries {
            #expect(MockEarningsData.availableTickers.contains(summary.ticker))
        }
    }
}
