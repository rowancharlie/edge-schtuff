import Foundation
import FoundationModels

// MARK: - Investment Router Session (Phase 4)

/// Orchestrates investment queries by classifying intent and dispatching
/// to the appropriate specialized session (drift, earnings, or risk).
/// All routing and analysis happens on-device.
@MainActor
@Observable
public final class InvestmentRouterSession {
    public private(set) var messages: [AssistantMessage] = []
    public private(set) var isProcessing = false
    public private(set) var currentIntent: String?

    // Sub-sessions
    public private(set) var driftSession = PortfolioDriftSession()
    public private(set) var earningsSession = EarningsSignalSession()
    public private(set) var riskSession = RiskAssessmentSession()

    public var errorMessage: String?

    nonisolated public static let routerInstructions = """
    You are an investment assistant router. Given a user's natural language query about \
    their portfolio, classify the intent into one of these categories:

    - "portfolio-drift": Questions about allocation drift, rebalancing, target vs current weights, \
    over/under-allocated positions. Keywords: drift, rebalance, allocation, target, overweight, underweight.
    - "earnings-analysis": Questions about earnings reports, revenue, EPS, guidance, earnings calls, \
    financial results for a specific company. Keywords: earnings, revenue, EPS, guidance, quarterly results.
    - "risk-assessment": Questions about portfolio risk, volatility, beta, concentration, sector exposure, \
    correlation, diversification. Keywords: risk, volatility, beta, concentration, exposure, diversification.
    - "general-question": Anything that doesn't clearly fit the above categories.

    Rules:
    - Always explain your reasoning before classifying
    - Extract any stock ticker mentioned (e.g., "how did AAPL do" → ticker: "AAPL")
    - If no ticker is mentioned, set ticker to empty string
    - Extract account type if mentioned (retirement, taxable), otherwise default to "all"
    - When in doubt between categories, prefer the most specific match
    """

    public init() {}

    /// Check if the on-device model is available.
    public var isModelAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Process a natural language investment query.
    public func processQuery(_ query: String) async {
        guard isModelAvailable else {
            errorMessage = "Apple Intelligence is not available on this device."
            return
        }

        let userMessage = AssistantMessage(role: .user, text: query)
        messages.append(userMessage)

        isProcessing = true
        errorMessage = nil
        currentIntent = nil

        // Step 1: Classify intent
        do {
            let routedIntent = try await classifyIntent(query)
            currentIntent = routedIntent.intent

            let routingMessage = AssistantMessage(
                role: .system,
                text: routingDescription(for: routedIntent),
                intent: routedIntent.intent
            )
            messages.append(routingMessage)

            // Step 2: Dispatch to the right session
            await dispatch(intent: routedIntent)

            // Step 3: Summarize the result
            let summary = buildResultSummary(for: routedIntent)
            let resultMessage = AssistantMessage(
                role: .assistant,
                text: summary,
                intent: routedIntent.intent
            )
            messages.append(resultMessage)

        } catch {
            errorMessage = "Routing failed: \(error.localizedDescription)"
            let errorMsg = AssistantMessage(
                role: .assistant,
                text: "I couldn't process that request. Please try rephrasing your question about portfolio drift, earnings analysis, or risk assessment."
            )
            messages.append(errorMsg)
        }

        isProcessing = false
        currentIntent = nil
    }

    /// Clear conversation history and reset all sub-sessions.
    public func reset() {
        messages = []
        errorMessage = nil
        currentIntent = nil
        earningsSession.reset()
        riskSession.reset()
    }

    // MARK: - Private

    private func classifyIntent(_ query: String) async throws -> RoutedIntent {
        let session = LanguageModelSession(
            instructions: Self.routerInstructions
        )
        let response = try await session.respond(
            to: "Classify this investment query: \"\(query)\"",
            generating: RoutedIntent.self
        )
        return response.content
    }

    private func dispatch(intent: RoutedIntent) async {
        switch intent.intent {
        case "portfolio-drift":
            await driftSession.analyzeDrift(accountType: intent.accountType)

        case "earnings-analysis":
            let ticker = intent.ticker.isEmpty ? "AAPL" : intent.ticker
            await earningsSession.fetchTranscript(ticker: ticker)
            await earningsSession.analyzeEarnings(ticker: ticker)

        case "risk-assessment":
            await riskSession.assessRisk()

        case "general-question":
            // No dispatch needed — handled in summary
            break

        default:
            break
        }
    }

    private func routingDescription(for intent: RoutedIntent) -> String {
        switch intent.intent {
        case "portfolio-drift":
            return "Routing to Portfolio Drift Analysis (\(intent.accountType) account)..."
        case "earnings-analysis":
            let ticker = intent.ticker.isEmpty ? "AAPL" : intent.ticker
            return "Routing to Earnings Signal Extraction for \(ticker)..."
        case "risk-assessment":
            return "Routing to Risk Assessment..."
        case "general-question":
            return "This doesn't match a specific analysis tool. Here's what I can help with:"
        default:
            return "Processing..."
        }
    }

    private func buildResultSummary(for intent: RoutedIntent) -> String {
        switch intent.intent {
        case "portfolio-drift":
            if let report = driftSession.lastReport {
                return report.summary
            } else if let error = driftSession.errorMessage {
                return "Drift analysis encountered an issue: \(error)"
            }
            return "Drift analysis is still processing."

        case "earnings-analysis":
            if let report = earningsSession.lastReport {
                var summary = report.summary
                if !report.figures.isEmpty {
                    let topFigures = report.figures.prefix(3).map { "\($0.metric): \($0.reportedValue) (\($0.vsExpectations))" }
                    summary += "\n\nKey figures: " + topFigures.joined(separator: ", ")
                }
                summary += "\nGuidance: \(report.guidanceDirection) | Sentiment: \(report.sentiment)"
                return summary
            } else if let error = earningsSession.errorMessage {
                return "Earnings analysis encountered an issue: \(error)"
            }
            return "Earnings analysis is still processing."

        case "risk-assessment":
            if let report = riskSession.lastReport {
                var summary = report.summary
                summary += "\n\nOverall Risk: \(report.overallScore)/10 (\(report.overallLevel))"
                if !report.mitigations.isEmpty {
                    let topActions = report.mitigations.prefix(2).map { "[\($0.priority)] \($0.action)" }
                    summary += "\nTop actions: " + topActions.joined(separator: "; ")
                }
                return summary
            } else if let error = riskSession.errorMessage {
                return "Risk assessment encountered an issue: \(error)"
            }
            return "Risk assessment is still processing."

        case "general-question":
            return """
            I can help with three types of investment analysis:

            1. **Portfolio Drift** — "Is my portfolio drifting from targets?" or "Rebalance my retirement account"
            2. **Earnings Analysis** — "Analyze NVDA earnings" or "How did Apple do last quarter?"
            3. **Risk Assessment** — "What are my portfolio risks?" or "Check my concentration risk"

            Try asking one of these!
            """

        default:
            return "I couldn't determine the right analysis to run."
        }
    }
}
