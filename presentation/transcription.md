# Edge AI for Financial Services — Presentation Transcription

> Word-for-word script aligned to each slide in `edge-ai-executive.html`.
> Tone: professional, grounded, opportunistic. Not hype — informed conviction.
> Estimated delivery: 25–30 minutes.

---

## Slide 1 — Opening Hook

*[Slide shows: "The bank in your customer's pocket is about to become their most trusted financial advisor." Five platform logos — Google, Microsoft, Meta, Qualcomm, Apple — plus a POC badge.]*

Thank you for having me. I want to start with a simple observation.

Every major platform company — Google, Microsoft, Meta, Qualcomm, Apple — is now shipping frameworks that allow AI models to run directly on phones and laptops. Not as a research project. As production infrastructure, built into their operating systems.

When that many companies converge on the same architectural bet at the same time, it's worth paying attention.

What I'd like to do today is walk through what this means for financial services specifically — why this sector is particularly well positioned to benefit — and show you a working proof of concept we built to test these ideas. That last badge on the screen, the POC — that's real software running on real hardware, no cloud, no API keys.

Let's start with the market context.

---

## Slide 2 — The Inflection Point

*[Slide shows: "2026: AI moves to the device — and banking is the biggest beneficiary." Bar chart of edge AI market growth from $14B to $119B. Four feature rows on the right.]*

The edge AI market is projected to grow from fourteen billion in 2023 to roughly a hundred and nineteen billion by 2033. Those are industry analyst numbers, so take the exact figures with appropriate skepticism. But the directional signal is clear — there's significant capital and engineering effort flowing into on-device inference.

What matters more than the market size are the four structural advantages on the right side of this slide.

Fraud detection speed. A cloud round-trip adds two hundred to five hundred milliseconds. On-device inference runs in under a hundred. In fraud prevention, that difference matters — it's the gap between blocking a transaction and approving one.

Data privacy. Portfolio holdings, balances, transaction history — this is among the most sensitive consumer data that exists. When inference runs on-device, that data doesn't transit a network. That's not a policy commitment. It's an architectural fact.

Personalization. Each customer's financial situation is unique. On-device models can learn individual patterns without requiring centralized data aggregation.

And compliance efficiency. On-device processing simplifies data residency questions and eliminates per-query cloud costs for routine features.

These advantages are structural. They don't depend on any single vendor or framework. Let me show you why financial services is where this matters most.

---

## Slide 3 — Why Financial Services?

*[Slide shows: "Three forces that make banking a perfect fit for on-device AI." Three cards: Privacy by Architecture, Latency That Saves Money, Personalization Without a Data Lake.]*

Three forces make this sector particularly well suited for on-device AI.

Privacy by architecture. Financial data requires the highest standard of protection. On-device inference provides a structural guarantee — the data physically doesn't leave the device. That's a meaningful step beyond encryption in transit or access policies. It removes the data movement entirely.

Latency that saves money. Fraud detection, transaction classification, real-time risk alerts — these are all time-sensitive tasks where milliseconds translate directly to dollars. Sub-hundred-millisecond inference is a practical capability with real business impact.

And personalization without a data lake. The ability to tailor financial insights to an individual — their spending patterns, their goals, their risk tolerance — without aggregating that information into a central system. Every account holder gets a level of personalized service that today is typically reserved for high-net-worth clients.

Now, there are multiple platforms building this infrastructure. Let me give you a quick landscape overview.

---

## Slide 4 — The Platform Race

*[Slide shows: "Every major platform is racing to own AI at the edge." Six platform cards with details.]*

Here's the current landscape as of June 2026. Six major players, six different approaches.

Google ships Gemma 4 with open weights — a mixture-of-experts model that runs through Android's AICore framework. Open source, LoRA fine-tuning supported.

Microsoft has Phi-4, deploying Phi Silica directly to Windows via system updates. Strong reasoning performance for a small model. A hundred and twenty-eight thousand token context.

Meta runs Llama 3.2 through ExecuTorch — a fifty-kilobyte runtime already deployed inside WhatsApp, Instagram, and Facebook. That gives them on-device inference at a scale no one else has.

Qualcomm provides the silicon layer. Their Hexagon NPU is significantly faster each generation, with over a hundred pre-optimized models in their developer hub.

Samsung is integrating on-device Gemini into their Galaxy AI features — scam detection, call screening.

And Apple ships the Foundation Models framework with macOS 26 and iOS 26. The tightest OS integration — the same model powering Siri and Writing Tools is available to third-party apps. Custom LoRA adapter support. Closed ecosystem, but the deepest vertical integration.

