# On-Device Investment Intelligence — Code Walkthrough

*2026-03-04T18:38:14Z by Showboat 0.6.1*
<!-- showboat-id: efad66d5-c364-44d7-924e-cbe80d144c81 -->

## Why This Exists

Financial institutions face a hard constraint: portfolio data, risk assessments, and earnings analysis must never leave client devices. Traditional cloud AI requires sending sensitive data to external servers. This project demonstrates a different approach — running investment intelligence **entirely on-device** using Apple's Foundation Models framework withhttps://github.com/simonw/showboat a custom LoRA adapter.

The key insight: Apple's ~3B parameter on-device model is excellent at classification, extraction, and structured output — exactly what portfolio drift detection needs. Combined with `@Generable` guided generation that guarantees type-safe Swift output, we get zero-cloud-dependency financial AI.

This walkthrough reads through every source file in the order data flows: from the Swift package manifest, through the data models and tools, into the session orchestration layer, and up to the SwiftUI view.

## 1. Package Structure — Package.swift

The project is a Swift Package Manager package targeting macOS 26 and iOS 26 (the first OS versions with Foundation Models). Let's look at the manifest:

```bash
cat FinancialAdapterPOC/Package.swift
```

```output
// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "FinancialAdapterPOC",
    platforms: [
        .macOS(.v26),
        .iOS(.v26),
    ],
    products: [
        .library(
            name: "FinancialAdapterLib",
            targets: ["FinancialAdapterLib"]
        ),
    ],
    targets: [
        // Library target — all models, tools, sessions, views (testable)
        .target(
            name: "FinancialAdapterLib",
            path: "Sources",
            exclude: ["App"],
            linkerSettings: [
                .linkedFramework("FoundationModels"),
            ]
        ),
        // Executable target — SwiftUI app entry point
        .executableTarget(
            name: "FinancialAdapterApp",
            dependencies: ["FinancialAdapterLib"],
            path: "Sources/App",
            linkerSettings: [
                .linkedFramework("FoundationModels"),
            ]
        ),
        // Test target
        .testTarget(
            name: "FinancialAdapterPOCTests",
            dependencies: ["FinancialAdapterLib"],
            path: "Tests"
        ),
    ]
)
```

Three things to notice:

1. **`swift-tools-version: 6.2`** is required — earlier versions don't support `.macOS(.v26)` platform targets. This was a discovery during development; 6.1 silently rejects the platform enum value.

2. **`linkedFramework("FoundationModels")`** — Foundation Models is a system framework that ships with the OS, not an SPM dependency. We just need to tell the linker about it.

3. **Two-target split** — `FinancialAdapterLib` (library) holds all the business logic and is testable. `FinancialAdapterApp` (executable) is just the SwiftUI entry point that imports the library. This separation lets us run `swift test` against models, tools, and sessions without needing to launch the full app.

## 2. Data Models — The `@Generable` Types

This is where Foundation Models gets interesting. The `@Generable` macro tells the compiler to synthesize a JSON schema from a Swift struct. At runtime, the on-device model uses constrained decoding to **guarantee** its output matches this schema. No JSON parsing, no runtime validation — the output is structurally valid by construction.

`@Guide` adds constraints: description hints for the model, value ranges, enum restrictions, and array count limits. The model's token sampling is literally constrained to only produce valid values.

**Critical design pattern**: Properties are generated in declaration order. We put `reasoning` before `status` so the model writes its explanation *before* making a classification — this improves accuracy because the model has its own reasoning as context when it generates the score.

```bash
cat FinancialAdapterPOC/Sources/Models/PortfolioModels.swift
```

