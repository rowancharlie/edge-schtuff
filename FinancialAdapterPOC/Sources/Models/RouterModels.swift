import Foundation
import FoundationModels

// MARK: - Investment Router Models (Phase 4)

/// Intent classification result from the router.
@Generable
public struct RoutedIntent {
    @Guide(description: "Reasoning about which capability best matches the user's query")
    public let reasoning: String

    @Guide(.anyOf(["portfolio-drift", "earnings-analysis", "risk-assessment", "general-question"]))
    public let intent: String

    @Guide(description: "Stock ticker extracted from the query, if any (e.g. AAPL, NVDA). Empty string if none.")
    public let ticker: String

    @Guide(description: "Account type extracted from the query (all, retirement, taxable). Default: all")
    @Guide(.anyOf(["all", "retirement", "taxable"]))
    public let accountType: String
}

/// A single message in the assistant conversation.
public struct AssistantMessage: Identifiable {
    public let id = UUID()
    public let role: MessageRole
    public let text: String
    public let intent: String?
    public let timestamp: Date

    public init(role: MessageRole, text: String, intent: String? = nil) {
        self.role = role
        self.text = text
        self.intent = intent
        self.timestamp = Date()
    }
}

/// Role of a message in the conversation.
public enum MessageRole {
    case user
    case assistant
    case system
}
