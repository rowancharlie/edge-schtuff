import SwiftUI
import FoundationModels

// MARK: - Portfolio Drift Detection View (Phase 1)

public struct PortfolioDriftView: View {
    @State private var session = PortfolioDriftSession()
    @State private var showComparison = false
    @State private var baseComparisonSession = PortfolioDriftSession()
    @State private var adapterComparisonSession = PortfolioDriftSession()
    @State private var comparisonRunning = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                if let error = session.errorMessage {
                    errorBanner(error)
                }
                if session.isAnalyzing {
                    if let partial = session.partialReport {
                        streamingSection(partial)
                    } else {
                        analysisProgress
                    }
                } else if let report = session.lastReport {
                    reportSection(report)
                } else {
                    emptyState
                }

                comparisonSection
            }
            .padding()
        }
        .navigationTitle("Portfolio Drift")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button("Analyze") {
                    Task { await session.analyzeDrift() }
                }
                .disabled(session.isAnalyzing || !session.isModelAvailable)
            }
        }
    }

    // MARK: - Adapter Comparison

    private var comparisonSection: some View {
        AdapterComparisonSection(
            domain: .portfolioDrift,
            isExpanded: $showComparison,
            isRunning: comparisonRunning
        ) { adapterModel in
            runComparison(adapterModel: adapterModel)
        } baseContent: {
            driftComparisonPanel(session: baseComparisonSession)
        } adapterContent: {
            driftComparisonPanel(session: adapterComparisonSession)
        }
    }

    private func runComparison(adapterModel: SystemLanguageModel?) {
        comparisonRunning = true
        if baseComparisonSession.isModelAvailable {
            Task {
                async let base: () = baseComparisonSession.analyzeWithFixedPrompt()
                async let adapter: () = adapterComparisonSession.analyzeWithFixedPrompt(model: adapterModel)
                _ = await (base, adapter)
                comparisonRunning = false
            }
        } else {
            baseComparisonSession.loadSampleReport(quality: "base")
            adapterComparisonSession.loadSampleReport(quality: "adapter")
            comparisonRunning = false
        }
    }

    @ViewBuilder
    private func driftComparisonPanel(session: PortfolioDriftSession) -> some View {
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

                ForEach(report.analyses, id: \.ticker) { analysis in
                    HStack {
                        Text(analysis.ticker).font(.caption.bold())
                        Spacer()
                        Text(statusLabel(analysis.status))
                            .font(.caption2.bold())
                            .foregroundStyle(statusColor(analysis.status))
                        Text(String(format: "%+.1f%%", analysis.driftPercentage))
                            .font(.caption2.monospacedDigit())
                    }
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
                Text("Portfolio Drift Detection")
                    .font(.title2.bold())
                Text("On-device analysis — no data leaves your device")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Feature description
            Text("Continuously monitor how your portfolio's actual allocations compare to your target strategy. Drift detection identifies positions that have grown beyond — or fallen below — their intended weight, helping you stay disciplined and rebalance before small misalignments become costly.")
                .font(.callout)
                .foregroundStyle(.secondary)

            // Adapter benefits
            VStack(alignment: .leading, spacing: 8) {
                Label("Why a Custom Adapter?", systemImage: "arrow.triangle.branch")
                    .font(.subheadline.bold())
                    .foregroundStyle(.purple)

                VStack(alignment: .leading, spacing: 6) {
                    benefitRow(
                        icon: "scope",
                        text: "The base ~3B model struggles with precise allocation math. A fine-tuned adapter dramatically improves drift percentage calculations and threshold classification."
                    )
                    benefitRow(
                        icon: "checkmark.seal",
                        text: "Trained on 200+ portfolio scenarios, the adapter learns the ±1% on-target threshold, correctly distinguishing boundary cases the base model often misclassifies."
                    )
                    benefitRow(
                        icon: "dollarsign.arrow.trianglehead.counterclockwise.rotate.90",
                        text: "Adapter-generated rebalancing recommendations account for tax implications, lot selection, and minimum trade sizes — domain knowledge absent from the base model."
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
                    howItWorksStep(number: "1", title: "Fetch", description: "The model calls the fetchPortfolio tool to retrieve your current holdings and target allocations.")
                    howItWorksStep(number: "2", title: "Compare", description: "Each holding's current weight is compared against its target. Drift = current % minus target %.")
                    howItWorksStep(number: "3", title: "Classify", description: "Holdings are classified as over-allocated, under-allocated, or on-target (within ±1%).")
                    howItWorksStep(number: "4", title: "Recommend", description: "The model suggests minimum trades needed to rebalance, considering tax impact.")
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))

            // Key Terms
            VStack(alignment: .leading, spacing: 10) {
                Label("Understanding the Results", systemImage: "info.circle")
                    .font(.subheadline.bold())

                VStack(alignment: .leading, spacing: 8) {
                    driftGlossaryRow(
                        term: "Drift Percentage",
                        explanation: "The difference between a holding's current weight and its target weight (current % minus target %). A positive drift means over-allocated; negative means under-allocated."
                    )
                    driftGlossaryRow(
                        term: "Over-Allocated / Under-Allocated / On-Target",
                        explanation: "Holdings drifting more than ±1% from their target are flagged as over- or under-allocated. Those within ±1% are considered on-target — small fluctuations are normal and don't warrant a trade."
                    )
                    driftGlossaryRow(
                        term: "Target Allocation",
                        explanation: "The intended portfolio weight for each holding, set by your investment strategy. Targets reflect your desired balance across asset classes, sectors, and individual positions."
                    )
                    driftGlossaryRow(
                        term: "Rebalancing Actions",
                        explanation: "Specific buy/sell/hold recommendations to bring your portfolio back to target weights. The model suggests the minimum number of trades needed and considers tax implications — for example, avoiding short-term capital gains when possible."
                    )
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func benefitRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.purple)
                .frame(width: 16)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func driftGlossaryRow(term: String, explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(term)
                .font(.caption.bold())
            Text(explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func howItWorksStep(number: String, title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(number)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(.blue, in: Circle())
                Text(title)
                    .font(.caption.bold())
            }
            Text(description)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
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
            Text("Fetching portfolio data...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Streaming (partial results)

    private func streamingSection(_ partial: PortfolioDriftReport.PartiallyGenerated) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ProgressView()
                    .controlSize(.small)
                Text("Analyzing...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let summary = partial.summary {
                Text(summary)
                    .font(.body)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .contentTransition(.opacity)
            }

            if let analyses = partial.analyses, !analyses.isEmpty {
                Text("Holdings Analysis")
                    .font(.headline)

                ForEach(Array(analyses.enumerated()), id: \.offset) { _, analysis in
                    partialDriftRow(analysis)
                }
            }

            if let actions = partial.actions, !actions.isEmpty {
                Text("Rebalancing Actions")
                    .font(.headline)

                ForEach(Array(actions.enumerated()), id: \.offset) { _, action in
                    partialActionRow(action)
                }
            }
        }
        .animation(.default, value: partial.summary)
    }

    private func partialDriftRow(_ analysis: DriftAnalysis.PartiallyGenerated) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(analysis.ticker ?? "...").font(.headline)
                if let reasoning = analysis.reasoning {
                    Text(reasoning).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let status = analysis.status, let drift = analysis.driftPercentage {
                VStack(alignment: .trailing) {
                    Text(statusLabel(status))
                        .font(.caption.bold())
                        .foregroundStyle(statusColor(status))
                    Text(String(format: "%+.1f%%", drift))
                        .font(.caption.monospacedDigit())
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func partialActionRow(_ action: RebalanceAction.PartiallyGenerated) -> some View {
        HStack {
            if let act = action.action {
                Image(systemName: actionIcon(act))
                    .foregroundStyle(actionColor(act))
            }
            VStack(alignment: .leading) {
                Text("\(action.action?.uppercased() ?? "...") \(action.ticker ?? "")")
                    .font(.subheadline.bold())
                if let reasoning = action.reasoning {
                    Text(reasoning).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let adj = action.adjustmentPercentage {
                Text(String(format: "%.1f%%", adj))
                    .font(.caption.monospacedDigit())
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Complete Report

    private func reportSection(_ report: PortfolioDriftReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(report.summary)
                .font(.body)
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

            Text("Holdings Analysis")
                .font(.headline)

            ForEach(report.analyses, id: \.ticker) { analysis in
                driftRow(analysis)
            }

            if !report.actions.isEmpty {
                Text("Rebalancing Actions")
                    .font(.headline)
                    .padding(.top, 8)

                ForEach(report.actions, id: \.ticker) { action in
                    actionRow(action)
                }
            }
        }
    }

    private func driftRow(_ analysis: DriftAnalysis) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(analysis.ticker).font(.headline)
                Text(analysis.reasoning).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(statusLabel(analysis.status))
                    .font(.caption.bold())
                    .foregroundStyle(statusColor(analysis.status))
                Text(String(format: "%+.1f%%", analysis.driftPercentage))
                    .font(.caption.monospacedDigit())
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func actionRow(_ action: RebalanceAction) -> some View {
        HStack {
            Image(systemName: actionIcon(action.action))
                .foregroundStyle(actionColor(action.action))
            VStack(alignment: .leading) {
                Text("\(action.action.uppercased()) \(action.ticker)")
                    .font(.subheadline.bold())
                Text(action.reasoning)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: "%.1f%%", action.adjustmentPercentage))
                .font(.caption.monospacedDigit())
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.pie")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Tap Analyze to check your portfolio drift")
                .foregroundStyle(.secondary)
            if !session.isModelAvailable {
                Text("Apple Intelligence required — enable in Settings")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Helpers

    private func statusLabel(_ status: String) -> String {
        switch status {
        case "over-allocated": "OVER"
        case "under-allocated": "UNDER"
        case "on-target": "ON TARGET"
        default: status.uppercased()
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status {
        case "over-allocated": .orange
        case "under-allocated": .red
        case "on-target": .green
        default: .primary
        }
    }

    private func actionIcon(_ action: String) -> String {
        switch action {
        case "buy": "arrow.up.circle.fill"
        case "sell": "arrow.down.circle.fill"
        case "hold": "pause.circle.fill"
        default: "questionmark.circle"
        }
    }

    private func actionColor(_ action: String) -> Color {
        switch action {
        case "buy": .green
        case "sell": .red
        case "hold": .secondary
        default: .primary
        }
    }
}

// MARK: - Preview Helpers

/// A static preview wrapper that displays a completed drift report without needing the model.
struct PortfolioDriftPreview: View {
    let report = PortfolioDriftReport(
        summary: "Portfolio has significant drift requiring attention. AAPL and NVDA are heavily over-allocated due to the AI rally, while bonds (BND, TLT) are significantly underweight. 5 of 18 holdings have drifted more than 2% from targets. Recommend rebalancing with tax-loss harvesting on XOM and PFE.",
        analyses: [
            DriftAnalysis(ticker: "AAPL", reasoning: "Significantly over target at 14.2% vs 10.0% target, 4.2% above allocation", status: "over-allocated", driftPercentage: 4.2),
            DriftAnalysis(ticker: "NVDA", reasoning: "Significantly over target at 11.8% vs 8.0% target, 3.8% above allocation", status: "over-allocated", driftPercentage: 3.8),
            DriftAnalysis(ticker: "SPY", reasoning: "Significantly under target at 8.2% vs 12.0% target, 3.8% below allocation", status: "under-allocated", driftPercentage: -3.8),
            DriftAnalysis(ticker: "BND", reasoning: "Significantly under target at 7.1% vs 10.0% target, 2.9% below allocation", status: "under-allocated", driftPercentage: -2.9),
            DriftAnalysis(ticker: "MSFT", reasoning: "Within acceptable range at 9.1% vs 10.0% target", status: "on-target", driftPercentage: -0.9),
            DriftAnalysis(ticker: "GOOGL", reasoning: "Within acceptable range at 5.3% vs 6.0% target", status: "on-target", driftPercentage: -0.7),
        ],
        actions: [
            RebalanceAction(ticker: "AAPL", reasoning: "Trim position by 4.2%. Long-term gains — consider spreading across tax years.", action: "sell", adjustmentPercentage: 4.2),
            RebalanceAction(ticker: "NVDA", reasoning: "Reduce by 3.8%. Caution: short-term gains trigger ordinary income rates.", action: "sell", adjustmentPercentage: 3.8),
            RebalanceAction(ticker: "SPY", reasoning: "Increase by 3.8% to reach target. Use proceeds from AAPL/NVDA trims.", action: "buy", adjustmentPercentage: 3.8),
            RebalanceAction(ticker: "BND", reasoning: "Buy additional shares to close the 2.9% gap from target.", action: "buy", adjustmentPercentage: 2.9),
        ]
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Portfolio Drift Detection")
                        .font(.title2.bold())
                    Text("On-device analysis — no data leaves your device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(report.summary)
                    .font(.body)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

                Text("Holdings Analysis")
                    .font(.headline)

                ForEach(report.analyses, id: \.ticker) { analysis in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(analysis.ticker).font(.headline)
                            Text(analysis.reasoning).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(analysis.status == "over-allocated" ? "OVER" : analysis.status == "under-allocated" ? "UNDER" : "ON TARGET")
                                .font(.caption.bold())
                                .foregroundStyle(analysis.status == "over-allocated" ? .orange : analysis.status == "under-allocated" ? .red : .green)
                            Text(String(format: "%+.1f%%", analysis.driftPercentage))
                                .font(.caption.monospacedDigit())
                        }
                    }
                    .padding()
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
                }

                Text("Rebalancing Actions")
                    .font(.headline)
                    .padding(.top, 8)

                ForEach(report.actions, id: \.ticker) { action in
                    HStack {
                        Image(systemName: action.action == "buy" ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .foregroundStyle(action.action == "buy" ? .green : .red)
                        VStack(alignment: .leading) {
                            Text("\(action.action.uppercased()) \(action.ticker)")
                                .font(.subheadline.bold())
                            Text(action.reasoning)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(String(format: "%.1f%%", action.adjustmentPercentage))
                            .font(.caption.monospacedDigit())
                    }
                    .padding()
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding()
        }
        .navigationTitle("Portfolio Drift")
    }
}

// MARK: - Previews

#Preview("Empty State") {
    NavigationStack {
        PortfolioDriftView()
    }
}

#Preview("Completed Analysis") {
    NavigationStack {
        PortfolioDriftPreview()
    }
    .frame(width: 700, height: 800)
}
