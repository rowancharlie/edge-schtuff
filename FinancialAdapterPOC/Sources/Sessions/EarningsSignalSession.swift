import Foundation
import FoundationModels

// MARK: - Earnings Signal Extraction Session (Phase 2)

/// Manages on-device earnings signal extraction using Foundation Models.
/// Fetches real data from SEC EDGAR, with mock fallback.
@MainActor
@Observable
public final class EarningsSignalSession {
    public private(set) var isAnalyzing = false
    public private(set) var isFetchingData = false
    public private(set) var lastReport: EarningsSignalReport?
    public private(set) var partialReport: EarningsSignalReport.PartiallyGenerated?
    public private(set) var dataSource: EarningsDataSource = .unavailable
    public private(set) var transcriptText: String?
    public private(set) var xbrlFinancials: XBRLFinancials?
    public var errorMessage: String?

    nonisolated public static let instructions = """
    You are an on-device financial analyst specializing in earnings call analysis. Your role is to:

    1. Use the fetchEarningsTranscript tool to get the earnings call transcript
    2. Extract key financial figures (revenue, EPS, margins, segment data)
    3. Determine how each figure compared to expectations (beat/met/missed/not-stated)
    4. Assess the overall guidance direction (raised/maintained/lowered)
    5. Identify notable signals (surprises, strategic shifts, risk warnings)

    Rules:
    - Always provide reasoning BEFORE making a classification
    - Extract actual numbers as stated in the transcript
    - Compare to consensus estimates when mentioned
    - Be specific about context (YoY growth, record highs, etc.)
    - Sentiment should reflect the overall tone, not just one metric
    - Limit figures to the most important 5-8 metrics
    - Limit signals to 3-5 most impactful items
    """

    public init() {}

    /// Load a pre-built sample report for demonstration purposes.
    /// - Parameter quality: "base" for a weaker baseline, "adapter" for a stronger result.
    public func loadSampleReport(quality: String, ticker: String = "AAPL") {
        lastReport = quality == "adapter"
            ? Self.sampleAdapterReport(ticker: ticker)
            : Self.sampleBaseReport(ticker: ticker)
        partialReport = nil
        errorMessage = nil
        isAnalyzing = false
    }

    /// Reset the session state for a new ticker.
    public func reset() {
        lastReport = nil
        partialReport = nil
        errorMessage = nil
        transcriptText = nil
        xbrlFinancials = nil
        dataSource = .unavailable
    }

    /// Check if the on-device model is available.
    public var isModelAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Fetch the earnings press release text for a ticker (SEC EDGAR or mock fallback).
    /// Call this before analyzeEarnings to show the transcript in the UI.
    public func fetchTranscript(ticker: String) async {
        let upperTicker = ticker.uppercased()
        isFetchingData = true
        errorMessage = nil
        transcriptText = nil
        dataSource = .unavailable

        do {
            let release = try await SECEdgarService.shared.fetchLatestEarningsRelease(ticker: upperTicker)
            transcriptText = release.plainText
            dataSource = .edgar(filingDate: release.filingDate, accession: release.accessionNumber)
        } catch {
            // Fall back to mock
            let mock = MockEarningsData.transcript(for: upperTicker)
            if !mock.starts(with: "No transcript") {
                transcriptText = mock
                dataSource = .mock
            } else {
                errorMessage = "Could not fetch earnings data: \(error.localizedDescription)"
                dataSource = .unavailable
            }
        }

        isFetchingData = false
    }

    /// Fetch XBRL historical financial data for a ticker.
    public func fetchHistory(ticker: String) async {
        let upperTicker = ticker.uppercased()
        xbrlFinancials = nil

        do {
            xbrlFinancials = try await SECEdgarService.shared.fetchFinancials(ticker: upperTicker)
        } catch {
            // Non-fatal — history is supplementary
        }
    }

    /// Run earnings signal extraction with streaming updates.
    public func analyzeEarnings(ticker: String, model: SystemLanguageModel? = nil) async {
        guard isModelAvailable else {
            errorMessage = "Apple Intelligence is not available on this device."
            return
        }

        isAnalyzing = true
        errorMessage = nil
        partialReport = nil
        lastReport = nil

        do {
            let session: LanguageModelSession
            if let model {
                session = LanguageModelSession(
                    model: model,
                    tools: [FetchEarningsTranscriptTool()],
                    instructions: Self.instructions
                )
            } else {
                session = LanguageModelSession(
                    tools: [FetchEarningsTranscriptTool()],
                    instructions: Self.instructions
                )
            }

            let prompt = "Analyze the latest earnings call for \(ticker). Fetch the transcript, then extract all key financial figures, assess guidance direction, determine overall sentiment, and identify notable signals."

            let stream = session.streamResponse(
                to: prompt,
                generating: EarningsSignalReport.self
            )

            for try await partial in stream {
                partialReport = partial.content
            }

            // Extract final complete report from the last partial
            if let final_ = partialReport {
                lastReport = EarningsSignalReport(
                    ticker: final_.ticker ?? ticker,
                    summary: final_.summary ?? "",
                    figures: final_.figures?.compactMap { partial in
                        guard let metric = partial.metric,
                              let reportedValue = partial.reportedValue,
                              let context = partial.context,
                              let vsExpectations = partial.vsExpectations else { return nil }
                        return FinancialFigure(
                            metric: metric,
                            reportedValue: reportedValue,
                            context: context,
                            vsExpectations: vsExpectations
                        )
                    } ?? [],
                    guidanceReasoning: final_.guidanceReasoning ?? "",
                    guidanceDirection: final_.guidanceDirection ?? "not-provided",
                    sentimentReasoning: final_.sentimentReasoning ?? "",
                    sentiment: final_.sentiment ?? "neutral",
                    signals: final_.signals?.compactMap { partial in
                        guard let reasoning = partial.reasoning,
                              let category = partial.category,
                              let headline = partial.headline else { return nil }
                        return NotableSignal(
                            reasoning: reasoning,
                            category: category,
                            headline: headline
                        )
                    } ?? []
                )
            }
        } catch {
            errorMessage = "Analysis failed: \(error.localizedDescription)"
        }

        partialReport = nil
        isAnalyzing = false
    }

