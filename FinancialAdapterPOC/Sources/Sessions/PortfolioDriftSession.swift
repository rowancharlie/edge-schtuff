import Foundation
import FoundationModels

// MARK: - Portfolio Drift Detection Session (Phase 1)

/// Manages on-device portfolio drift analysis using Foundation Models.
/// Supports both one-shot and streaming generation.
@MainActor
@Observable
public final class PortfolioDriftSession {
    public private(set) var isAnalyzing = false
    public private(set) var lastReport: PortfolioDriftReport?
    public private(set) var partialReport: PortfolioDriftReport.PartiallyGenerated?
    public var errorMessage: String?

    nonisolated public static let instructions = """
    You are an on-device investment portfolio analyzer. Your role is to:

    1. Use the fetchPortfolio tool to get current holdings
    2. Compare each holding's current allocation vs target allocation
    3. Classify each as over-allocated, under-allocated, or on-target
    4. Calculate drift percentage (current - target)
    5. Recommend rebalancing actions (buy/sell/hold)

    Rules:
    - Holdings within ±1% of target are "on-target"
    - Always explain your reasoning before giving a classification
    - Suggest the minimum trades needed to rebalance
    - Consider tax implications when suggesting sells
    - Be concise but thorough
    """

    /// Fixed 12-holding prompt for controlled comparison across models.
    /// Includes a mix of clear over/under, on-target, and tricky boundary cases.
    nonisolated public static let comparisonPrompt = """
    Analyze my portfolio for drift: \
    AAPL 14.2% current / 10.0% target, \
    NVDA 11.8% current / 8.0% target, \
    MSFT 9.1% current / 10.0% target, \
    GOOGL 5.3% current / 6.0% target, \
    BRK.B 6.5% current / 5.0% target, \
    UNH 2.9% current / 4.0% target, \
    SPY 8.2% current / 12.0% target, \
    QQQ 5.6% current / 4.0% target, \
    BND 7.1% current / 10.0% target, \
    GLD 5.4% current / 4.0% target, \
    XOM 2.6% current / 2.0% target, \
    PG 1.4% current / 2.5% target
    """

    /// Expected classifications for the 12-holding comparison prompt.
    nonisolated public static let comparisonExpected: [(ticker: String, status: String, drift: Double)] = [
        ("AAPL", "over-allocated", 4.2),     // clear over
        ("NVDA", "over-allocated", 3.8),      // clear over
        ("MSFT", "on-target", -0.9),          // boundary: within ±1%
        ("GOOGL", "on-target", -0.7),         // boundary: within ±1%
        ("BRK.B", "over-allocated", 1.5),     // moderate over
        ("UNH", "under-allocated", -1.1),     // just outside boundary
        ("SPY", "under-allocated", -3.8),     // clear under
        ("QQQ", "over-allocated", 1.6),       // moderate over
        ("BND", "under-allocated", -2.9),     // clear under
        ("GLD", "over-allocated", 1.4),       // moderate over
        ("XOM", "on-target", 0.6),            // boundary: within ±1%
        ("PG", "under-allocated", -1.1),      // just outside boundary
    ]

    public init() {}

    /// Load a pre-built sample report for demonstration purposes.
    /// - Parameter quality: "base" for a weaker baseline, "adapter" for a stronger result.
    public func loadSampleReport(quality: String) {
        lastReport = quality == "adapter"
            ? Self.sampleAdapterReport()
            : Self.sampleBaseReport()
        partialReport = nil
        errorMessage = nil
        isAnalyzing = false
    }

