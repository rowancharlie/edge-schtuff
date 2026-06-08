# On-Device Investment Intelligence — Architecture

## Problem Statement

Financial institutions face strict data residency and privacy requirements. Portfolio data, risk assessments, and earnings analysis contain sensitive information that ideally never leaves client devices. Traditional cloud-based AI solutions require sending this data to external servers, creating compliance risk.

**Our approach**: Run investment intelligence entirely on-device using Apple's Foundation Models framework with domain-adapted LoRA adapters. Zero cloud dependency for inference.

## Architecture

```
┌─────────────────────────────────────────────────┐
│                   SwiftUI App                    │
│  ┌───────────┐ ┌───────────┐ ┌───────────────┐  │
│  │ Portfolio  │ │ Earnings  │ │    Risk       │  │
│  │ Drift View │ │ View      │ │ Dashboard     │  │
│  └─────┬─────┘ └─────┬─────┘ └──────┬────────┘  │
│        │              │              │           │
│  ┌─────┴──────────────┴──────────────┴────────┐  │
│  │          Investment Router Session          │  │
│  │   (intent classification → dispatch)        │  │
│  └─────┬──────────────┬──────────────┬────────┘  │
│        │              │              │           │
│  ┌─────┴─────┐ ┌──────┴─────┐ ┌─────┴────────┐  │
│  │ Portfolio  │ │ Earnings   │ │ Risk         │  │
│  │ Drift      │ │ Signal     │ │ Assessment   │  │
│  │ Session    │ │ Session    │ │ Session      │  │
│  └─────┬─────┘ └──────┬─────┘ └─────┬────────┘  │
│        │              │              │           │
│  ┌─────┴──────────────┴──────────────┴────────┐  │
│  │     Foundation Models (LanguageModelSession) │  │
│  │     + Custom Financial LoRA Adapter          │  │
│  │     ~3B params, on-device, 4K context       │  │
│  └─────┬──────────────┬──────────────┬────────┘  │
│        │              │              │           │
│  ┌─────┴─────┐ ┌──────┴─────┐ ┌─────┴────────┐  │
│  │ Portfolio  │ │ Earnings   │ │ Risk/ESG     │  │
│  │ Tools      │ │ Tools      │ │ Tools        │  │
│  │ (mock data)│ │ (mock data)│ │ (mock data)  │  │
│  └───────────┘ └────────────┘ └──────────────┘  │
└─────────────────────────────────────────────────┘
```

## Core API Patterns

### Guided Generation (`@Generable` + `@Guide`)
The model produces structured, type-safe output guaranteed to match Swift types at compile time. No JSON parsing, no runtime validation needed.

```swift
@Generable
struct DriftAnalysis {
    @Guide(description: "Reasoning about the portfolio's drift status")
    let reasoning: String       // Generated FIRST — model reasons before scoring

    @Guide(.anyOf(["over-allocated", "under-allocated", "on-target"]))
    let status: String

    @Guide(.range(-100.0...100.0))
    let driftPercentage: Double
}
```

### Tool Protocol
Tools let the model request live data from the app. The framework handles the call graph automatically.

```swift
struct FetchPortfolioTool: Tool {
    let name = "fetchPortfolio"
    let description = "Returns current portfolio holdings and target allocation."

    @Generable struct Arguments { /* ... */ }

    func call(arguments: Arguments) async throws -> ToolOutput {
        // Return mock or real portfolio data
    }
}
```

### Session Wrappers
Each feature has a dedicated session with domain-specific instructions, tools, and optional adapter.

## Adapter Training Workflow

1. **Create JSONL** — domain-specific conversations (prompt → structured response)
2. **Train adapter** — Apple's Python toolkit, LoRA rank 32
3. **Export** — `.foundationModelAdapter` bundle (~160MB)
4. **Load in Swift** — `SystemLanguageModel(adapter:)` or via Background Assets
5. **Evaluate** — Python FM SDK for quality metrics

### Progressive Training Strategy
- Phase 1: Single-task adapter (portfolio drift only)
- Phase 2: Multi-task adapter (drift + earnings)
- Phase 3: Full financial adapter (all three tasks)
- Phase 4: Add routing capability

## Constraints & Tradeoffs

| Constraint | Impact | Mitigation |
|---|---|---|
| 4,096 token context | Can't process full earnings transcripts | Chunk documents, extract per-chunk, merge |
| ~3B parameters | Classification > reasoning | Use for extraction/classification, not analysis |
| Guardrails | May block financial risk language | Careful prompt engineering, test edge cases |
| Device-only | No fallback if model unavailable | Graceful degradation UI, availability checks |
| Adapter size ~160MB | Distribution concern | Background Assets framework, not in app bundle |

## Privacy Guarantees

- All inference runs on Apple Silicon Neural Engine
- No network calls for AI features
- Portfolio data stays in app sandbox
- Adapter weights are static (no model updates from user data)
- Compliant with data residency requirements by design