```output
import FoundationModels

// MARK: - Portfolio Drift Detection Models (Phase 1)

/// A single holding in the user's portfolio.
@Generable
public struct PortfolioHolding {
    @Guide(description: "Stock ticker symbol (e.g., AAPL, MSFT)")
    public let ticker: String

    @Guide(description: "Full company name")
    public let companyName: String

    @Guide(description: "Current allocation percentage in the portfolio")
    @Guide(.range(0.0...100.0))
    public let currentAllocation: Double

    @Guide(description: "Target allocation percentage")
    @Guide(.range(0.0...100.0))
    public let targetAllocation: Double
}

/// The model's analysis of drift for a single holding.
@Generable
public struct DriftAnalysis {
    @Guide(description: "Stock ticker this analysis applies to")
    public let ticker: String

    @Guide(description: "Brief explanation of the drift status and reasoning")
    public let reasoning: String

    @Guide(description: "Drift classification")
    @Guide(.anyOf(["over-allocated", "under-allocated", "on-target"]))
    public let status: String

    @Guide(description: "How far the holding has drifted from target, as a percentage")
    @Guide(.range(-100.0...100.0))
    public let driftPercentage: Double
}

/// A suggested rebalancing action.
@Generable
public struct RebalanceAction {
    @Guide(description: "Stock ticker to act on")
    public let ticker: String

    @Guide(description: "Reasoning for this recommendation")
    public let reasoning: String

    @Guide(description: "Recommended action")
    @Guide(.anyOf(["buy", "sell", "hold"]))
    public let action: String

    @Guide(description: "Suggested percentage adjustment")
    @Guide(.range(0.0...100.0))
    public let adjustmentPercentage: Double
}

/// Complete portfolio drift report returned by the model.
@Generable
public struct PortfolioDriftReport {
    @Guide(description: "Overall assessment of portfolio health")
    public let summary: String

    @Guide(description: "Drift analysis for each holding")
    @Guide(.maximumCount(20))
    public let analyses: [DriftAnalysis]

    @Guide(description: "Recommended rebalancing actions")
    @Guide(.maximumCount(20))
    public let actions: [RebalanceAction]
}
```

Let's zoom in on the key constraint patterns:

- **`@Guide(.anyOf([...]))`** on `DriftAnalysis.status` — the model can *only* output one of `"over-allocated"`, `"under-allocated"`, or `"on-target"`. This is enforced at the token-sampling level, not post-hoc validation.
- **`@Guide(.range(-100.0...100.0))`** on `driftPercentage` — the model cannot produce a number outside this range.
- **`@Guide(.maximumCount(20))`** on the arrays — prevents runaway generation within the 4,096 token context window.
- **Property ordering in `DriftAnalysis`**: `reasoning` comes before `status` and `driftPercentage`. This means the model writes its reasoning first, then classifies — a form of chain-of-thought baked into the type definition.

The `@Generable` macro also auto-synthesizes a `PartiallyGenerated` nested type where all properties are optional. This powers the streaming UI — the view can render whatever fields have been generated so far.

## 3. Tool Protocol — Giving the Model Access to Data

The Foundation Models framework supports tool calling: the model can request data from your app mid-generation. The `Tool` protocol requires a name, description, a `@Generable` arguments type, and a `call()` method that returns any `PromptRepresentable` type (including plain `String`).

When the model needs portfolio data, it calls our `FetchPortfolioTool`. The framework handles the call graph automatically — the model's generation pauses, the tool runs, the result is fed back, and generation continues.

**API note**: In Xcode 26.1 (Beta 4+), `ToolOutput` was removed. Tools now return `String` directly — it conforms to `PromptRepresentable`.

```bash
cat FinancialAdapterPOC/Sources/Tools/PortfolioTools.swift
```