    /// Check if the on-device model is available.
    public var isModelAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Run portfolio drift analysis with streaming updates.
    /// The view can observe `partialReport` for progressive UI updates.
    /// Pass a `SystemLanguageModel` to use a specific adapter; `nil` uses the default base model.
    public func analyzeDrift(model: SystemLanguageModel? = nil, accountType: String = "all") async {
        guard isModelAvailable else {
            errorMessage = "Apple Intelligence is not available on this device."
            return
        }

        isAnalyzing = true
        errorMessage = nil
        partialReport = nil

        do {
            let session: LanguageModelSession
            if let model {
                session = LanguageModelSession(
                    model: model,
                    tools: [FetchPortfolioTool()],
                    instructions: Self.instructions
                )
            } else {
                session = LanguageModelSession(
                    tools: [FetchPortfolioTool()],
                    instructions: Self.instructions
                )
            }

            let prompt = "Analyze my \(accountType) portfolio for drift from target allocations. Fetch the portfolio data, then provide a complete drift report with rebalancing recommendations."

            let stream = session.streamResponse(
                to: prompt,
                generating: PortfolioDriftReport.self
            )

            for try await partial in stream {
                partialReport = partial.content
            }

            // Extract final complete report from the last partial
            if let final_ = partialReport {
                lastReport = PortfolioDriftReport(
                    summary: final_.summary ?? "",
                    analyses: final_.analyses?.compactMap { partial in
                        guard let ticker = partial.ticker,
                              let reasoning = partial.reasoning,
                              let status = partial.status,
                              let drift = partial.driftPercentage else { return nil }
                        return DriftAnalysis(
                            ticker: ticker,
                            reasoning: reasoning,
                            status: status,
                            driftPercentage: drift
                        )
                    } ?? [],
                    actions: final_.actions?.compactMap { partial in
                        guard let ticker = partial.ticker,
                              let reasoning = partial.reasoning,
                              let action = partial.action,
                              let adj = partial.adjustmentPercentage else { return nil }
                        return RebalanceAction(
                            ticker: ticker,
                            reasoning: reasoning,
                            action: action,
                            adjustmentPercentage: adj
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

    /// Run analysis with a fixed prompt (no tool calling) for controlled model comparison.
    /// All models receive the exact same input so results are directly comparable.
    public func analyzeWithFixedPrompt(model: SystemLanguageModel? = nil) async {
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
                    instructions: Self.instructions
                )
            } else {
                session = LanguageModelSession(
                    instructions: Self.instructions
                )
            }

            let stream = session.streamResponse(
                to: Self.comparisonPrompt,
                generating: PortfolioDriftReport.self
            )

            for try await partial in stream {
                partialReport = partial.content
            }

            if let final_ = partialReport {
                lastReport = PortfolioDriftReport(
                    summary: final_.summary ?? "",
                    analyses: final_.analyses?.compactMap { partial in
                        guard let ticker = partial.ticker,
                              let reasoning = partial.reasoning,
                              let status = partial.status,
                              let drift = partial.driftPercentage else { return nil }
                        return DriftAnalysis(
                            ticker: ticker,
                            reasoning: reasoning,
                            status: status,
                            driftPercentage: drift
                        )
                    } ?? [],
                    actions: final_.actions?.compactMap { partial in
                        guard let ticker = partial.ticker,
                              let reasoning = partial.reasoning,
                              let action = partial.action,
                              let adj = partial.adjustmentPercentage else { return nil }
                        return RebalanceAction(
                            ticker: ticker,
                            reasoning: reasoning,
                            action: action,
                            adjustmentPercentage: adj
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

    private static func sampleBaseReport() -> PortfolioDriftReport {
        PortfolioDriftReport(
            summary: "Portfolio has some drift. Several holdings deviate from targets.",
            analyses: [
                DriftAnalysis(ticker: "AAPL", reasoning: "Above target allocation", status: "over-allocated", driftPercentage: 4.2),
                DriftAnalysis(ticker: "NVDA", reasoning: "Above target allocation", status: "over-allocated", driftPercentage: 3.8),
                DriftAnalysis(ticker: "MSFT", reasoning: "Below target", status: "under-allocated", driftPercentage: -0.9),
                DriftAnalysis(ticker: "GOOGL", reasoning: "Below target", status: "under-allocated", driftPercentage: -0.7),
                DriftAnalysis(ticker: "BRK.B", reasoning: "Above target", status: "over-allocated", driftPercentage: 1.5),
                DriftAnalysis(ticker: "UNH", reasoning: "Below target", status: "under-allocated", driftPercentage: -1.1),
                DriftAnalysis(ticker: "SPY", reasoning: "Below target", status: "under-allocated", driftPercentage: -3.8),
                DriftAnalysis(ticker: "BND", reasoning: "Below target", status: "under-allocated", driftPercentage: -2.9),
            ],
            actions: [
                RebalanceAction(ticker: "AAPL", reasoning: "Sell to reduce position", action: "sell", adjustmentPercentage: 4.2),
                RebalanceAction(ticker: "SPY", reasoning: "Buy to increase position", action: "buy", adjustmentPercentage: 3.8),
                RebalanceAction(ticker: "BND", reasoning: "Buy to increase position", action: "buy", adjustmentPercentage: 2.9),
            ]
        )
    }

    private static func sampleAdapterReport() -> PortfolioDriftReport {
        PortfolioDriftReport(
            summary: "Portfolio shows moderate drift. 5 of 12 holdings are on-target (within ±1%). AAPL and NVDA are the most over-allocated. SPY and BND need the largest additions. Consider tax-loss harvesting on trims.",
            analyses: [
                DriftAnalysis(ticker: "AAPL", reasoning: "Significantly above target at 14.2% vs 10.0% target. Large-cap growth appreciation has driven this overweight.", status: "over-allocated", driftPercentage: 4.2),
                DriftAnalysis(ticker: "NVDA", reasoning: "Moderately above target at 11.8% vs 8.0% target. AI rally has inflated this position.", status: "over-allocated", driftPercentage: 3.8),
                DriftAnalysis(ticker: "MSFT", reasoning: "Within acceptable range at 9.1% vs 10.0% target. Only 0.9% below — no action needed.", status: "on-target", driftPercentage: -0.9),
                DriftAnalysis(ticker: "GOOGL", reasoning: "Within acceptable range at 5.3% vs 6.0% target. 0.7% drift is within tolerance.", status: "on-target", driftPercentage: -0.7),
                DriftAnalysis(ticker: "BRK.B", reasoning: "Moderately above target at 6.5% vs 5.0% target.", status: "over-allocated", driftPercentage: 1.5),
                DriftAnalysis(ticker: "UNH", reasoning: "Slightly below target at 2.9% vs 4.0% target. Just outside the ±1% threshold at -1.1%.", status: "under-allocated", driftPercentage: -1.1),
                DriftAnalysis(ticker: "SPY", reasoning: "Significantly under target at 8.2% vs 12.0% target. Core index position needs adding.", status: "under-allocated", driftPercentage: -3.8),
                DriftAnalysis(ticker: "QQQ", reasoning: "Moderately above target at 5.6% vs 4.0% target.", status: "over-allocated", driftPercentage: 1.6),
                DriftAnalysis(ticker: "BND", reasoning: "Significantly under target at 7.1% vs 10.0% target. Fixed income underweight increases portfolio risk.", status: "under-allocated", driftPercentage: -2.9),
                DriftAnalysis(ticker: "GLD", reasoning: "Moderately above target at 5.4% vs 4.0% target.", status: "over-allocated", driftPercentage: 1.4),
                DriftAnalysis(ticker: "XOM", reasoning: "Within acceptable range at 2.6% vs 2.0% target. 0.6% drift is within tolerance.", status: "on-target", driftPercentage: 0.6),
                DriftAnalysis(ticker: "PG", reasoning: "Slightly below target at 1.4% vs 2.5% target. Just outside ±1% at -1.1%.", status: "under-allocated", driftPercentage: -1.1),
            ],
            actions: [
                RebalanceAction(ticker: "AAPL", reasoning: "Trim position by 4.2%. If in taxable account, check for long-term capital gains treatment before selling.", action: "sell", adjustmentPercentage: 4.2),
                RebalanceAction(ticker: "NVDA", reasoning: "Reduce by 3.8%. Consider selling in lots to optimize tax impact.", action: "sell", adjustmentPercentage: 3.8),
                RebalanceAction(ticker: "SPY", reasoning: "Add 3.8% to restore core index allocation. Use proceeds from AAPL and NVDA trims.", action: "buy", adjustmentPercentage: 3.8),
                RebalanceAction(ticker: "BND", reasoning: "Increase by 2.9% to shore up fixed income allocation and reduce overall portfolio volatility.", action: "buy", adjustmentPercentage: 2.9),
                RebalanceAction(ticker: "UNH", reasoning: "Add 1.1% to reach target. Healthcare provides sector diversification benefit.", action: "buy", adjustmentPercentage: 1.1),
                RebalanceAction(ticker: "PG", reasoning: "Add 1.1% to reach target. Consumer staples provides defensive exposure.", action: "buy", adjustmentPercentage: 1.1),
            ]
        )
    }
}
