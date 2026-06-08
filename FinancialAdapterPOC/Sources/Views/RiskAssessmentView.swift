import SwiftUI
import FoundationModels

// MARK: - Risk Assessment View (Phase 3)

public struct RiskAssessmentView: View {
    @State private var session = RiskAssessmentSession()
    @State private var showComparison = false
    @State private var baseComparisonSession = RiskAssessmentSession()
    @State private var adapterComparisonSession = RiskAssessmentSession()
    @State private var comparisonRunning = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                privacyBadge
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
        .navigationTitle("Risk Assessment")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button("Assess Risk") {
                    Task { await session.assessRisk() }
                }
                .disabled(session.isAnalyzing || !session.isModelAvailable)
            }
        }
    }

    // MARK: - Adapter Comparison

    private var comparisonSection: some View {
        AdapterComparisonSection(
            domain: .riskAssessment,
            isExpanded: $showComparison,
            isRunning: comparisonRunning
        ) { adapterModel in
            runComparison(adapterModel: adapterModel)
        } baseContent: {
            riskComparisonPanel(session: baseComparisonSession)
        } adapterContent: {
            riskComparisonPanel(session: adapterComparisonSession)
        }
    }

    private func runComparison(adapterModel: SystemLanguageModel?) {
        comparisonRunning = true
        if baseComparisonSession.isModelAvailable {
            Task {
                async let base: () = baseComparisonSession.assessRisk()
                async let adapter: () = adapterComparisonSession.assessRisk(model: adapterModel)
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
    private func riskComparisonPanel(session: RiskAssessmentSession) -> some View {
        if session.isAnalyzing {
            HStack {
                ProgressView().controlSize(.small)
                Text("Assessing...").font(.caption).foregroundStyle(.secondary)
            }
        } else if let report = session.lastReport {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Score: \(report.overallScore)/10")
                        .font(.caption.bold())
                    riskLevelBadge(report.overallLevel)
                }

                Text(report.summary)
                    .font(.caption)
                    .lineLimit(3)

                ForEach(Array(report.factors.enumerated()), id: \.offset) { _, factor in
                    HStack {
                        Text(factor.name).font(.caption.bold())
                        Spacer()
                        scoreIndicator(score: factor.score, level: factor.level)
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
                Text("Portfolio Risk Assessment")
                    .font(.title2.bold())
                Text("Comprehensive risk analysis of your holdings")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Feature description
            Text("Go beyond simple returns and understand the hidden risks in your portfolio. This tool analyzes concentration, sector exposure, volatility, correlation, and diversification — scoring each factor and providing prioritized mitigation actions. Because this involves your most sensitive financial data, everything runs entirely on your device.")
                .font(.callout)
                .foregroundStyle(.secondary)

            // Adapter benefits
            VStack(alignment: .leading, spacing: 8) {
                Label("Why a Custom Adapter?", systemImage: "arrow.triangle.branch")
                    .font(.subheadline.bold())
                    .foregroundStyle(.purple)

                VStack(alignment: .leading, spacing: 6) {
                    riskBenefitRow(
                        icon: "exclamationmark.triangle",
                        text: "Risk assessment requires multi-factor reasoning — weighing beta, correlation, and concentration simultaneously. The base model tends to score everything as 'moderate'. A fine-tuned adapter produces calibrated scores with meaningful differentiation."
                    )
                    riskBenefitRow(
                        icon: "chart.pie",
                        text: "Sector analysis demands benchmark awareness. The adapter knows that ~28% tech is typical for the S&P 500, so it correctly flags a 40%+ tech concentration as elevated risk rather than normal."
                    )
                    riskBenefitRow(
                        icon: "shield.checkered",
                        text: "Mitigation recommendations improve from generic ('diversify more') to specific ('trim NVDA by 4% and redeploy to BND to reduce portfolio beta from 1.15 to 0.95'). The adapter grounds suggestions in actual position data."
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
                    riskHowItWorksStep(number: "1", title: "Fetch", description: "The model calls the fetchPortfolioRiskData tool to get holdings with beta, volatility, sector, and correlation metrics.")
                    riskHowItWorksStep(number: "2", title: "Assess", description: "Each risk dimension (concentration, sector, volatility, correlation, diversification) is analyzed independently with detailed reasoning.")
                    riskHowItWorksStep(number: "3", title: "Score", description: "Each factor receives a 1-10 score and level (low/moderate/high/critical). An overall risk score synthesizes all factors.")
                    riskHowItWorksStep(number: "4", title: "Mitigate", description: "Prioritized actions (immediate, short-term, long-term) with expected impact help you act on findings.")
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))

            // Key Terms
            VStack(alignment: .leading, spacing: 10) {
                Label("Understanding the Results", systemImage: "info.circle")
                    .font(.subheadline.bold())

                VStack(alignment: .leading, spacing: 8) {
                    riskGlossaryRow(
                        term: "Risk Score (1-10)",
                        explanation: "Each risk factor and the overall portfolio are scored on a 1-10 scale. 1-3 is low risk, 4-5 moderate, 6-7 high, and 8-10 critical. The overall score synthesizes all individual factors, weighted by severity."
                    )
                    riskGlossaryRow(
                        term: "Concentration Risk",
                        explanation: "The danger of having too much portfolio weight in a single stock or a small number of positions. If your top 3 holdings represent 35%+ of the portfolio, a downturn in any one could significantly impact returns."
                    )
                    riskGlossaryRow(
                        term: "Beta",
                        explanation: "A measure of how much a stock moves relative to the overall market. Beta of 1.0 means it moves with the market. Above 1.0 (e.g., NVDA at 1.78) means more volatile; below 1.0 (e.g., BND at 0.05) means more stable. Negative beta means it tends to move opposite the market."
                    )
                    riskGlossaryRow(
                        term: "Volatility",
                        explanation: "How much a stock's price fluctuates over time, expressed as an annualized percentage. Higher volatility means larger price swings — both up and down. A stock with 48% volatility can reasonably move ±48% in a year."
                    )
                    riskGlossaryRow(
                        term: "Correlation Risk",
                        explanation: "When multiple holdings move in the same direction at the same time, diversification breaks down. Highly correlated positions (e.g., multiple tech stocks) can amplify losses during sector-wide downturns."
                    )
                    riskGlossaryRow(
                        term: "Mitigation Priority",
                        explanation: "Recommended actions are ranked: immediate (act now to reduce acute risk), short-term (address within weeks), or long-term (strategic adjustments over months). Expected impact indicates how much each action would reduce overall risk."
                    )
                }
            }
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func riskGlossaryRow(term: String, explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(term)
                .font(.caption.bold())
            Text(explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func riskBenefitRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.purple)
                .frame(width: 16)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func riskHowItWorksStep(number: String, title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(number)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(.red, in: Circle())
                Text(title)
                    .font(.caption.bold())
            }
            Text(description)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: - Privacy Badge

    private var privacyBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(.green)
            Text("All analysis on-device")
                .font(.caption.bold())
                .foregroundStyle(.green)
            Text("— your financial data never leaves this device")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.green.opacity(0.08), in: Capsule())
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
            Text("Analyzing portfolio risk factors...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Streaming

    private func streamingSection(_ partial: RiskAssessmentReport.PartiallyGenerated) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ProgressView().controlSize(.small)
                Text("Assessing risk...").font(.caption).foregroundStyle(.secondary)
            }

            if let summary = partial.summary {
                Text(summary)
                    .font(.body)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
            }

            if let factors = partial.factors, !factors.isEmpty {
                Text("Risk Factors").font(.headline)
                ForEach(Array(factors.enumerated()), id: \.offset) { _, factor in
                    if let name = factor.name, let score = factor.score, let level = factor.level {
                        partialFactorRow(name: name, score: score, level: level, reasoning: factor.reasoning)
                    }
                }
            }

            if let score = partial.overallScore {
                overallScoreCard(score: score, level: partial.overallLevel ?? "moderate", reasoning: partial.overallReasoning)
            }
        }
        .animation(.default, value: partial.summary)
    }

    private func partialFactorRow(name: String, score: Int, level: String, reasoning: String?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.bold())
                if let reasoning {
                    Text(reasoning).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Spacer()
            scoreIndicator(score: score, level: level)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Complete Report

    private func reportSection(_ report: RiskAssessmentReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            overallScoreCard(score: report.overallScore, level: report.overallLevel, reasoning: report.overallReasoning)

            // Summary
            Text(report.summary)
                .font(.body)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

            // Risk Factors
            if !report.factors.isEmpty {
                Text("Risk Factors").font(.headline)
                ForEach(Array(report.factors.enumerated()), id: \.offset) { _, factor in
                    factorRow(factor)
                }
            }

            // Mitigations
            if !report.mitigations.isEmpty {
                mitigationsSection(report.mitigations)
            }
        }
    }

    private func overallScoreCard(score: Int, level: String, reasoning: String?) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("Overall Risk Score")
                    .font(.headline)
                Spacer()
                riskLevelBadge(level)
            }

            // Score gauge
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: Double(score) / 10.0)
                        .stroke(riskColor(level), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(score)")
                            .font(.title.bold().monospacedDigit())
                            .foregroundStyle(riskColor(level))
                        Text("/ 10")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 80, height: 80)

                if let reasoning {
                    Text(reasoning)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(riskColor(level).opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }

    private func factorRow(_ factor: RiskFactor) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(factor.name)
                    .font(.subheadline.bold())
                Spacer()
                scoreIndicator(score: factor.score, level: factor.level)
            }
            Text(factor.reasoning)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    private func mitigationsSection(_ mitigations: [RiskMitigation]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recommended Actions").font(.headline)

            ForEach(Array(mitigations.enumerated()), id: \.offset) { _, mitigation in
                mitigationRow(mitigation)
            }
        }
    }

    private func mitigationRow(_ mitigation: RiskMitigation) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: priorityIcon(mitigation.priority))
                .foregroundStyle(priorityColor(mitigation.priority))
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(mitigation.action)
                        .font(.subheadline.bold())
                    Spacer()
                    priorityBadge(mitigation.priority)
                }
                Text(mitigation.reasoning)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Text("Expected impact:")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(mitigation.expectedImpact.uppercased())
                        .font(.caption2.bold())
                        .foregroundStyle(impactColor(mitigation.expectedImpact))
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "shield.lefthalf.filled.badge.checkmark")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Tap Assess Risk to analyze your portfolio's risk profile")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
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

    private func scoreIndicator(score: Int, level: String) -> some View {
        HStack(spacing: 4) {
            Text("\(score)")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(riskColor(level))
            Text("/10")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(riskColor(level).opacity(0.12), in: Capsule())
    }

    private func riskLevelBadge(_ level: String) -> some View {
        Text(level.uppercased())
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(riskColor(level).opacity(0.15), in: Capsule())
            .foregroundStyle(riskColor(level))
    }

    private func priorityBadge(_ priority: String) -> some View {
        Text(priority.uppercased())
            .font(.caption2.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(priorityColor(priority).opacity(0.15), in: Capsule())
            .foregroundStyle(priorityColor(priority))
    }

    private func riskColor(_ level: String) -> Color {
        switch level {
        case "low": .green
        case "moderate": .yellow
        case "high": .orange
        case "critical": .red
        default: .secondary
        }
    }

    private func priorityIcon(_ priority: String) -> String {
        switch priority {
        case "immediate": "exclamationmark.circle.fill"
        case "short-term": "clock.fill"
        case "long-term": "calendar"
        default: "circle"
        }
    }

    private func priorityColor(_ priority: String) -> Color {
        switch priority {
        case "immediate": .red
        case "short-term": .orange
        case "long-term": .blue
        default: .secondary
        }
    }

    private func impactColor(_ impact: String) -> Color {
        switch impact {
        case "significant": .green
        case "moderate": .yellow
        case "minor": .secondary
        default: .secondary
        }
    }
}

// MARK: - Previews

#Preview("Empty State") {
    NavigationStack {
        RiskAssessmentView()
    }
}