```output
import FoundationModels

// MARK: - Portfolio Data Tools (Phase 1)

/// Tool that provides the model with current portfolio holdings and target allocations.
public struct FetchPortfolioTool: Tool {
    public let name = "fetchPortfolio"
    public let description = "Returns the user's current portfolio holdings with ticker, company name, current allocation percentage, and target allocation percentage."

    @Generable
    public struct Arguments {
        @Guide(description: "Optional filter by account type: 'all', 'retirement', 'taxable'")
        @Guide(.anyOf(["all", "retirement", "taxable"]))
        public let accountType: String
    }

    public init() {}

    public func call(arguments: Arguments) async throws -> String {
        // Mock portfolio data — replace with real data source in production
        let portfolio = """
        Portfolio Holdings (\(arguments.accountType) accounts):

        | Ticker | Company              | Current % | Target % |
        |--------|----------------------|-----------|----------|
        | AAPL   | Apple Inc.           | 25.0      | 20.0     |
        | MSFT   | Microsoft Corp.      | 18.0      | 20.0     |
        | GOOGL  | Alphabet Inc.        | 15.0      | 15.0     |
        | AMZN   | Amazon.com Inc.      | 12.0      | 10.0     |
        | NVDA   | NVIDIA Corp.         | 20.0      | 15.0     |
        | BND    | Vanguard Bond ETF    | 5.0       | 10.0     |
        | VWO    | Vanguard EM ETF      | 5.0       | 10.0     |

        Total portfolio value: $487,250
        Last rebalanced: 2025-09-15
        """
        return portfolio
    }
}

// MARK: - Mock Portfolio Data

/// Static mock data for testing without the on-device model.
public enum MockPortfolioData {
    public static let holdings: [(ticker: String, company: String, current: Double, target: Double)] = [
        ("AAPL", "Apple Inc.", 25.0, 20.0),
        ("MSFT", "Microsoft Corp.", 18.0, 20.0),
        ("GOOGL", "Alphabet Inc.", 15.0, 15.0),
        ("AMZN", "Amazon.com Inc.", 12.0, 10.0),
        ("NVDA", "NVIDIA Corp.", 20.0, 15.0),
        ("BND", "Vanguard Bond ETF", 5.0, 10.0),
        ("VWO", "Vanguard EM ETF", 5.0, 10.0),
    ]
}
```

The tool arguments are themselves `@Generable` — the model uses guided generation to produce valid arguments before calling the tool. The `.anyOf` constraint on `accountType` means the model can only request `"all"`, `"retirement"`, or `"taxable"`.

In this POC, the tool returns hardcoded mock data. In production, this would query a local database, Core Data store, or on-device cache. The key point: the data never leaves the device. The model reads it, reasons over it, and produces structured output — all on the Neural Engine.

The `MockPortfolioData` enum provides the same data as typed tuples for unit testing without needing the model.

## 4. Session Layer — Orchestrating the Model

`PortfolioDriftSession` is the bridge between the UI and the model. It creates a `LanguageModelSession` with domain-specific instructions and tools, sends a prompt, and streams back structured results.

This is where several Swift 6 concurrency patterns come into play:

```bash
cat FinancialAdapterPOC/Sources/Sessions/PortfolioDriftSession.swift
```

```output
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
    public private(set) var errorMessage: String?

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

    public init() {}

    /// Check if the on-device model is available.
    public var isModelAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Run portfolio drift analysis with streaming updates.
    /// The view can observe `partialReport` for progressive UI updates.
    public func analyzeDrift(accountType: String = "all") async {
        guard isModelAvailable else {
            errorMessage = "Apple Intelligence is not available on this device."
            return
        }

        isAnalyzing = true
        errorMessage = nil
        partialReport = nil

        do {
            let session = LanguageModelSession(
                tools: [FetchPortfolioTool()],
                instructions: Self.instructions
            )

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
}
```

Let's unpack the important patterns:

**`@MainActor @Observable`** — The class is isolated to the main actor so SwiftUI can safely observe its properties. We tried `Sendable` first, but `@Observable` generates mutable backing storage (`@ObservationIgnored private var _isAnalyzing`) that conflicts with `Sendable`'s immutability requirement. `@MainActor` is the correct pattern for observable view models in Swift 6.

**`nonisolated public static let instructions`** — The `nonisolated` keyword is necessary because the class is `@MainActor`-isolated, which means all members inherit that isolation by default. Without `nonisolated`, tests running on a non-main-actor context can't access this constant. Since it's a `let` constant, it's safe to read from anywhere.

