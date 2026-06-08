# Financial Adapter POC — Project Brain

## What This Is
A proof-of-concept demonstrating on-device investment intelligence using Apple's Foundation Models framework with custom LoRA adapters. No data leaves the device — no cloud API keys needed.

**Target**: macOS 26+ / iOS 26+ with Apple Intelligence enabled
**Hardware**: Apple Silicon (M1+ Mac, A17 Pro+ iPhone)

## Architecture Overview
- **Foundation Models framework** — system framework for on-device ~3B parameter model
- **Custom adapters** — LoRA rank 32 (~160MB), trained via Apple's Python toolkit
- **Guided generation** — `@Generable` / `@Guide` macros for type-safe structured output
- **Tool calling** — `Tool` protocol for model ↔ app data exchange
- See `docs/ARCHITECTURE.md` for full details

## Key Technical Constraints
- **4,096 token context window** (shared input + output) — chunk long documents
- **~3B params** — good at classification/extraction, not complex reasoning
- **Guardrails** may false-positive on financial risk/loss language
- **Adapters** distributed via Background Assets, not bundled in app

## Project Structure
```
FinancialAdapterPOC/     — Swift package (macOS 26 / iOS 26)
  Sources/App/           — SwiftUI entry point
  Sources/Models/        — @Generable financial data types
  Sources/Tools/         — Foundation Models Tool conformers
  Sources/Sessions/      — LanguageModelSession wrappers
  Sources/Adapters/      — Adapter loading utilities
  Sources/Views/         — SwiftUI views
  Tests/                 — Unit & integration tests
adapter-training/        — Python adapter training pipeline
  data/                  — JSONL training datasets per feature
  scripts/               — Training & evaluation scripts
  checkpoints/           — Trained adapter outputs
notebooks/               — MLX experimentation
docs/                    — Architecture & changelog
```

## Implementation Phases
1. **Phase 0** — Foundation (project setup, docs, scaffold)
2. **Phase 1** — Portfolio Drift Detection (simplest vertical slice)
3. **Phase 2** — Earnings Signal Extraction (NLP showcase)
4. **Phase 3** — Risk Assessment Scoring (privacy story)
5. **Phase 4** — Orchestration Layer (smart routing)

## Swift Conventions

### Foundation Models API Patterns (Xcode 26.1+)
```swift
import FoundationModels

// Structured output types
@Generable struct MyOutput {
    @Guide(description: "What this field represents")
    let field: String

    @Guide(.range(1...10))
    let score: Int
}

// Tool definition — returns String (conforms to PromptRepresentable)
// NOTE: ToolOutput was removed in Beta 4. Return String directly.
struct MyTool: Tool {
    let name = "myTool"
    let description = "What this tool does"

    @Generable struct Arguments {
        @Guide(description: "Argument description")
        let param: String
    }

    func call(arguments: Arguments) async throws -> String {
        return "result"
    }
}

// Session creation
let session = LanguageModelSession(
    tools: [MyTool()],
    instructions: "Domain-specific instructions here."
)
let response = try await session.respond(to: prompt, generating: MyOutput.self)
```

### Important API Notes
- `swift-tools-version: 6.2` required for `.macOS(.v26)` / `.iOS(.v26)`
- `FoundationModels` is a system framework — use `linkedFramework` in Package.swift, no SPM dependency
- Tool `call()` returns `String` (or any `PromptRepresentable`), NOT `ToolOutput`
- `@Observable` classes should NOT conform to `Sendable` — use `@MainActor` instead
- `@Generable` enums must be `String` raw-value + `CaseIterable`

### Code Style
- Swift 6 strict concurrency
- SwiftUI for all views
- `@Observable` for view models
- Prefer `let` over `var`
- Keep files focused — one major type per file
- Property ordering in @Generable: put reasoning/explanation fields BEFORE score/classification fields (so the model reasons before deciding)

## Build & Test
```bash
cd FinancialAdapterPOC
swift build
swift test
```

## Agent Workflow
- Use `/research <topic>` to dispatch researcher agent for Apple API / domain research
- Use `/poc <feature>` to dispatch coordinator → implementer pipeline
- Use `/benchmark` to dispatch validator agent for performance testing
- Always verify `swift build` succeeds after changes
- Run `swift test` after implementing new features
- Update `docs/CHANGELOG.md` after each phase
