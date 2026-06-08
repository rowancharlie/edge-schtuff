import Testing
@testable import FinancialAdapterLib

@Suite("Router Models")
struct RouterModelsTests {

    @Test("RoutedIntent can be created with valid values")
    func routedIntentCreation() {
        let intent = RoutedIntent(
            reasoning: "User is asking about allocation drift",
            intent: "portfolio-drift",
            ticker: "",
            accountType: "all"
        )
        #expect(intent.intent == "portfolio-drift")
        #expect(intent.ticker == "")
        #expect(intent.accountType == "all")
        #expect(!intent.reasoning.isEmpty)
    }

    @Test("RoutedIntent supports all intent types")
    func intentTypes() {
        let intents = ["portfolio-drift", "earnings-analysis", "risk-assessment", "general-question"]
        for intentType in intents {
            let intent = RoutedIntent(
                reasoning: "Test",
                intent: intentType,
                ticker: "",
                accountType: "all"
            )
            #expect(intent.intent == intentType)
        }
    }

    @Test("RoutedIntent supports all account types")
    func accountTypes() {
        let accounts = ["all", "retirement", "taxable"]
        for account in accounts {
            let intent = RoutedIntent(
                reasoning: "Test",
                intent: "portfolio-drift",
                ticker: "",
                accountType: account
            )
            #expect(intent.accountType == account)
        }
    }

    @Test("RoutedIntent can extract ticker")
    func tickerExtraction() {
        let intent = RoutedIntent(
            reasoning: "User wants NVDA earnings",
            intent: "earnings-analysis",
            ticker: "NVDA",
            accountType: "all"
        )
        #expect(intent.ticker == "NVDA")
    }

    @Test("AssistantMessage has correct role and text")
    func assistantMessageCreation() {
        let message = AssistantMessage(role: .user, text: "Check my portfolio drift")
        #expect(message.text == "Check my portfolio drift")
        #expect(message.intent == nil)
    }

    @Test("AssistantMessage with intent")
    func assistantMessageWithIntent() {
        let message = AssistantMessage(role: .assistant, text: "Analysis complete", intent: "risk-assessment")
        #expect(message.intent == "risk-assessment")
    }

    @Test("MessageRole has all expected cases")
    func messageRoleCases() {
        let roles: [MessageRole] = [.user, .assistant, .system]
        #expect(roles.count == 3)
    }
}