**Streaming flow** — The key sequence is:
1. Create a `LanguageModelSession` with tools and instructions
2. Call `session.streamResponse(to:generating:)` which returns an `AsyncSequence`
3. Each yielded value is a `PortfolioDriftReport.PartiallyGenerated` — the auto-synthesized type where all properties are optional
4. The view observes `partialReport` and renders whatever fields have appeared so far
5. After the stream completes, we extract a complete `PortfolioDriftReport` from the final partial using `compactMap` to unwrap optionals

**Availability guard** — `SystemLanguageModel.default.isAvailable` checks whether Apple Intelligence is enabled and the model is downloaded. If not, we set an error message rather than crashing.

## 5. Adapter Management — Custom LoRA Weights

The base Foundation Models model is general-purpose. For financial domain tasks, we can load a custom LoRA adapter (~160MB) that was trained on financial conversations. The `AdapterManager` handles discovery and loading:

```bash
cat FinancialAdapterPOC/Sources/Adapters/AdapterManager.swift
```

```output
import Foundation
import FoundationModels

// MARK: - Adapter Loading Utilities

/// Manages loading and caching of custom LoRA adapters for the financial domain.
@Observable
public final class AdapterManager {
    public private(set) var loadedAdapterName: String?
    public private(set) var errorMessage: String?

    public init() {}

    /// Attempts to load a named adapter from the app's documents directory.
    /// Adapters are `.foundationModelAdapter` bundles exported from Apple's training toolkit.
    public func loadAdapter(named name: String) throws -> SystemLanguageModel? {
        // In production, adapters are distributed via Background Assets
        // and stored in the app's documents directory.
        // For the POC, we check if an adapter bundle exists at the expected path.
        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            errorMessage = "Could not access documents directory"
            return nil
        }

        let adapterURL = documentsURL
            .appendingPathComponent("Adapters")
            .appendingPathComponent(name)
            .appendingPathExtension("foundationModelAdapter")

        guard FileManager.default.fileExists(atPath: adapterURL.path) else {
            // No adapter available — fall back to base model
            errorMessage = "Adapter '\(name)' not found. Using base model."
            return nil
        }

        let adapter = try SystemLanguageModel.Adapter(fileURL: adapterURL)
        loadedAdapterName = name
        return SystemLanguageModel(adapter: adapter)
    }

    /// Returns the base system model (no adapter).
    public var baseModel: SystemLanguageModel {
        .default
    }
}
```

The adapter workflow is: train with Apple's Python toolkit → export a `.foundationModelAdapter` bundle → distribute via Background Assets (not bundled in the app binary to avoid App Store size issues) → load at runtime with `SystemLanguageModel(adapter:)`.

In the POC, we gracefully fall back to the base model if no adapter is found. This is important because adapters are trained and deployed separately from the app — the app should always work, just better with an adapter.

## 6. SwiftUI View — Reactive Streaming UI

The view is the most complex file because it handles four states: empty, loading (waiting for tool call), streaming (partial results arriving), and complete. Let's look at how it's structured.

The view owns a `PortfolioDriftSession` via `@State`. Because the session is `@Observable`, SwiftUI automatically re-renders when any published property changes — including the `partialReport` that updates on every stream chunk.

```bash
sed -n '1,41p' FinancialAdapterPOC/Sources/Views/PortfolioDriftView.swift
```

```output
import SwiftUI
import FoundationModels

// MARK: - Portfolio Drift Detection View (Phase 1)

public struct PortfolioDriftView: View {
    @State private var session = PortfolioDriftSession()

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
```

The body's conditional logic maps directly to the session state machine:

    isAnalyzing=false, lastReport=nil     → emptyState ("Tap Analyze")
    isAnalyzing=true,  partialReport=nil  → analysisProgress (spinner, "Fetching...")
    isAnalyzing=true,  partialReport≠nil  → streamingSection (partial results)
    isAnalyzing=false, lastReport≠nil     → reportSection (complete results)
    errorMessage≠nil                      → errorBanner (always shown if present)

The Analyze button fires `Task { await session.analyzeDrift() }` and disables itself while analysis is running or if the model isn't available.

Now let's look at the streaming section — where partial results render as they arrive:

```bash
sed -n '77,162p' FinancialAdapterPOC/Sources/Views/PortfolioDriftView.swift
```

