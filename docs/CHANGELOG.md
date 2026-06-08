# Changelog

## Phase 1 — Portfolio Drift Detection (2026-03-04)

### Added
- **Streaming generation** — `PortfolioDriftSession.analyzeDrift()` now uses `streamResponse` for progressive UI updates
  - View shows partial results as the model generates (summary → analyses → actions)
  - `partialReport` property exposes `PortfolioDriftReport.PartiallyGenerated` during streaming
  - Final complete report assembled from partial data after stream completes
- **Comprehensive test suite** — 21 tests across 5 suites, all passing:
  - `PortfolioDriftSessionTests` — initialization, instructions validation, model availability, error handling
  - `PortfolioDriftViewTests` — data model validation, status values, drift sign correctness
  - (Existing) `PortfolioModelsTests`, `PortfolioToolsTests`, `AdapterManagerTests`
- **SwiftUI preview** — `#Preview("Empty State")` for `PortfolioDriftView`
- **Training data pipeline**:
  - `adapter-training/scripts/generate_portfolio_data.py` — generates diverse portfolio drift examples
  - `adapter-training/data/portfolio-drift/train.jsonl` — 200 training samples (1,460 holding analyses)
  - `adapter-training/data/portfolio-drift/eval.jsonl` — 20 evaluation samples

### Changed
- `PortfolioDriftSession.instructions` is now `nonisolated static let` to allow access from non-MainActor test contexts
- View shows "Fetching portfolio data..." while waiting for tool call, then streams partial results

### Decisions
- **Streaming first** — streaming provides better UX for on-device inference (3B model is fast but not instant)
- **Conversational JSONL format** — `{"messages": [{"role": "...", "content": "..."}]}` matches Apple toolkit's expected schema; tool-calling format to be validated against `Schema.md` when toolkit is downloaded
- **Training data diversity** — 30 stocks + ETFs, 4-10 holdings per sample, random drift levels, tax considerations

### Training Data Research Findings
- Apple's toolkit accepts both bare array and `{"messages": [...]}` JSONL formats
- Tool-calling training data format is incompletely documented (Apple Developer Forums thread 794839)
- `Schema.md` in the downloaded toolkit is the authoritative specification
- Recommended: download toolkit from developer.apple.com and validate format before training

---

## Phase 0 — Foundation (2026-03-04)

### Created
- `CLAUDE.md` — project brain with conventions, architecture, and API patterns
- `docs/ARCHITECTURE.md` — shareable knowledge doc with architecture diagram
- `docs/CHANGELOG.md` — this file
- Custom slash commands: `/research`, `/poc`, `/benchmark`
- `FinancialAdapterPOC/Package.swift` — Swift package (swift-tools-version 6.2, macOS 26 / iOS 26)
- Phase 1 source files (ahead of schedule):
  - `Sources/Models/PortfolioModels.swift` — `@Generable` types: `PortfolioHolding`, `DriftAnalysis`, `RebalanceAction`, `PortfolioDriftReport`
  - `Sources/Tools/PortfolioTools.swift` — `FetchPortfolioTool` with mock portfolio data
  - `Sources/Sessions/PortfolioDriftSession.swift` — `@MainActor` session wrapper with domain instructions
  - `Sources/Views/PortfolioDriftView.swift` — SwiftUI dashboard showing drift status
  - `Sources/Adapters/AdapterManager.swift` — adapter loading utilities
  - `Sources/App/FinancialAdapterApp.swift` — app entry point with navigation
- Test infrastructure (10 tests, 3 suites, all passing):
  - `Tests/PortfolioModelsTests.swift`
  - `Tests/PortfolioToolsTests.swift`
  - `Tests/AdapterManagerTests.swift`
- Adapter training directory structure
- Updated `.claude/settings.local.json` with Swift build/test permissions

### Decisions
- **swift-tools-version 6.2** — required for `.macOS(.v26)` / `.iOS(.v26)` platform targets
- **System framework only** — FoundationModels ships with OS, use `linkedFramework` not SPM dependency
- **Tool returns String** — `ToolOutput` was removed in Beta 4; `String` conforms to `PromptRepresentable`
- **@MainActor for Observable classes** — `@Observable` + `Sendable` conflicts in Swift 6 strict concurrency
- **Property ordering** — reasoning fields before score fields in `@Generable` types
- **Library + executable split** — `FinancialAdapterLib` (testable) + `FinancialAdapterApp` (entry point)
- **Mock data first** — Tools return mock data; real data integration is a future phase
- **Testing from the start** — tests accompany each feature as built

### Lessons Learned
- SourceKit diagnostics can lag behind actual compilation — trust `swift build` over IDE warnings
- Foundation Models API underwent breaking changes between Beta 3 and Beta 4
- The manifest compiler uses a separate compile target (macosx14.0) that requires correct `swift-tools-version` for newer platform APIs