We chose Apple's stack for our proof of concept because of that vertical integration and the privacy-first architecture. But the strategic opportunity is cross-platform — the thesis holds regardless of which ecosystem you prioritize.

Let me show you what we built.

---

## Slide 5 — What We Built

*[Slide shows: "We proved the technology works for finance — today." Three feature cards. Stats: 3 adapters, 500+ examples, 100% JSON validity, M3 Pro.]*

We built a working proof of concept — three financial AI features, each powered by a custom-trained LoRA adapter, all running entirely on-device.

Portfolio Drift Detection. The model analyzes twelve holdings against target allocations, identifies which positions have drifted, and generates rebalancing recommendations. It uses tool calling to access portfolio data and streaming to deliver results progressively.

Earnings Signal Extraction. We pull live 8-K filings from the SEC's EDGAR system and process them on-device. The model extracts revenue figures, EPS, guidance direction, and sentiment — returning structured data, not prose.

Risk Assessment Scoring. A six-factor model covering concentration, volatility, liquidity, sector exposure, geographic exposure, and drawdown risk. Each factor scored on a one-to-ten scale with prioritized mitigation actions.

The key numbers: three adapters trained, over five hundred training examples per feature, one hundred percent valid JSON on structured output. All of this runs on an M3 Pro — consumer hardware, not a data center.

Let me walk you through the actual application.

---

## Slide 6 — Dashboard View

*[Slide shows: iPhone mockup of Portfolio tab. Feature rows on right describing data, charts, and navigation.]*

This is the main dashboard. What you see on the left is the actual app interface running on an iPhone.

The Meridian Family Trust — a twelve-point-eight-million-dollar portfolio across seventeen holdings. The donut chart breaks down allocation by asset class. Every number on this screen is driven by the app's data model — this isn't a static mockup.

The architecture is straightforward. SwiftUI with @Observable for reactive data binding. Swift Charts for the allocation visualization. Four tabs at the bottom — Portfolio, Earnings, Risk, and AI Assistant — each backed by its own LanguageModelSession with domain-specific system instructions.

Let me show you what happens when the model actually runs.

---

## Slide 7 — Portfolio Drift Detection

*[Slide shows: iPhone mockup of drift analysis. Adapter comparison panel on right.]*

Here's drift analysis in action. The model evaluates each holding against its target allocation and classifies it as over-allocated, under-allocated, or on-target.

On the screen — AAPL at fourteen-point-two percent versus a ten percent target, flagged as over by four-point-two percent. SPY at eight-point-two versus twelve, flagged as under. The model generates specific recommendations: sell AAPL, buy SPY, buy BND.

This uses streaming structured output. The UI updates progressively as the model generates each row — the user sees results building in real time.

The adapter comparison on the right is important. The base model — the one that ships with the device — misses subtleties. UNH at negative one-point-one percent drift gets incorrectly labeled as on-target. MSFT at negative zero-point-nine gets misclassified as under-allocated.

The trained adapter handles both correctly. It learned the business rule: holdings within plus or minus one percent of target are considered on-target. That's a domain-specific judgment the base model doesn't have, and it's exactly the kind of thing a custom adapter can encode.

---

## Slide 8 — Earnings Signal Extraction

*[Slide shows: iPhone mockup of AAPL earnings. Feature rows and code snippet on right.]*

Earnings signal extraction using live SEC EDGAR data.

On the screen, Apple's quarterly results — pulled from an actual 8-K filing. Revenue, EPS, and services revenue — all with beat/miss classification. Guidance direction, overall sentiment. Below that, qualitative signals: a record services quarter and a buyback extension.

The technical detail worth noting: the model returns a typed Swift struct using the @Generable macro. Fields like revenueBeat, epsActual, guidanceStatus, and overallSentiment are defined at the type level. The compiler enforces the schema. There's no string parsing, no JSON wrangling — just typed data flowing directly into the UI.

The privacy aspect is relevant here too. The companies you're researching, the filings you're analyzing — that stays on your device. Your research interest is never transmitted to an external service.

---

## Slide 9 — Risk Assessment

*[Slide shows: iPhone mockup of risk scoring. Adapter comparison on right.]*

Risk assessment — the feature that most clearly illustrates the privacy value proposition.

The model scores this portfolio across six dimensions. Concentration: seven out of ten — the top three holdings represent over thirty-five percent of the portfolio. Volatility: five out of ten at twenty-two percent annualized. Liquidity is low risk at two — all public equities. Sector exposure: four — tech at thirty-seven percent.

The recommended actions are specific: trim NVDA by four percent, flagged as immediate priority. Increase BND to ten percent, flagged as short-term.