```output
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
```

The streaming section works with `PartiallyGenerated` types — auto-synthesized by `@Generable` — where every property is optional. As the model generates tokens:

1. First `partial.summary` appears → the summary card renders
2. Then `partial.analyses` starts populating → holding rows appear one by one
3. Finally `partial.actions` fills in → rebalancing recommendations show up

Each partial row uses `if let` guards to only render fields that exist yet. For instance, `partialDriftRow` shows `"..."` for the ticker until the model has generated it, and only shows the status badge once both `status` and `driftPercentage` are available.

The `.contentTransition(.opacity)` on the summary and `.animation(.default)` provide smooth transitions as content appears.

## 7. App Entry Point — Tying It Together

The app entry point is minimal — it imports the library and provides navigation to each feature:

```bash
cat FinancialAdapterPOC/Sources/App/FinancialAdapterApp.swift
```

```output
import SwiftUI
import FinancialAdapterLib

@main
struct FinancialAdapterApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Portfolio Drift Detection") {
                    PortfolioDriftView()
                }
                NavigationLink("Earnings Signal Extraction") {
                    Text("Coming in Phase 2")
                }
                NavigationLink("Risk Assessment") {
                    Text("Coming in Phase 3")
                }
            }
            .navigationTitle("Investment Intelligence")
        }
        .frame(minWidth: 600, minHeight: 400)
    }
}
```

The `@main` attribute marks this as the executable entry point. It lives in a separate `executableTarget` from the library so the library remains testable without requiring an app launch. Each navigation link loads a feature view — only Portfolio Drift is implemented so far; Phases 2 and 3 are placeholders.

## 8. Tests — Proving It Works

The test suite uses Swift Testing (`import Testing`) with 21 tests across 5 suites. Let's build and run them:

```bash
cd FinancialAdapterPOC && swift test 2>&1 | grep -c "passed"
```

```output
28
```

```bash
cd FinancialAdapterPOC && swift test 2>&1 | grep "Test run with" | sed 's/after .*/after N seconds./'
```

```output
􁁛  Test run with 21 tests in 5 suites passed after N seconds.
```

All 21 tests pass across 5 suites. Let's look at a representative test to see the patterns:

```bash
sed -n '8,26p' FinancialAdapterPOC/Tests/PortfolioDriftSessionTests.swift
```

```output
    @Test("Session initializes with clean state")
    @MainActor
    func initialState() {
        let session = PortfolioDriftSession()
        #expect(session.isAnalyzing == false)
        #expect(session.lastReport == nil)
        #expect(session.partialReport == nil)
        #expect(session.errorMessage == nil)
    }

    @Test("Instructions are non-empty and contain key terms")
    func instructionsAreWellFormed() {
        let instructions = PortfolioDriftSession.instructions
        #expect(!instructions.isEmpty)
        #expect(instructions.contains("fetchPortfolio"))
        #expect(instructions.contains("over-allocated"))
        #expect(instructions.contains("under-allocated"))
        #expect(instructions.contains("on-target"))
        #expect(instructions.contains("drift"))
```

Notice the `@MainActor` annotation on `initialState()` — required because `PortfolioDriftSession` is `@MainActor`-isolated, so creating an instance needs main actor context. The instructions test doesn't need `@MainActor` because `instructions` is `nonisolated`.

The tests validate the contract between layers:
- **Model tests** — `@Generable` types can be constructed with valid values
- **Tool tests** — tool name/description are non-empty, mock data sums to 100%
- **Session tests** — clean initialization, instructions contain expected domain terms, error on unavailable model
- **View tests** — status/action enums are valid, drift signs match status semantics

## 9. Training Data Pipeline

The adapter training pipeline generates JSONL data for fine-tuning Apple's on-device model. Each sample is a conversation with system instructions, a user prompt, and the expected structured JSON response matching our `@Generable` schema.

```bash
wc -l adapter-training/data/portfolio-drift/train.jsonl adapter-training/data/portfolio-drift/eval.jsonl
```

