import SwiftUI

// MARK: - Investment Assistant View (Phase 4)

public struct InvestmentAssistantView: View {
    @State private var router = InvestmentRouterSession()
    @State private var queryText = ""

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        welcomeCard

                        ForEach(router.messages) { message in
                            messageRow(message)
                                .id(message.id)
                        }

                        if router.isProcessing {
                            processingIndicator
                        }
                    }
                    .padding()
                }
                .onChange(of: router.messages.count) {
                    if let last = router.messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            // Input bar
            inputBar
        }
        .navigationTitle("Investment Assistant")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button("Clear") {
                    router.reset()
                }
                .disabled(router.messages.isEmpty && !router.isProcessing)
            }
        }
    }

    // MARK: - Welcome Card

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "brain.head.profile.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                Text("Investment Assistant")
                    .font(.title3.bold())
            }

            Text("Ask me anything about your portfolio. I'll route your question to the right analysis tool.")
                .font(.callout)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                suggestionButton("Is my portfolio drifting from targets?", icon: "chart.bar.fill")
                suggestionButton("Analyze NVDA earnings", icon: "doc.text.magnifyingglass")
                suggestionButton("What are my biggest portfolio risks?", icon: "shield.checkered")
            }

            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.green)
                Text("All analysis on-device — your data never leaves this device")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func suggestionButton(_ text: String, icon: String) -> some View {
        Button {
            queryText = text
            submitQuery()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .frame(width: 16)
                Text(text)
                    .font(.caption)
            }
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
        .disabled(router.isProcessing)
    }

    // MARK: - Message Row

    private func messageRow(_ message: AssistantMessage) -> some View {
        HStack(alignment: .top, spacing: 8) {
            switch message.role {
            case .user:
                Spacer(minLength: 60)
                Text(message.text)
                    .font(.body)
                    .padding(10)
                    .background(.blue.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, alignment: .trailing)

            case .system:
                Image(systemName: intentIcon(message.intent))
                    .foregroundStyle(intentColor(message.intent))
                    .frame(width: 20)
                Text(message.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .italic()
                Spacer()

            case .assistant:
                Image(systemName: "brain.head.profile.fill")
                    .foregroundStyle(.purple)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 8) {
                    Text(message.text)
                        .font(.body)

                    if let intent = message.intent {
                        navigationLink(for: intent)
                    }
                }
                .padding(10)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
                Spacer(minLength: 40)
            }
        }
    }

    private func navigationLink(for intent: String) -> some View {
        Group {
            switch intent {
            case "portfolio-drift":
                if router.driftSession.lastReport != nil {
                    NavigationLink("View Full Drift Report") {
                        PortfolioDriftView()
                    }
                    .font(.caption.bold())
                }
            case "earnings-analysis":
                if router.earningsSession.lastReport != nil {
                    NavigationLink("View Full Earnings Report") {
                        EarningsSignalView()
                    }
                    .font(.caption.bold())
                }
            case "risk-assessment":
                if router.riskSession.lastReport != nil {
                    NavigationLink("View Full Risk Report") {
                        RiskAssessmentView()
                    }
                    .font(.caption.bold())
                }
            default:
                EmptyView()
            }
        }
    }

    // MARK: - Processing Indicator

    private var processingIndicator: some View {
        HStack(spacing: 8) {
            Image(systemName: "brain.head.profile.fill")
                .foregroundStyle(.purple)
                .frame(width: 20)
            ProgressView().controlSize(.small)
            if let intent = router.currentIntent {
                Text(processingLabel(intent))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Classifying your query...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField("Ask about your portfolio...", text: $queryText)
                .textFieldStyle(.plain)
                .onSubmit { submitQuery() }

            Button {
                submitQuery()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(queryText.trimmingCharacters(in: .whitespaces).isEmpty || router.isProcessing ? Color.secondary : Color.purple)
            }
            .buttonStyle(.plain)
            .disabled(queryText.trimmingCharacters(in: .whitespaces).isEmpty || router.isProcessing)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private func submitQuery() {
        let trimmed = queryText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !router.isProcessing else { return }
        queryText = ""
        Task { await router.processQuery(trimmed) }
    }

    // MARK: - Helpers

    private func intentIcon(_ intent: String?) -> String {
        switch intent {
        case "portfolio-drift": "chart.bar.fill"
        case "earnings-analysis": "doc.text.magnifyingglass"
        case "risk-assessment": "shield.checkered"
        case "general-question": "questionmark.circle"
        default: "circle"
        }
    }

    private func intentColor(_ intent: String?) -> Color {
        switch intent {
        case "portfolio-drift": .blue
        case "earnings-analysis": .orange
        case "risk-assessment": .red
        case "general-question": .secondary
        default: .secondary
        }
    }

    private func processingLabel(_ intent: String) -> String {
        switch intent {
        case "portfolio-drift": "Analyzing portfolio drift..."
        case "earnings-analysis": "Extracting earnings signals..."
        case "risk-assessment": "Assessing portfolio risk..."
        default: "Processing..."
        }
    }
}

// MARK: - Previews

#Preview("Investment Assistant") {
    NavigationStack {
        InvestmentAssistantView()
    }
    .frame(width: 700, height: 600)
}