The adapter comparison makes the case for domain training. The base model assigns the same overall score — six out of ten — but offers only generic commentary. The adapter references specific benchmarks: thirty-seven percent tech versus twenty-eight percent for the S&P 500. It cites beta values. It suggests specific trim amounts. That specificity is what makes the output actionable.

And consider what data we just processed on-device. Every holding. Every allocation percentage. Every risk factor. That's a complete picture of someone's financial exposure. The fact that this analysis runs locally — with no server involved — is a meaningful advantage for any institution that takes data stewardship seriously.

---

## Slide 10 — The Domain Moat

*[Slide shows: "LoRA adapters — 160MB of proprietary domain intelligence." Training pipeline on left, adapter insight on right.]*

Let me explain why the trained adapter is the competitive advantage — not the base model.

On the left, the training pipeline. You design domain-specific training data — in our case, over five hundred hand-crafted examples covering edge cases and boundary conditions. You train the adapter using Apple's toolkit — LoRA rank thirty-two, about sixty-seven million trainable parameters. You validate on held-out evaluation data. And you deploy the adapter to devices via the Background Assets framework — no app update required.

The resulting adapter is roughly a hundred and sixty megabytes. That's where your proprietary domain intelligence lives.

Here's the key insight: the base model is the same for everyone. Every app on every device has access to the same three-billion-parameter foundation model. It's a commodity.

The adapter trained on your data — your transaction patterns, your risk models, your compliance rules — that's proprietary. Your competitors can't replicate it because they don't have your data. This is a meaningful, defensible technical advantage in a space where the underlying models are converging.

---

## Slide 11 — Near-Term Wins

*[Slide shows: iPhone mockup of fraud alert. Four feature rows on right.]*

Let me shift from what we've built to what's ready to build now.

On the left, a fraud interruption scenario. A customer is making a forty-eight-hundred-dollar transfer to an external account. The on-device model recognizes patterns consistent with social engineering and raises an alert — before the transfer leaves the device. The customer sees a clear warning, a review option, and a muted "send anyway" button. Analyzed on-device in under a hundred milliseconds.

Four capabilities that are ready for pilot programs today.

Fraud interruption before submission. The model detects risky transfer patterns and social engineering cues locally, interrupting suspicious transactions at the source.

A private financial copilot. On-device cash flow summaries, spending analysis, and conversational financial Q&A. No data leaves the device. This is private banking intelligence for every account holder.

In-the-moment nudges. Proactive alerts like "you may overdraft before payday" — triggered locally in real time. No server round-trip, no batch job.

And document intelligence. Point the camera at a bank statement or tax form. The device extracts charges, flags anomalies, and prefills forms — all processed locally.

---

## Slide 12 — The Next Frontier

*[Slide shows: iPhone mockup of document scanner. Two-column grid: VLM capabilities and Voice capabilities.]*

Looking ahead — when on-device AI becomes multimodal, the capabilities expand significantly.

On the left, a document scanning scenario. The camera captures a bank statement, extracts line items — rent at twenty-four hundred, subscriptions at one twenty-seven — and flags a duplicate charge of eighty-nine dollars. Three items extracted, one anomaly identified. All processed on-device, nothing uploaded.

On the vision side, three near-term opportunities. A screen-native financial analyst that turns statement photos into structured data. Fraud scene reconstruction where customers photograph suspicious documents and the model identifies forgery patterns on-device. And a visual wealth navigator — point the camera at a property listing, get affordability analysis against your actual portfolio.

On the voice side — a multi-turn banking concierge that handles compound instructions. A high-trust transaction co-pilot using voice biometrics for wire transfer confirmation — keeping the entire authentication loop on-device. And voice-to-workflow orchestration — spoken requests translated directly into structured banking operations.

These capabilities depend on multimodal model improvements that are actively shipping. We expect them to be production-viable within twelve to twenty-four months.

---

## Slide 13 — Business Case

*[Slide shows: "From inspiration to institution — what each capability unlocks." Three cards with impact bars.]*

Let me connect these capabilities to measurable business outcomes.

VLM for fraud detection. Customers photograph suspicious items, and the device flags risk before the customer acts — reducing loss without adding friction. Projected impact: fraud loss reduction around fifty percent, customer satisfaction improvement on flagged transactions around twenty-four percent. The metrics to track: social engineering fraud rate and CSAT.

Voice co-pilot for complex transactions. Voice-guided wire transfers and bill payments reduce mis-keyed amounts and wrong-account sends. Projected impact: wire errors down around fifty-seven percent, completion time reduced by half. Track wire fraud rate, reversal rate, and time-to-completion.

Private copilot for engagement. Financial health insights for every customer, not just premium tiers. On-device summaries that drive daily app engagement. Projected impact: engagement up roughly three x, NPS improvement of about twenty-seven points. Track daily active engagement and NPS on financial health features.

