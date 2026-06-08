import SwiftUI
import FoundationModels

// MARK: - Earnings Signal Extraction View (Phase 2)

public struct EarningsSignalView: View {
    @State private var session = EarningsSignalSession()
    @State private var tickerInput = ""
    @State private var activeTicker = ""
    @State private var showTranscript = false
    @State private var showComparison = false
    @State private var baseComparisonSession = EarningsSignalSession()
    @State private var adapterComparisonSession = EarningsSignalSession()
    @State private var comparisonRunning = false

    private let quickPicks = ["AAPL", "NVDA", "MSFT", "GOOGL", "AMZN", "META", "TSLA", "JPM"]

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                tickerInputSection
                dataSourceBadge
                if let error = session.errorMessage {
                    errorBanner(error)
                }
                if !activeTicker.isEmpty {
                    transcriptSection
                    historyLink
                }
                if session.isAnalyzing {
                    if let partial = session.partialReport {
                        streamingSection(partial)
                    } else {
                        analysisProgress
                    }
                } else if let report = session.lastReport {
                    reportSection(report)
                } else if activeTicker.isEmpty {
                    emptyState
                }

                comparisonSection
            }
            .padding()
        }
        .navigationTitle("Earnings Signals")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button("Analyze") {
                    Task { await session.analyzeEarnings(ticker: activeTicker) }
                }
                .disabled(session.isAnalyzing || !session.isModelAvailable || activeTicker.isEmpty)
            }
        }
    }

    // MARK: - Adapter Comparison

    private var comparisonSection: some View {
        AdapterComparisonSection(
            domain: .earningsSignal,
            isExpanded: $showComparison,
            isRunning: comparisonRunning
        ) { adapterModel in
            runComparison(adapterModel: adapterModel)
        } baseContent: {
            earningsComparisonPanel(session: baseComparisonSession)
        } adapterContent: {
            earningsComparisonPanel(session: adapterComparisonSession)
        }
    }

    private func runComparison(adapterModel: SystemLanguageModel?) {
        let ticker = activeTicker.isEmpty ? "AAPL" : activeTicker
        comparisonRunning = true
        if baseComparisonSession.isModelAvailable {
            Task {
                async let base: () = baseComparisonSession.analyzeEarnings(ticker: ticker)
                async let adapter: () = adapterComparisonSession.analyzeEarnings(ticker: ticker, model: adapterModel)
                _ = await (base, adapter)
                comparisonRunning = false
            }
        } else {
            baseComparisonSession.loadSampleReport(quality: "base", ticker: ticker)
            adapterComparisonSession.loadSampleReport(quality: "adapter", ticker: ticker)
            comparisonRunning = false
        }
    }

    @ViewBuilder
    private func earningsComparisonPanel(session: EarningsSignalSession) -> some View {
        if session.isAnalyzing {
            HStack {
                ProgressView().controlSize(.small)
                Text("Analyzing...").font(.caption).foregroundStyle(.secondary)
            }
        } else if let report = session.lastReport {
            VStack(alignment: .leading, spacing: 6) {
                Text(report.summary)
                    .font(.caption)
                    .lineLimit(3)

                ForEach(Array(report.figures.prefix(5).enumerated()), id: \.offset) { _, figure in
                    HStack {
                        Text(figure.metric).font(.caption.bold())
                        Spacer()
                        Text(figure.reportedValue).font(.caption2.monospacedDigit())
                        expectationBadge(figure.vsExpectations)
                    }
                }

                HStack {
                    Text("Sentiment:").font(.caption2)
                    sentimentBadge(report.sentiment)
                    Spacer()
                    Text("Guidance:").font(.caption2)
                    guidanceBadge(report.guidanceDirection)
                }
            }
        } else {
            Text("Run comparison to see results")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title
            VStack(alignment: .leading, spacing: 4) {
                Text("Earnings Signal Extraction")
                    .font(.title2.bold())
                Text("Real SEC EDGAR data analyzed on-device with Apple Intelligence")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Feature description
            Text("Turn dense earnings press releases into structured, actionable intelligence. The model reads real filings from SEC EDGAR and extracts key financial figures, guidance direction, overall sentiment, and notable signals — all without sending a single byte off your device.")
                .font(.callout)
                .foregroundStyle(.secondary)

            // Adapter benefits
            VStack(alignment: .leading, spacing: 8) {
                Label("Why a Custom Adapter?", systemImage: "arrow.triangle.branch")
                    .font(.subheadline.bold())
                    .foregroundStyle(.purple)

                VStack(alignment: .leading, spacing: 6) {
                    earningsBenefitRow(
                        icon: "text.magnifyingglass",
                        text: "Earnings reports use specialized financial language (non-GAAP, YoY comps, raised/maintained guidance). A fine-tuned adapter recognizes these patterns far more reliably than the base model."
                    )
                    earningsBenefitRow(
                        icon: "chart.bar.xaxis.ascending",
                        text: "The adapter learns to extract exact dollar amounts, percentages, and growth rates from unstructured text, correctly pairing metrics with their reported values and context."
                    )
                    earningsBenefitRow(
                        icon: "brain.head.profile",
                        text: "Sentiment and guidance classification improve significantly — the base model often defaults to 'neutral', while the adapter distinguishes nuanced bullish/bearish signals in management commentary."
                    )
                }
            }
            .padding()
            .background(.purple.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))

            // How It Works
            VStack(alignment: .leading, spacing: 8) {
                Label("How It Works", systemImage: "gearshape.2")
                    .font(.subheadline.bold())

                HStack(alignment: .top, spacing: 12) {
                    earningsHowItWorksStep(number: "1", title: "Fetch", description: "The app downloads the latest 8-K earnings press release from SEC EDGAR (free, no auth required).")
                    earningsHowItWorksStep(number: "2", title: "Parse", description: "HTML is stripped and the text is truncated to fit the 4K token context window, keeping the most important sections.")
                    earningsHowItWorksStep(number: "3", title: "Extract", description: "The on-device model reads the text and extracts financial figures, guidance, sentiment, and notable signals into structured data.")
                    earningsHowItWorksStep(number: "4", title: "Present", description: "Results stream in progressively — you see figures and sentiment as the model generates them, not just at the end.")
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))

            // Key Terms
            VStack(alignment: .leading, spacing: 10) {
                Label("Understanding the Results", systemImage: "info.circle")
                    .font(.subheadline.bold())

                VStack(alignment: .leading, spacing: 8) {
                    glossaryRow(
                        term: "Beat / Met / Missed",
                        explanation: "How a reported figure compared to the Wall Street analyst consensus estimate (the average prediction from analysts covering the stock). Beat means the number came in higher than expected, met means roughly in line, and missed means lower. When the press release doesn't state the consensus, the model marks it as not stated."
                    )
                    glossaryRow(
                        term: "Guidance Direction",
                        explanation: "Whether management raised, maintained, or lowered their forward-looking outlook for the next quarter or full year. Raised guidance is typically bullish; lowered guidance signals caution."
                    )
                    glossaryRow(
                        term: "Sentiment",
                        explanation: "The overall tone of the earnings report — bullish (optimistic outlook, strong results), bearish (cautious tone, weak results), or neutral (mixed signals). Based on the full text, not just one metric."
                    )
                    glossaryRow(
                        term: "Notable Signals",
                        explanation: "Key events flagged by the model: positive/negative surprises, strategic shifts (new business lines, acquisitions), risk warnings, or shareholder actions (buybacks, dividends)."
                    )
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func earningsBenefitRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.purple)
                .frame(width: 16)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func glossaryRow(term: String, explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(term)
                .font(.caption.bold())
            Text(explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func earningsHowItWorksStep(number: String, title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(number)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(.orange, in: Circle())
                Text(title)
                    .font(.caption.bold())
            }
            Text(description)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: - Ticker Input

    private var tickerInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Enter ticker symbol", text: $tickerInput)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { fetchForTicker() }
                    .frame(maxWidth: 200)

                Button("Fetch") { fetchForTicker() }
                    .buttonStyle(.borderedProminent)
                    .disabled(tickerInput.trimmingCharacters(in: .whitespaces).isEmpty || session.isFetchingData)

                if session.isFetchingData {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            // Quick pick buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(quickPicks, id: \.self) { ticker in
                        Button(ticker) {
                            tickerInput = ticker
                            fetchForTicker()
                        }
                        .buttonStyle(.bordered)
                        .tint(activeTicker == ticker ? .blue : .secondary)
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    private func fetchForTicker() {
        let ticker = tickerInput.trimmingCharacters(in: .whitespaces).uppercased()
        guard !ticker.isEmpty else { return }
        activeTicker = ticker
        tickerInput = ticker
        session.reset()
        Task {
            await session.fetchTranscript(ticker: ticker)
            await session.fetchHistory(ticker: ticker)
        }
    }

    // MARK: - Data Source Badge

    @ViewBuilder
    private var dataSourceBadge: some View {
        switch session.dataSource {
        case .edgar(let filingDate, _):
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                Text("SEC EDGAR")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
                Text("8-K filed \(filingDate)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.green.opacity(0.1), in: Capsule())
        case .mock:
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                Text("Mock Data")
                    .font(.caption.bold())
                    .foregroundStyle(.yellow)
                Text("Offline fallback")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.yellow.opacity(0.1), in: Capsule())
        case .unavailable:
            EmptyView()
        }
    }

    // MARK: - Transcript Viewer

    private var transcriptSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation { showTranscript.toggle() }
            } label: {
                HStack {
                    Image(systemName: "doc.text")
                    Text("Earnings Report")
                        .font(.headline)
                    Spacer()
                    Text(showTranscript ? "Hide" : "Show")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Image(systemName: showTranscript ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showTranscript {
                Divider()
                    .padding(.vertical, 8)

                if let text = session.transcriptText {
                    Text(text)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.primary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if session.isFetchingData {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text("Fetching from SEC EDGAR...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("No transcript available.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - History Link

    @ViewBuilder
    private var historyLink: some View {
        if let financials = session.xbrlFinancials, !financials.revenue.isEmpty {
            NavigationLink {
                EarningsHistoryView(financials: financials)
            } label: {
                HStack {
                    Image(systemName: "chart.bar.xaxis")
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Financial History")
                            .font(.subheadline.bold())
                        Text("\(financials.revenue.count) quarters of data from SEC EDGAR")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Error

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .foregroundStyle(.red)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Loading

    private var analysisProgress: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Analyzing with Apple Intelligence...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Streaming (partial results)

    private func streamingSection(_ partial: EarningsSignalReport.PartiallyGenerated) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ProgressView()
                    .controlSize(.small)
                Text("Extracting signals...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let summary = partial.summary {
                summaryCard(summary)
            }

            if let figures = partial.figures, !figures.isEmpty {
                Text("Key Figures")
                    .font(.headline)
                ForEach(Array(figures.enumerated()), id: \.offset) { _, figure in
                    partialFigureRow(figure)
                }
            }

            if let sentiment = partial.sentiment {
                partialSentimentCard(
                    reasoning: partial.sentimentReasoning,
                    sentiment: sentiment
                )
            }
        }
        .animation(.default, value: partial.summary)
    }

    private func partialFigureRow(_ figure: FinancialFigure.PartiallyGenerated) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(figure.metric ?? "...")
                    .font(.subheadline.bold())
                if let context = figure.context {
                    Text(context)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if let value = figure.reportedValue {
                    Text(value)
                        .font(.subheadline.monospacedDigit())
                }
                if let vs = figure.vsExpectations {
                    expectationBadge(vs)
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func partialSentimentCard(reasoning: String?, sentiment: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sentiment")
                    .font(.headline)
                Spacer()
                sentimentBadge(sentiment)
            }
            if let reasoning {
                Text(reasoning)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Complete Report

    private func reportSection(_ report: EarningsSignalReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            summaryCard(report.summary)
            figuresSection(report.figures)
            guidanceCard(reasoning: report.guidanceReasoning, direction: report.guidanceDirection)
            sentimentCard(reasoning: report.sentimentReasoning, sentiment: report.sentiment)
            if !report.signals.isEmpty {
                signalsSection(report.signals)
            }
        }
    }

    private func summaryCard(_ summary: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Summary")
                .font(.headline)
            Text(summary)
                .font(.body)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func figuresSection(_ figures: [FinancialFigure]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Key Figures")
                .font(.headline)

            ForEach(Array(figures.enumerated()), id: \.offset) { _, figure in
                figureRow(figure)
            }
        }
    }

    private func figureRow(_ figure: FinancialFigure) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(figure.metric)
                    .font(.subheadline.bold())
                Text(figure.context)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(figure.reportedValue)
                    .font(.subheadline.monospacedDigit())
                expectationBadge(figure.vsExpectations)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func guidanceCard(reasoning: String, direction: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Forward Guidance")
                    .font(.headline)
                Spacer()
                guidanceBadge(direction)
            }
            Text(reasoning)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func sentimentCard(reasoning: String, sentiment: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Overall Sentiment")
                    .font(.headline)
                Spacer()
                sentimentBadge(sentiment)
            }
            Text(reasoning)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func signalsSection(_ signals: [NotableSignal]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Notable Signals")
                .font(.headline)

            ForEach(Array(signals.enumerated()), id: \.offset) { _, signal in
                signalRow(signal)
            }
        }
    }

    private func signalRow(_ signal: NotableSignal) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: signalIcon(signal.category))
                .foregroundStyle(signalColor(signal.category))
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(signal.headline)
                    .font(.subheadline.bold())
                Text(signal.reasoning)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(signalLabel(signal.category))
                .font(.caption2.bold())
                .foregroundStyle(signalColor(signal.category))
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Enter a ticker symbol to fetch real earnings data from SEC EDGAR")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if !session.isModelAvailable {
                Text("Apple Intelligence required for AI analysis — enable in Settings")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Badges & Helpers

    private func expectationBadge(_ vs: String) -> some View {
        Text(vs.uppercased())
            .font(.caption2.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(expectationColor(vs).opacity(0.15), in: Capsule())
            .foregroundStyle(expectationColor(vs))
    }

    private func guidanceBadge(_ direction: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: guidanceIcon(direction))
            Text(direction.uppercased())
        }
        .font(.caption.bold())
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(guidanceColor(direction).opacity(0.15), in: Capsule())
        .foregroundStyle(guidanceColor(direction))
    }

    private func sentimentBadge(_ sentiment: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: sentimentIcon(sentiment))
            Text(sentiment.uppercased())
        }
        .font(.caption.bold())
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(sentimentColor(sentiment).opacity(0.15), in: Capsule())
        .foregroundStyle(sentimentColor(sentiment))
    }

    private func expectationColor(_ vs: String) -> Color {
        switch vs {
        case "beat": .green
        case "met": .yellow
        case "missed": .red
        default: .secondary
        }
    }

    private func guidanceIcon(_ direction: String) -> String {
        switch direction {
        case "raised": "arrow.up.right"
        case "maintained": "arrow.right"
        case "lowered": "arrow.down.right"
        default: "minus"
        }
    }

    private func guidanceColor(_ direction: String) -> Color {
        switch direction {
        case "raised": .green
        case "maintained": .yellow
        case "lowered": .red
        default: .secondary
        }
    }

    private func sentimentIcon(_ sentiment: String) -> String {
        switch sentiment {
        case "bullish": "arrow.up.circle.fill"
        case "bearish": "arrow.down.circle.fill"
        case "neutral": "minus.circle.fill"
        default: "questionmark.circle"
        }
    }

    private func sentimentColor(_ sentiment: String) -> Color {
        switch sentiment {
        case "bullish": .green
        case "bearish": .red
        case "neutral": .yellow
        default: .secondary
        }
    }

    private func signalIcon(_ category: String) -> String {
        switch category {
        case "positive-surprise": "star.fill"
        case "negative-surprise": "exclamationmark.triangle.fill"
        case "guidance-change": "chart.line.uptrend.xyaxis"
        case "strategic-shift": "arrow.triangle.branch"
        case "risk-warning": "shield.exclamationmark"
        case "shareholder-action": "dollarsign.circle.fill"
        default: "circle.fill"
        }
    }

    private func signalColor(_ category: String) -> Color {
        switch category {
        case "positive-surprise": .green
        case "negative-surprise": .red
        case "guidance-change": .blue
        case "strategic-shift": .purple
        case "risk-warning": .orange
        case "shareholder-action": .teal
        default: .secondary
        }
    }

    private func signalLabel(_ category: String) -> String {
        category.replacingOccurrences(of: "-", with: " ").uppercased()
    }
}

// MARK: - Previews

#Preview("Empty State") {
    NavigationStack {
        EarningsSignalView()
    }
}
