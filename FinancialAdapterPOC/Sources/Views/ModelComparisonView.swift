import SwiftUI
import FoundationModels

// MARK: - Three-Way Model Comparison View

public struct ModelComparisonView: View {
    @State private var adapterManager = AdapterManager()

    // Per-model session state
    @State private var baseSession = PortfolioDriftSession()
    @State private var mk1Session = PortfolioDriftSession()
    @State private var mk2Session = PortfolioDriftSession()
    @State private var mk3Session = PortfolioDriftSession()

    @State private var isRunning = false
    @State private var baseFinished = false
    @State private var mk1Finished = false
    @State private var mk2Finished = false
    @State private var mk3Finished = false

    // Which adapters are available on disk
    @State private var availableAdapters: [AdapterManager.AdapterVersion] = []

    // Expandable state for each panel
    @State private var baseAnalysesExpanded = false
    @State private var mk1AnalysesExpanded = false
    @State private var mk2AnalysesExpanded = false
    @State private var mk3AnalysesExpanded = false
    @State private var baseActionsExpanded = false
    @State private var mk1ActionsExpanded = false
    @State private var mk2ActionsExpanded = false
    @State private var mk3ActionsExpanded = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                adapterStatus
                testPromptCard
                runControls
                trainingMetrics
                modelPanels
                trainingJourney
                findingsAndRecommendations
                baseModelLimitations
                onDeviceCharacteristics
            }
            .padding()
        }
        .navigationTitle("Adapter Comparison")
        .task { availableAdapters = adapterManager.availableVersions() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.triangle.branch")
                    .font(.title2)
                    .foregroundStyle(.purple)
                Text("Adapter Training Iterations")
                    .font(.title2.bold())
            }
            Text("Compare the base on-device model against three adapter training iterations for portfolio drift detection. All models analyze the same 12-holding test prompt for a controlled comparison.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Adapter Status

    private var adapterStatus: some View {
        HStack(spacing: 12) {
            Label("Adapters on disk:", systemImage: "folder")
                .font(.caption.bold())

            ForEach(AdapterManager.AdapterVersion.allCases) { version in
                let isAvailable = availableAdapters.contains(version)
                HStack(spacing: 4) {
                    Image(systemName: isAvailable ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(isAvailable ? .green : .secondary)
                    Text(version.displayName)
                        .font(.caption)
                }
            }

            Spacer()

            if availableAdapters.count < 3 {
                Label("Deploy adapters to ~/Documents/Adapters/", systemImage: "info.circle")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Test Prompt Card

    private var testPromptCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "text.document.fill")
                    .foregroundStyle(.indigo)
                Text("Test Prompt (12 Holdings)")
                    .font(.headline)
                Spacer()
                Text("Same input for all models")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.secondary.opacity(0.12), in: Capsule())
            }

            // Holdings grid
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
                GridRow {
                    Text("Ticker").font(.caption2.bold()).foregroundStyle(.secondary)
                    Text("Current").font(.caption2.bold()).foregroundStyle(.secondary)
                    Text("Target").font(.caption2.bold()).foregroundStyle(.secondary)
                    Text("Drift").font(.caption2.bold()).foregroundStyle(.secondary)
                    Text("Expected").font(.caption2.bold()).foregroundStyle(.secondary)
                }

                Divider().gridCellColumns(5)

                ForEach(PortfolioDriftSession.comparisonExpected, id: \.ticker) { item in
                    GridRow {
                        Text(item.ticker).font(.caption.bold().monospaced())
                        Text(String(format: "%.1f%%", item.drift + targetFor(item.ticker)))
                            .font(.caption.monospacedDigit())
                        Text(String(format: "%.1f%%", targetFor(item.ticker)))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(String(format: "%+.1f%%", item.drift))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(item.drift > 1.0 ? .orange : item.drift < -1.0 ? .red : .green)
                        Text(statusLabel(item.status))
                            .font(.caption2.bold())
                            .foregroundStyle(statusColor(item.status))
                    }
                }
            }
            .padding(10)
            .background(.background, in: RoundedRectangle(cornerRadius: 8))

            HStack(spacing: 16) {
                legendItem(color: .orange, label: "Over-allocated (drift > +1%)")
                legendItem(color: .green, label: "On-target (within ±1%)")
                legendItem(color: .red, label: "Under-allocated (drift < -1%)")
            }
            .font(.caption2)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).foregroundStyle(.secondary)
        }
    }

    /// Look up the target allocation for a ticker from the expected data.
    private func targetFor(_ ticker: String) -> Double {
        let targets: [String: Double] = [
            "AAPL": 10.0, "NVDA": 8.0, "MSFT": 10.0, "GOOGL": 6.0,
            "BRK.B": 5.0, "UNH": 4.0, "SPY": 12.0, "QQQ": 4.0,
            "BND": 10.0, "GLD": 4.0, "XOM": 2.0, "PG": 2.5,
        ]
        return targets[ticker] ?? 0.0
    }

    // MARK: - Run Controls

    private var runControls: some View {
        HStack(spacing: 12) {
            Button {
                Task { await runAllModels() }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                    Text("Run All Models")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(isRunning || !baseSession.isModelAvailable)

            if isRunning {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(runningStatusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if baseFinished && mk1Finished && mk2Finished && mk3Finished {
                Label("All complete", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            }

            Spacer()

            if !baseSession.isModelAvailable {
                Label("Apple Intelligence required", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private var runningStatusText: String {
        if !baseFinished { return "Running base model..." }
        if !mk1Finished { return "Running Mk. 1 adapter..." }
        if !mk2Finished { return "Running Mk. 2 adapter..." }
        if !mk3Finished { return "Running Mk. 3 adapter..." }
        return "Finishing up..."
    }

    // MARK: - Training Metrics (Real Data)

    private var trainingMetrics: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill")
                    .foregroundStyle(.teal)
                Text("Training Metrics")
                    .font(.headline)
            }

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    Text("Metric").font(.caption.bold()).foregroundStyle(.secondary)
                    Text("Base Model").font(.caption.bold()).foregroundStyle(.blue)
                    Text("Mk. 1").font(.caption.bold()).foregroundStyle(.orange)
                    Text("Mk. 2").font(.caption.bold()).foregroundStyle(.purple)
                    Text("Mk. 3").font(.caption.bold()).foregroundStyle(.green)
                }

                Divider().gridCellColumns(5)

                metricsRow("Training Samples", base: "N/A", mk1: "200", mk2: "400", mk3: "400")
                metricsRow("Validation Samples", base: "N/A", mk1: "20", mk2: "50", mk3: "50")
                metricsRow("Test Samples", base: "N/A", mk1: "0", mk2: "50", mk3: "50")
                metricsRow("Unique Prompts", base: "N/A", mk1: "30", mk2: "144", mk3: "120")
                metricsRow("Epochs", base: "N/A", mk1: "3", mk2: "5 (best: epoch 4)", mk3: "3")
                metricsRow("Best Eval Loss", base: "N/A", mk1: "0.244", mk2: "0.221", mk3: "0.221")
                metricsRow("Training Time", base: "N/A", mk1: "~8 hours", mk2: "~35 hours", mk3: "~21 hours")

                Divider().gridCellColumns(5)

                metricsRow("JSON Validity", base: "Variable", mk1: "~80%", mk2: "100%", mk3: "100%", highlight: true)
                metricsRow("5-Holding Accuracy", base: "N/A", mk1: "60% (3/5)", mk2: "80% (4/5)", mk3: "60% (3/5)", highlight: true)
                metricsRow("12-Holding Live", base: "33%", mk1: "75% (9/12)", mk2: "33% (4/12)", mk3: "36% (4/11)", highlight: true)
                metricsRow("50-Sample Test Set", base: "N/A", mk1: "N/A", mk2: "37% (10/27)", mk3: "33% (10/30)", highlight: true)
                metricsRow("Boundary Cases (±1%)", base: "N/A", mk1: "Unknown", mk2: "42% (8/19)", mk3: "38% (3/8)")
            }
            .padding()
            .background(.background, in: RoundedRectangle(cornerRadius: 8))

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Key Insight").font(.caption.bold())
                    Text("Mk. 3 restored Mk. 1's natural drift distribution but didn't recover live accuracy (36% vs Mk. 1's 75%). The model consistently confuses over/under directionality — it detects drift magnitude but flips the sign. Data distribution alone isn't the fix; the ~3B model may need a fundamentally different approach to directional reasoning.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.yellow.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func metricsRow(_ label: String, base: String, mk1: String, mk2: String, mk3: String = "", highlight: Bool = false) -> some View {
        GridRow {
            Text(label).font(.caption).foregroundStyle(highlight ? .primary : .secondary)
            Text(base).font(.caption.monospacedDigit()).foregroundStyle(.blue)
            Text(mk1).font(.caption.monospacedDigit()).foregroundStyle(.orange)
            Text(mk2).font(.caption.monospacedDigit()).foregroundStyle(.purple)
            Text(mk3).font(.caption.monospacedDigit()).foregroundStyle(.green)
                .fontWeight(highlight ? .bold : .regular)
        }
    }

    // MARK: - Model Panels (3-way)

    private var modelPanels: some View {
        HStack(alignment: .top, spacing: 12) {
            modelPanel(
                title: "Base Model",
                subtitle: "~3B params, no fine-tuning",
                icon: "cpu",
                color: .blue,
                session: baseSession,
                finished: baseFinished,
                analysesExpanded: $baseAnalysesExpanded,
                actionsExpanded: $baseActionsExpanded
            )
            modelPanel(
                title: "Adapter Mk. 1",
                subtitle: "200 samples, 3 epochs",
                icon: "brain",
                color: .orange,
                session: mk1Session,
                finished: mk1Finished,
                analysesExpanded: $mk1AnalysesExpanded,
                actionsExpanded: $mk1ActionsExpanded
            )
            modelPanel(
                title: "Adapter Mk. 2",
                subtitle: "400 samples, 5 epochs",
                icon: "brain.head.profile",
                color: .purple,
                session: mk2Session,
                finished: mk2Finished,
                analysesExpanded: $mk2AnalysesExpanded,
                actionsExpanded: $mk2ActionsExpanded
            )
            modelPanel(
                title: "Adapter Mk. 3",
                subtitle: "400 samples, 3 epochs",
                icon: "brain.head.profile.fill",
                color: .green,
                session: mk3Session,
                finished: mk3Finished,
                analysesExpanded: $mk3AnalysesExpanded,
                actionsExpanded: $mk3ActionsExpanded
            )
        }
    }

    private func modelPanel(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        session: PortfolioDriftSession,
        finished: Bool,
        analysesExpanded: Binding<Bool>,
        actionsExpanded: Binding<Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.headline)
                Spacer()
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let error = session.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            } else if session.isAnalyzing {
                if let partial = session.partialReport {
                    partialView(partial)
                } else {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text("Generating...").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 20)
                }
            } else if let report = session.lastReport {
                reportView(
                    report,
                    badgeColor: color,
                    analysesExpanded: analysesExpanded,
                    actionsExpanded: actionsExpanded
                )
            } else {
                placeholder("Run all models to see output")
            }
        }
        .padding()
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.2), lineWidth: 1))
    }

    // MARK: - Training Journey

    private var trainingJourney: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.right.circle.fill")
                    .foregroundStyle(.green)
                Text("Training Journey")
                    .font(.headline)
            }

            VStack(spacing: 0) {
                journeyStep(
                    number: 1,
                    title: "Base Model (No Training)",
                    detail: "The generic ~3B on-device model. Produces natural language analysis but no structured JSON. Variable classification quality, no financial domain knowledge.",
                    status: "Baseline",
                    statusColor: .blue,
                    isLast: false
                )
                journeyStep(
                    number: 2,
                    title: "Mk. 1 — First Adapter (200 samples, 3 epochs)",
                    detail: "Learned JSON schema output but with ~80% validity. 60% classification accuracy on 5 holdings — got NVDA wrong (over -> under) and BND wrong (under -> on-target). Training took ~8 hours on M3 Pro.",
                    status: "60% accuracy",
                    statusColor: .orange,
                    isLast: false
                )
                journeyStep(
                    number: 3,
                    title: "Mk. 2 — Improved Data (400 samples, 5 epochs)",
                    detail: "100% JSON validity — format learning solved. 80% on same 5-holding prompt (fixed NVDA + BND, but MSFT now wrong). 50-sample test set: 37% accuracy. Boundary case accuracy: 42%.",
                    status: "80% / 37%",
                    statusColor: .purple,
                    isLast: false
                )
                journeyStep(
                    number: 4,
                    title: "Mk. 3 — Natural Distribution (400 samples, 3 epochs)",
                    detail: "Restored Mk. 1's natural drift distribution (30/30/25/15) and added 15% boundary cases. 100% JSON validity maintained. However, 12-holding live test: 36% (4/11) — directional confusion persists. The model detects drift magnitude but flips over/under labels.",
                    status: "36% live",
                    statusColor: .green,
                    isLast: false
                )
                journeyStep(
                    number: 5,
                    title: "Next: Mk. 4 Candidates",
                    detail: "Options: (a) Explicit sign encoding in training data (current > target = over), (b) Simplify to binary over/under classification, (c) Chain-of-thought with explicit subtraction step, (d) Pivot to Phase 2 — Earnings Signal Extraction.",
                    status: "Planned",
                    statusColor: .secondary,
                    isLast: true
                )
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func journeyStep(number: Int, title: String, detail: String, status: String, statusColor: Color, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 28, height: 28)
                    Text("\(number)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                if !isLast {
                    Rectangle()
                        .fill(statusColor.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title).font(.subheadline.bold())
                    Spacer()
                    Text(status)
                        .font(.caption2.bold())
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(statusColor.opacity(0.12), in: Capsule())
                }
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, isLast ? 0 : 16)
        }
    }

    // MARK: - Findings & Recommendations

    private var findingsAndRecommendations: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass")
                    .foregroundStyle(.indigo)
                Text("Findings & Next Steps")
                    .font(.headline)
            }

            // Key Findings
            VStack(alignment: .leading, spacing: 8) {
                Text("Key Findings").font(.subheadline.bold())

                findingRow(
                    icon: "checkmark.circle.fill",
                    color: .green,
                    title: "JSON format learning is solved",
                    detail: "Mk. 2 and Mk. 3 both achieve 100% valid JSON output. The adapter reliably learns structured output formatting."
                )
                findingRow(
                    icon: "exclamationmark.triangle.fill",
                    color: .orange,
                    title: "Directional confusion is the core blocker",
                    detail: "The model detects drift magnitude correctly but flips over-allocated/under-allocated labels. In Mk. 3's 12-holding test, SPY (-3.8% drift) was labeled \"over-allocated\" and BND (-2.9%) was labeled \"over-allocated\" — both should be under-allocated."
                )
                findingRow(
                    icon: "xmark.circle.fill",
                    color: .red,
                    title: "Data distribution alone doesn't fix accuracy",
                    detail: "Mk. 3 restored Mk. 1's natural distribution and added boundary cases, but live accuracy (36%) didn't improve over Mk. 2 (33%). The problem is representational, not distributional."
                )
                findingRow(
                    icon: "info.circle.fill",
                    color: .blue,
                    title: "Mk. 1's 75% may have been prompt-specific",
                    detail: "Mk. 1 scored 75% on the 12-holding test but was never evaluated on a held-out set. Later adapters with more data and better formatting score ~33% on diverse inputs, suggesting Mk. 1 may have overfit to the test prompt's specific patterns."
                )
            }
            .padding()
            .background(.background, in: RoundedRectangle(cornerRadius: 8))

            // Recommendations
            VStack(alignment: .leading, spacing: 8) {
                Text("Recommendations for Mk. 4").font(.subheadline.bold())

                recommendationRow(
                    priority: "High",
                    priorityColor: .red,
                    title: "Explicit sign encoding in training data",
                    detail: "Include \"current (14.2%) > target (10.0%) → over-allocated\" in the reasoning field so the model learns the directional rule explicitly rather than inferring it."
                )
                recommendationRow(
                    priority: "High",
                    priorityColor: .red,
                    title: "Pre-compute drift in the prompt",
                    detail: "Instead of asking the model to subtract (14.2% - 10.0% = +4.2%), provide the computed drift and only ask for classification. Offload math to Swift, let the adapter focus on labeling."
                )
                recommendationRow(
                    priority: "Medium",
                    priorityColor: .orange,
                    title: "Simplify to binary classification",
                    detail: "Remove on-target as a class. Pre-filter holdings within ±1% in Swift code, only send drifted holdings to the model for over/under classification."
                )
                recommendationRow(
                    priority: "Low",
                    priorityColor: .blue,
                    title: "Consider hybrid approach",
                    detail: "Use Swift logic for classification (simple arithmetic) and the adapter only for generating natural language reasoning and rebalancing recommendations."
                )
            }
            .padding()
            .background(.background, in: RoundedRectangle(cornerRadius: 8))
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func findingRow(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.caption.bold())
                Text(detail).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func recommendationRow(priority: String, priorityColor: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(priority)
                .font(.caption2.bold())
                .foregroundStyle(priorityColor)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(priorityColor.opacity(0.12), in: Capsule())
                .frame(width: 56)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.caption.bold())
                Text(detail).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Base Model Limitations

    private var baseModelLimitations: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("Foundation Model Limitations")
                    .font(.headline)
            }

            Text("Apple's on-device model (~3B parameters) is general-purpose. These constraints motivate adapter training.")
                .font(.callout)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                LimitationCard(
                    icon: "text.word.spacing",
                    title: "4,096 Token Context Window",
                    description: "Input + output share a 4K token budget. 18 holdings with instructions consume most of it.",
                    severity: .hard
                )
                LimitationCard(
                    icon: "number",
                    title: "Weak Numerical Reasoning",
                    description: "Struggles with ±1% boundary decisions — the core challenge both adapters face. Mk. 2 test set: 42% boundary accuracy.",
                    severity: .hard
                )
                LimitationCard(
                    icon: "brain",
                    title: "~3B Parameters",
                    description: "Excels at classification and extraction but struggles with multi-step financial reasoning.",
                    severity: .hard
                )
                LimitationCard(
                    icon: "shield.trianglebadge.exclamationmark",
                    title: "Guardrail False Positives",
                    description: "Terms like \"loss\", \"risk exposure\", \"liquidation\" may trigger content restrictions.",
                    severity: .moderate
                )
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - On-Device Characteristics

    private var onDeviceCharacteristics: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "gauge.with.dots.needle.33percent")
                    .foregroundStyle(.teal)
                Text("On-Device Performance")
                    .font(.headline)
            }

            VStack(spacing: 12) {
                CharacteristicRow(
                    icon: "lock.shield.fill",
                    title: "Privacy & Data Residency",
                    status: .strength,
                    detail: "All inference on Apple Neural Engine — portfolio data never leaves the device. No API keys, no cloud calls.",
                    metrics: [("Data transmitted", "0 bytes"), ("Third-party access", "None")]
                )
                CharacteristicRow(
                    icon: "bolt.fill",
                    title: "Inference Speed",
                    status: .good,
                    detail: "~30-50 tokens/sec on Apple Silicon. Full portfolio report in 3-8 seconds with streaming.",
                    metrics: [("Token speed", "~30-50 tok/s"), ("Full report", "~3-8 seconds")]
                )
                CharacteristicRow(
                    icon: "person.fill.badge.plus",
                    title: "Adapter Swapping",
                    status: .good,
                    detail: "LoRA adapters (~160MB each) load in <1 second. Multiple versions can coexist for A/B comparison — exactly what this view demonstrates.",
                    metrics: [("Adapter size", "~128-159 MB"), ("Load time", "<1 second"), ("Versions", "Swap at runtime")]
                )
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Run Logic

    private func runAllModels() async {
        isRunning = true
        baseFinished = false
        mk1Finished = false
        mk2Finished = false
        mk3Finished = false

        // Reset expand state
        baseAnalysesExpanded = false
        mk1AnalysesExpanded = false
        mk2AnalysesExpanded = false
        mk3AnalysesExpanded = false
        baseActionsExpanded = false
        mk1ActionsExpanded = false
        mk2ActionsExpanded = false
        mk3ActionsExpanded = false

        // 1. Run base model with fixed prompt
        await baseSession.analyzeWithFixedPrompt()
        baseFinished = true

        // 2. Run Mk. 1 adapter (if available)
        if availableAdapters.contains(.v1) {
            do {
                let model = try adapterManager.loadAdapter(version: .v1)
                await mk1Session.analyzeWithFixedPrompt(model: model)
            } catch {
                mk1Session.errorMessage = "Failed to load Mk. 1: \(error.localizedDescription)"
            }
        } else {
            mk1Session.errorMessage = "Mk. 1 adapter not deployed. Place portfolio_drift_v1.fmadapter in ~/Documents/Adapters/"
        }
        mk1Finished = true

        // 3. Run Mk. 2 adapter (if available)
        if availableAdapters.contains(.v2) {
            do {
                let model = try adapterManager.loadAdapter(version: .v2)
                await mk2Session.analyzeWithFixedPrompt(model: model)
            } catch {
                mk2Session.errorMessage = "Failed to load Mk. 2: \(error.localizedDescription)"
            }
        } else {
            mk2Session.errorMessage = "Mk. 2 adapter not deployed. Place portfolio_drift_v2.fmadapter in ~/Documents/Adapters/"
        }
        mk2Finished = true

        // 4. Run Mk. 3 adapter (if available)
        if availableAdapters.contains(.v3) {
            do {
                let model = try adapterManager.loadAdapter(version: .v3)
                await mk3Session.analyzeWithFixedPrompt(model: model)
            } catch {
                mk3Session.errorMessage = "Failed to load Mk. 3: \(error.localizedDescription)"
            }
        } else {
            mk3Session.errorMessage = "Mk. 3 adapter not deployed. Place portfolio_drift_v3.fmadapter in ~/Documents/Adapters/"
        }
        mk3Finished = true

        isRunning = false
    }

    // MARK: - Shared Components

    private func partialView(_ partial: PortfolioDriftReport.PartiallyGenerated) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ProgressView().controlSize(.small)
                Text("Streaming...").font(.caption).foregroundStyle(.secondary)
            }
            if let summary = partial.summary {
                Text(summary).font(.caption).padding(6)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6))
            }
            if let analyses = partial.analyses {
                ForEach(Array(analyses.prefix(5).enumerated()), id: \.offset) { _, a in
                    HStack {
                        Text(a.ticker ?? "...").font(.caption.bold())
                        Spacer()
                        if let s = a.status {
                            Text(s).font(.caption2).foregroundStyle(statusColor(s))
                        }
                    }
                }
            }
        }
    }

    private func reportView(
        _ report: PortfolioDriftReport,
        badgeColor: Color,
        analysesExpanded: Binding<Bool>,
        actionsExpanded: Binding<Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Summary
            Text(report.summary)
                .font(.caption)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(badgeColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

            // Accuracy score
            let accuracy = classificationAccuracy(report)
            HStack(spacing: 6) {
                Image(systemName: accuracy.fraction == "—" ? "questionmark.circle" : "target")
                    .foregroundStyle(accuracyColor(accuracy.percentage))
                Text("Accuracy: \(accuracy.fraction)")
                    .font(.caption.bold())
                if accuracy.percentage >= 0 {
                    Text("(\(Int(accuracy.percentage))%)")
                        .font(.caption.bold())
                        .foregroundStyle(accuracyColor(accuracy.percentage))
                }
            }
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(accuracyColor(accuracy.percentage).opacity(0.08), in: RoundedRectangle(cornerRadius: 6))

            // Expandable Analyses
            DisclosureGroup(isExpanded: analysesExpanded) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(report.analyses, id: \.ticker) { analysis in
                        analysisRow(analysis)
                    }
                }
            } label: {
                Text("Analyses (\(report.analyses.count))")
                    .font(.caption.bold())
            }

            // Expandable Actions
            if !report.actions.isEmpty {
                DisclosureGroup(isExpanded: actionsExpanded) {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(report.actions, id: \.ticker) { action in
                            actionRow(action)
                        }
                    }
                } label: {
                    Text("Actions (\(report.actions.count))")
                        .font(.caption.bold())
                }
            }
        }
    }

    private func analysisRow(_ analysis: DriftAnalysis) -> some View {
        let expected = PortfolioDriftSession.comparisonExpected.first { $0.ticker == analysis.ticker }
        let isCorrect = expected.map { $0.status == analysis.status }

        return HStack(spacing: 6) {
            // Correctness indicator
            if let correct = isCorrect {
                Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.caption2)
                    .foregroundStyle(correct ? .green : .red)
            }

            Text(analysis.ticker)
                .font(.caption.bold().monospaced())
                .frame(width: 46, alignment: .leading)
            Text(analysis.reasoning)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(statusLabel(analysis.status))
                    .font(.caption2.bold())
                    .foregroundStyle(statusColor(analysis.status))
                Text(String(format: "%+.1f%%", analysis.driftPercentage))
                    .font(.caption2.monospacedDigit())
            }
        }
        .padding(6)
        .background(
            isCorrect == false ? Color.red.opacity(0.06) : Color.clear,
            in: RoundedRectangle(cornerRadius: 6)
        )
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
    }

    private func actionRow(_ action: RebalanceAction) -> some View {
        HStack(spacing: 6) {
            Image(systemName: action.action == "buy" ? "arrow.up.circle.fill" : action.action == "sell" ? "arrow.down.circle.fill" : "pause.circle.fill")
                .font(.caption)
                .foregroundStyle(action.action == "buy" ? .green : action.action == "sell" ? .red : .secondary)
            Text("\(action.action.uppercased()) \(action.ticker)")
                .font(.caption.bold())
            Text(action.reasoning)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Text(String(format: "%.1f%%", action.adjustmentPercentage))
                .font(.caption2.monospacedDigit())
        }
        .padding(6)
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
    }

    private func placeholder(_ text: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(.quaternary)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }

    // MARK: - Accuracy Helpers

    private struct AccuracyResult {
        let correct: Int
        let total: Int
        let fraction: String
        let percentage: Double
    }

    private func classificationAccuracy(_ report: PortfolioDriftReport) -> AccuracyResult {
        let expected = PortfolioDriftSession.comparisonExpected
        var correct = 0
        var matched = 0

        for analysis in report.analyses {
            if let exp = expected.first(where: { $0.ticker == analysis.ticker }) {
                matched += 1
                if exp.status == analysis.status {
                    correct += 1
                }
            }
        }

        guard matched > 0 else {
            return AccuracyResult(correct: 0, total: 0, fraction: "—", percentage: -1)
        }

        return AccuracyResult(
            correct: correct,
            total: matched,
            fraction: "\(correct)/\(matched)",
            percentage: Double(correct) / Double(matched) * 100
        )
    }

    private func accuracyColor(_ percentage: Double) -> Color {
        if percentage < 0 { return .secondary }
        if percentage >= 80 { return .green }
        if percentage >= 50 { return .orange }
        return .red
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
}

