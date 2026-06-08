# Adapter & Model Design Guide

A practical framework for deciding when to create new adapters, combine tasks, or use Core ML instead.

---

## The Decision Tree

```
"Should this be the same adapter or a different one?"

1. Does it need different INSTRUCTIONS?
   └─ Yes → Different adapter

2. Does it process different INPUT formats?
   └─ Yes → Different adapter

3. Does it produce different OUTPUT schemas (@Generable structs)?
   └─ Yes → Different adapter

4. Would you hire different people for these jobs?
   └─ Yes → Different adapter

5. All the same? → Same adapter
```

---

## The Hiring Analogy

Think of each adapter as hiring a specialist:

| Scenario | Analogy | Verdict |
|---|---|---|
| Drift detection + earnings extraction | Portfolio analyst + research analyst | **Two adapters** — different skills |
| US portfolio drift + international portfolio drift | Same analyst, different markets | **One adapter** — same job |
| Risk scoring from numbers | Quant (doesn't need language) | **Core ML model** — not an adapter |
| Drift analysis + rebalancing recommendations | Same analyst, same meeting | **One adapter** — same workflow |
| Classifying tickers into sectors | Lookup table / simple classifier | **Core ML model** — no reasoning needed |

---

## Model Capacity Budget

```
Base model: ~3B parameters (fixed, can't change)
Adapter: 66.6M trainable parameters (2.1% of base)

Think of it like a person's working memory:

  One task     → deep expertise     ← specialist (best quality)
  Two tasks    → good at both       ← still ok for related tasks
  Five tasks   → shallow at each    ← struggling
  Ten tasks    → mediocre at all    ← generalist (worst quality)

The smaller the model, the fewer tasks one adapter should handle.

  ~3B model  → 1-2 tasks per adapter (our case)
  ~7B model  → 2-4 tasks per adapter
  ~70B model → many tasks per adapter
```

---

## Decision Checklist

Before creating an adapter, answer these:

### 1. What's the job?
Write it in one sentence. If you need "and" more than once, it's probably multiple adapters.

- "Classify portfolio holdings as over/under/on-target and recommend rebalancing" → **One clear job** → one adapter
- "Extract earnings data AND score risk AND route intents" → **Three jobs** → three adapters

### 2. What's the input format?
Same format across use cases → one adapter. Different formats → split.

- Portfolio drift: a holdings table with ticker/current%/target%
- Earnings extraction: a paragraph of earnings call transcript
- Different inputs → different adapters

### 3. What's the output schema?
Same `@Generable` struct → one adapter. Different structs → split.

- `PortfolioDriftReport` (analyses + actions)
- `EarningsExtraction` (figures + sentiment + guidance)
- Different outputs → different adapters

### 4. How much training data do you have?
Less data = more focused adapter.

| Data Volume | Recommendation |
|---|---|
| <100 samples | Very focused, single sub-task |
| 100-500 samples | One well-defined task |
| 500-2,000 samples | One task with variations |
| 2,000+ samples | Could attempt 2 related tasks |

### 5. How often does each task change?
If earnings extraction rules change but drift detection doesn't, separate adapters let you update one without risking the other.

### 6. What's the model size?
Smaller model = fewer tasks per adapter. Our Apple Foundation Model at ~3B parameters means **1 task per adapter is safest**.

---

## Adapter vs Core ML: When to Use Which

```
┌─────────────────────────────────────────────────────────┐
│                                                         │
│   Need text in AND text out?                            │
│   ├─ Yes → Foundation Model + Adapter                   │
│   │   Examples:                                         │
│   │   • "Analyze this portfolio" → structured report    │
│   │   • "What did Apple report?" → extracted figures    │
│   │   • "Explain my risk" → natural language reasoning  │
│   │                                                     │
│   └─ No → Consider Core ML                             │
│       │                                                 │
│       ├─ Numbers in → number out?                       │
│       │   → Core ML (regression/classification)         │
│       │   Examples:                                     │
│       │   • Historical prices → volatility score        │
│       │   • Holdings + weights → risk score             │
│       │   • Transaction data → fraud probability        │
│       │                                                 │
│       ├─ Need a category/label?                         │
│       │   → Core ML (classifier)                        │
│       │   Examples:                                     │
│       │   • Ticker → GICS sector                        │
│       │   • Transaction → expense category              │
│       │   • Alert → priority level                      │
│       │                                                 │
│       ├─ Need both reasoning AND computation?           │
│       │   → Core ML computes, Adapter explains          │
│       │   Example:                                      │
│       │   • Core ML: "volatility score = 78/100"        │
│       │   • Adapter: "NVDA has high volatility (78/100) │
│       │     combined with 3.8% over-allocation,         │
│       │     creating elevated risk. Consider trimming."  │
│       │                                                 │
│       └─ Need it to be fast (<10ms)?                    │
│           → Core ML (always)                            │
│           Adapter inference = 3-8 seconds               │
│           Core ML inference = <10 milliseconds          │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## Our Project: Adapter Map

| Phase | Task | Type | Why |
|---|---|---|---|
| Phase 1 | Portfolio drift detection | **Adapter** | Text reasoning: reads holdings, classifies drift, recommends trades with tax reasoning |
| Phase 2 | Earnings signal extraction | **Adapter** | NLP: reads transcript text, extracts structured financial data |
| Phase 3 | Risk assessment scoring | **Adapter** + **Core ML** | Adapter for reasoning/explanation, Core ML for numerical scores |
| Phase 4 | Intent routing | **Adapter** | Text classification: reads user question, routes to correct feature |
| Phase 5 | Volatility prediction | **Core ML** | Pure numbers: price history in, volatility score out |
| Phase 5 | Anomaly detection | **Core ML** | Pure numbers: allocation pattern in, outlier flag out |
| Phase 5 | Sector classification | **Core ML** | Simple lookup: ticker in, GICS sector out |

**Total: 4 adapters + 3 Core ML models** (not 1 adapter for everything)

---

## Common Mistakes

### 1. "It's all finance, so one adapter"
Same domain ≠ same task. A hospital doesn't train one person to be a surgeon AND radiologist AND pharmacist.

### 2. "More training data = better"
Not if you're mixing unrelated tasks. 200 focused samples > 2,000 mixed samples for a 3B model.

### 3. "I'll just make the adapter bigger"
You can't. Apple fixes the LoRA rank at 32. The adapter capacity is what it is.

### 4. "Core ML is overkill for a simple number"
Core ML inference is <10ms. The LLM takes 3-8 seconds to produce the same number, and might get it wrong. Use the right tool.

### 5. "I need an adapter for everything"
If you don't need natural language reasoning, you don't need an adapter. Classification, prediction, scoring — these are Core ML's domain.

---

## Runtime: How Adapters Load

```swift
// Adapters swap at runtime in <1 second
// The system is designed for this pattern

let driftAdapter = try SystemLanguageModel.Adapter(fileURL: driftURL)
let earningsAdapter = try SystemLanguageModel.Adapter(fileURL: earningsURL)

// Phase 4 router picks the right one:
switch classifiedIntent {
case .portfolioDrift:
    let session = LanguageModelSession(adapter: driftAdapter, ...)
case .earningsAnalysis:
    let session = LanguageModelSession(adapter: earningsAdapter, ...)
case .riskAssessment:
    let session = LanguageModelSession(adapter: riskAdapter, ...)
}
```

Storage: ~160MB per adapter. For 4 adapters = ~640MB total. Manageable on modern devices (iPhone 15 Pro has 256GB+).

---

## Quick Reference Card

```
SAME adapter when:
  ✓ Same instructions
  ✓ Same input format
  ✓ Same output schema
  ✓ Same "job description"
  ✓ Variations of one task (different data, same reasoning)

DIFFERENT adapter when:
  ✗ Different instructions
  ✗ Different input format
  ✗ Different output schema
  ✗ Different cognitive skill needed
  ✗ Independent update cycles

CORE ML instead when:
  ✗ No natural language needed
  ✗ Numbers in → numbers out
  ✗ Need <10ms latency
  ✗ Simple classification or prediction
  ✗ The LLM would just be doing math (badly)
```