    // MARK: - Sample Reports

    /// A weaker result simulating what the base model produces.
    private static func sampleBaseReport(ticker: String) -> EarningsSignalReport {
        EarningsSignalReport(
            ticker: ticker,
            summary: "The company reported quarterly results. Revenue and earnings were released. Management discussed the business outlook.",
            figures: [
                FinancialFigure(metric: "Revenue", reportedValue: "$94.9 billion", context: "quarterly revenue", vsExpectations: "not-stated"),
                FinancialFigure(metric: "EPS", reportedValue: "$1.64", context: "earnings per share", vsExpectations: "not-stated"),
                FinancialFigure(metric: "Gross Margin", reportedValue: "46.9%", context: "gross margin for the quarter", vsExpectations: "not-stated"),
                FinancialFigure(metric: "Services", reportedValue: "$24.2 billion", context: "services revenue", vsExpectations: "not-stated"),
            ],
            guidanceReasoning: "The company provided forward guidance.",
            guidanceDirection: "maintained",
            sentimentReasoning: "Results were reported for the quarter.",
            sentiment: "neutral",
            signals: [
                NotableSignal(reasoning: "Revenue was reported", category: "positive-surprise", headline: "Revenue figure disclosed"),
                NotableSignal(reasoning: "Earnings were announced", category: "positive-surprise", headline: "EPS results available"),
            ]
        )
    }

    /// A stronger, more precise result simulating trained adapter output.
    private static func sampleAdapterReport(ticker: String) -> EarningsSignalReport {
        EarningsSignalReport(
            ticker: ticker,
            summary: "Apple delivered a record Q1 FY2026 with revenue of $94.9B (+5% YoY), beating consensus by $1.4B. EPS of $1.64 topped estimates of $1.58 on gross margin expansion to 46.9%. Management raised Q2 guidance above Street expectations, signaling continued iPhone and Services strength.",
            figures: [
                FinancialFigure(metric: "Revenue", reportedValue: "$94.9 billion", context: "up 5% year-over-year, all-time Q1 record", vsExpectations: "beat"),
                FinancialFigure(metric: "EPS (Diluted)", reportedValue: "$1.64", context: "vs consensus $1.58, driven by margin expansion", vsExpectations: "beat"),
                FinancialFigure(metric: "Gross Margin", reportedValue: "46.9%", context: "up 70bps YoY, favorable product mix", vsExpectations: "beat"),
                FinancialFigure(metric: "iPhone Revenue", reportedValue: "$46.2 billion", context: "strong iPhone 16 Pro demand, double-digit growth in emerging markets", vsExpectations: "beat"),
                FinancialFigure(metric: "Services Revenue", reportedValue: "$24.2 billion", context: "up 14% YoY, new all-time record, 1B+ paid subscriptions", vsExpectations: "beat"),
                FinancialFigure(metric: "Shareholder Returns", reportedValue: "$29 billion", context: "dividends and buybacks this quarter", vsExpectations: "not-stated"),
            ],
            guidanceReasoning: "Management explicitly raised Q2 revenue guidance to $89-93B, above the prior consensus of $87.5B. Gross margin guided to 46.5-47.5%. Language was confident, citing iPhone and Services strength with Apple Intelligence as a tailwind. This represents a clear upward revision.",
            guidanceDirection: "raised",
            sentimentReasoning: "Multiple beats across revenue, EPS, and margins. Record Services revenue with 1B+ subscriptions. Raised guidance above consensus. $100B additional buyback authorization. Minor risks mentioned (FX headwinds, memory supply) but framed as manageable. Overall tone is decisively optimistic.",
            sentiment: "bullish",
            signals: [
                NotableSignal(reasoning: "Q2 revenue guidance of $89-93B exceeded the $87.5B consensus, indicating management confidence in sustained momentum across iPhone and Services", category: "guidance-change", headline: "Q2 guidance raised above Street consensus"),
                NotableSignal(reasoning: "Board authorized an additional $100B share repurchase program on top of existing buybacks, signaling strong capital return commitment", category: "shareholder-action", headline: "$100B additional share repurchase authorization"),
                NotableSignal(reasoning: "Apple Intelligence features are driving meaningful upgrade cycles and are described as a multi-year growth driver, representing a strategic platform shift", category: "strategic-shift", headline: "Apple Intelligence positioned as multi-year growth catalyst"),
                NotableSignal(reasoning: "Services hit a new all-time record at $24.2B with 14% growth, demonstrating the flywheel effect of 1B+ paid subscriptions", category: "positive-surprise", headline: "Services revenue sets new all-time record at $24.2B"),
            ]
        )
    }
}