```output
     200 adapter-training/data/portfolio-drift/train.jsonl
      20 adapter-training/data/portfolio-drift/eval.jsonl
     220 total
```

```bash
head -1 adapter-training/data/portfolio-drift/train.jsonl | python3 -m json.tool
```

```output
{
    "messages": [
        {
            "role": "system",
            "content": "You are an on-device investment portfolio analyzer. Analyze portfolio holdings for drift from target allocations. Classify each holding as over-allocated, under-allocated, or on-target (within \u00b11% of target). Calculate drift percentages and recommend rebalancing actions. Consider tax implications for sells. Be concise but thorough."
        },
        {
            "role": "user",
            "content": "Give me a drift analysis for my taxable portfolio."
        },
        {
            "role": "assistant",
            "content": "{\"summary\": \"Portfolio is mostly aligned with targets. Minor drift detected in 2 holdings. 2 of 4 holdings are on-target.\", \"analyses\": [{\"ticker\": \"AAPL\", \"reasoning\": \"Within acceptable range at 11.5% vs 11.3% target\", \"status\": \"on-target\", \"driftPercentage\": 0.2}, {\"ticker\": \"BND\", \"reasoning\": \"Within acceptable range at 29.1% vs 28.5% target\", \"status\": \"on-target\", \"driftPercentage\": 0.6}, {\"ticker\": \"JPM\", \"reasoning\": \"Moderately below target at 24.5% vs 26.5% target\", \"status\": \"under-allocated\", \"driftPercentage\": -2.0}, {\"ticker\": \"BRK.B\", \"reasoning\": \"Moderately above target at 34.9% vs 33.7% target\", \"status\": \"over-allocated\", \"driftPercentage\": 1.2}], \"actions\": [{\"ticker\": \"JPM\", \"reasoning\": \"Add to position during next rebalancing cycle\", \"action\": \"buy\", \"adjustmentPercentage\": 2.0}, {\"ticker\": \"BRK.B\", \"reasoning\": \"Consider selling to bring allocation back to target. Check for tax-loss harvesting opportunities\", \"action\": \"sell\", \"adjustmentPercentage\": 1.2}]}"
        }
    ]
}
```

Each sample follows the `{"messages": [...]}` format that Apple's adapter training toolkit accepts. The assistant's response is a JSON string matching the `PortfolioDriftReport` schema exactly — same field names, same constraints, same property ordering (`reasoning` before `status`).

The training data is generated by `adapter-training/scripts/generate_portfolio_data.py`, which creates diverse examples across:
- 30 different stocks and ETFs
- 4-10 holdings per portfolio
- All three account types (all, retirement, taxable)
- Varying drift levels (none, small, moderate, large)
- 10 different user prompt phrasings

200 training + 20 evaluation samples. Once the Apple adapter training toolkit is downloaded, training runs with:

    python -m examples.train_adapter --train-data train.jsonl --eval-data eval.jsonl

## 10. The Full Data Flow

Putting it all together, here's the complete path from user tap to rendered results:

    User taps "Analyze"
        → PortfolioDriftView fires Task { await session.analyzeDrift() }
        → PortfolioDriftSession checks SystemLanguageModel.default.isAvailable
        → Creates LanguageModelSession with FetchPortfolioTool + instructions
        → Sends prompt, requests streaming PortfolioDriftReport generation
        → Model reads prompt + instructions
        → Model decides to call fetchPortfolio tool
        → FetchPortfolioTool.call() returns mock portfolio data as String
        → Model reads portfolio data, generates JSON matching @Generable schema
        → Each stream chunk updates partialReport (PartiallyGenerated)
        → SwiftUI re-renders: summary appears, then analyses, then actions
        → Stream completes → final report extracted via compactMap
        → partialReport cleared, lastReport set, isAnalyzing = false
        → View switches from streaming section to complete report section

Every step runs on-device. No network calls. No API keys. The 4,096 token context window is shared between the prompt, tool output, and generated response — a constraint we'll manage more carefully in Phase 2 (Earnings) where input documents are longer.