// MARK: - Supporting Views

struct LimitationCard: View {
    let icon: String
    let title: String
    let description: String
    let severity: Severity

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.callout)
                    .foregroundStyle(severity.color)
                Text(title)
                    .font(.caption.bold())
                Spacer()
                Text(severity.label)
                    .font(.caption2.bold())
                    .foregroundStyle(severity.color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(severity.color.opacity(0.15), in: Capsule())
            }
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
    }
}

enum Severity {
    case hard, moderate, low

    var color: Color {
        switch self {
        case .hard: .red
        case .moderate: .orange
        case .low: .yellow
        }
    }

    var label: String {
        switch self {
        case .hard: "Hard Limit"
        case .moderate: "Moderate"
        case .low: "Minor"
        }
    }
}

enum CharacteristicStatus {
    case strength, good, constraint

    var color: Color {
        switch self {
        case .strength: .green
        case .good: .blue
        case .constraint: .orange
        }
    }

    var icon: String {
        switch self {
        case .strength: "checkmark.seal.fill"
        case .good: "checkmark.circle.fill"
        case .constraint: "exclamationmark.triangle.fill"
        }
    }

    var label: String {
        switch self {
        case .strength: "Strength"
        case .good: "Good"
        case .constraint: "Constraint"
        }
    }
}

struct CharacteristicRow: View {
    let icon: String
    let title: String
    let status: CharacteristicStatus
    let detail: String
    let metrics: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(status.color)
                    .frame(width: 28)
                Text(title)
                    .font(.subheadline.bold())
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: status.icon)
                        .font(.caption2)
                    Text(status.label)
                        .font(.caption2.bold())
                }
                .foregroundStyle(status.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(status.color.opacity(0.12), in: Capsule())
            }

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 16) {
                ForEach(metrics, id: \.0) { label, value in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(label)
                            .font(.caption2)
                            .foregroundStyle(.quaternary)
                        Text(value)
                            .font(.caption.bold().monospacedDigit())
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Previews

#Preview("Adapter Comparison") {
    NavigationStack {
        ModelComparisonView()
    }
    .frame(width: 1200, height: 1000)
}