Each of these has a defined pilot scope and clear metrics. They're not aspirational — they're scoped for quarterly execution.

---

## Slide 14 — The Speculative Horizon

*[Slide shows: Dark background. "The bolder bets — where this goes by 2030." Three dark cards with SVG illustrations.]*

Now, I want to be transparent — the next three concepts are further out. These are directional ideas, not committed roadmap items. But they're grounded in capabilities that exist in early form today.

Ambient Financial Guardian. A model that monitors your financial state passively — account balances, recurring charges, market movements — and only intervenes when something requires attention. No dashboards. No notification fatigue. Intelligence that protects without demanding attention.

Branchless Relationship Banker. Private banking-quality service for every account holder. The device understands your goals, your cash flow patterns, your risk tolerance. It proactively suggests, warns, and optimizes. The branch visit becomes unnecessary not because service deteriorates — but because the on-device experience is more responsive and more personalized.

Emotion-Aware Service Agent. A model that detects stress and urgency in customer interactions. Someone panicking about a stolen card gets a faster, more empathetic service path than someone casually checking a balance. Escalation decisions driven by emotional context, not just issue category.

These are ambitious. But the underlying technical capabilities — ambient sensing, personalization, sentiment analysis — are all advancing rapidly in the on-device space.

---

## Slide 15 — Smart Routing

*[Slide shows: "Not cloud vs. edge — route smartly." Routing decision flow diagram. Three capability columns.]*

I want to address the practical architecture question, because this is not a binary choice between cloud and edge.

The right approach is hybrid routing. An incoming task gets evaluated on context length and sensitivity. Short-context tasks under four thousand tokens — fraud alerts, transaction classification, spending nudges — route to Apple Intelligence. LoRA adapters, OS-native, instant response.

Longer-context tasks — full statement analysis, regulatory document review — route to open local models like Llama, Phi, or Gemma. These offer a hundred twenty-eight thousand token context windows while keeping data on-device. Fully private, inspectable weights.

And for tasks that genuinely need frontier capabilities — portfolio optimization across thousands of scenarios, cross-customer analytics — those overflow to cloud APIs. Right tool for the right job.

I'll be candid about Apple's constraints. The four-thousand-token context window is limiting. The weights are closed, so you can't inspect model behavior. And the guardrails occasionally false-positive on financial language around risk and loss. These are real limitations. Hybrid routing lets you leverage Apple's strengths — deep OS integration, instant response, adapter support — while routing around the gaps.

---

## Slide 16 — The Roadmap

*[Slide shows: "From pilot to platform — the banking AI timeline." Timeline on left. Three strategic decisions on right.]*

Here's how we see this unfolding in three phases.

Now through 2027: fraud interruption, private financial copilot, document intelligence. Ship on iOS 26 devices. The goal is proving ROI on loss reduction and customer engagement. This is where you build the foundation.

2027 to 2028: VLM-powered statement analysis, voice transaction co-pilot, federated personalization. Context windows expand on-device. Multimodal capabilities become standard. Models improve from device-level usage data without centralizing it.

2029 to 2030: the ambient guardian, the branchless banker, the emotion-aware agent. On-device AI reaches quality parity with cloud for most routine banking tasks.

On the right, three strategic decisions worth making now, regardless of timeline.

Platform commitment. Start with Apple Intelligence for iOS. Run a parallel evaluation of open models for Android coverage.

Data strategy. Begin building proprietary training datasets today. Models are converging — everyone will have access to similar base capabilities. Your domain data, your transaction patterns, your business rules — that's what creates lasting differentiation.

Team investment. On-device ML is a scarce skillset right now. Institutions that invest early in this capability will have a meaningful head start.

---

## Slide 17 — Call to Action

*[Slide shows: "Three pilots worth starting this quarter." Three pilot cards. Closing statement.]*

I'll close with three concrete pilots worth starting this quarter.

Pilot one: Fraud Interruption. This is the highest-ROI starting point. Clear loss-reduction metric, smallest scope, fastest time to measurable results. Detect social engineering and risky transfers on-device before submission. Measure on fraud loss rate and false positive rate.

Pilot two: Private Financial Copilot. The strongest differentiation story and the strongest privacy narrative for marketing. On-device cash flow summaries and spending insights. Measure on daily active engagement and NPS.

Pilot three: Document Intelligence. Statement explanation and loan form prefill. Reduces operational friction and support volume. Camera to structured data. Measure on form completion rate and support call deflection.

The infrastructure is ready. The frameworks are shipping. The domain expertise is yours to encode.

Thank you. I'm happy to take questions.
