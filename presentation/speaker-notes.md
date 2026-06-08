# Edge AI Executive Presentation — Speaker Notes

> **Presentation file**: `edge-ai-executive.html`
> **Audience**: Financial services executives, senior product and technology leadership
> **Format**: 17 slides, keyboard navigation (← →), or click arrows
> **Estimated runtime**: 30–40 minutes with Q&A

---

## Slide 1 — Opening Hook

**Talking points:**
- Open with the quote directly: "The bank in your customer's pocket is about to become their most trusted financial advisor." Let it land before you add context. Silence after a strong opening is more powerful than rushing to explain it.
- Frame the room: this is a strategic briefing, not a tech demo. You are here because the infrastructure exists today, the competitive window is opening now, and the institutions that move first will define the category.
- AI at the edge means intelligence that is private by architecture, instant by design, and personal without a data lake. Each of those three properties matters independently; together they describe something that cloud AI structurally cannot deliver.
- Name what you are not doing: you are not pitching a vendor, not selling a feature roadmap, and not here to explain what a large language model is. You are here to brief decision-makers on a platform shift.

**Key stat or story to tell verbally:**
"When the iPhone launched in 2007, most banks saw it as a browser in your pocket. The institutions that saw it as a new primary relationship channel reshaped the industry. We are at a similar inflection. The question is not whether AI moves to the device — it is whether your institution shapes how that happens or responds to how a competitor did."

**Transition cue:**
"To understand why this moment is different from the last five years of AI hype, let me show you the market numbers."

**Flagged questions:**
- *"Isn't this just about Apple's new OS features?"*
  Suggested answer: Apple is one of six major platform players building edge AI infrastructure simultaneously. This is a cross-platform, cross-industry platform shift. Apple is a useful lens because their framework is the most vertically integrated and privacy-forward, which makes it the right starting point for financial services — but the strategic thesis holds regardless of which platform you build on.
- *"We already have an AI strategy. Why does edge matter?"*
  Suggested answer: Most current AI strategies are cloud-first strategies. Edge AI adds capabilities that cloud architecturally cannot provide — sub-100ms response with no network round-trip, processing of data that cannot leave the device by policy or regulation, and personalization that happens per-device without centralizing sensitive data. It is additive, not a replacement.

---

## Slide 2 — The Inflection Point

**Talking points:**
- The $14B to $119B trajectory is a compound annual growth rate above 30%. For context, cloud computing grew at roughly 20% CAGR during its formative decade. Edge AI is moving faster because the hardware and software prerequisites arrived simultaneously.
- 2026 is the year the framework infrastructure ships to consumer devices at scale. Apple's Foundation Models framework targets iOS 26 and macOS 26. Google's AICore, Microsoft's Phi Silica, Samsung's Galaxy AI features — these are all shipping or have shipped in the last 18 months. The distribution is reaching billions of devices.
- Banking is the highest-value vertical for edge AI for four specific reasons: fraud detection requires latency in the range of milliseconds that cloud round-trips cannot provide; financial data is the most regulated and most sensitive category of personal data; personalization at the individual account level requires learning patterns that customers will not permit to be centralized; and compliance costs for data transfer and residency are compressible when data does not move.
- The inflection is not about the model being smarter. It is about where inference happens — and the answer is shifting from a server room to the device in the customer's hand.

**Key stat or story to tell verbally:**
"$14 billion to $119 billion in eight years. The last time banking technology saw a market expansion at this rate was the mobile banking transition between 2008 and 2016. The institutions that led that transition are now the digital banking benchmarks. The ones that followed are still paying integration debt."

**Transition cue:**
"The market opportunity is clear. The strategic question for financial services specifically is: what problems does on-device AI solve that cloud cannot? Let me walk through three structural advantages."

**Flagged questions:**
- *"These market projections are always inflated."*
  Suggested answer: Fair skepticism. Strip out the growth projection and look at the platform commitments: Apple, Google, Microsoft, Meta, Qualcomm, and Samsung have all shipped or committed to on-device AI frameworks within the last 18 months. That is not a projection — it is infrastructure that already exists on devices your customers carry today.
- *"Why is 2026 specifically the inflection and not 2024 or 2028?"*
  Suggested answer: 2024 saw the hardware arrive — Apple Silicon A17 Pro, Qualcomm Snapdragon 8 Elite. 2025 saw the model compression techniques mature — LoRA adapters, quantization to 4-bit. 2026 is the year the developer frameworks ship as stable, production-ready APIs that reach consumer devices via OS updates. That is the distribution moment.

---

## Slide 3 — Why Financial Services?

**Talking points:**
- Privacy by architecture is fundamentally different from privacy by policy. A policy can be changed, breached, or subpoenaed. When inference happens on the device and sensitive data is never serialized to a network request, the data residency guarantee is structural. There is no server log to audit because there is no server call.
- Latency that saves money is not a UX argument — it is a fraud argument. Current fraud interruption systems route transactions to cloud models for scoring, introducing 150 to 400 milliseconds of latency. In that window, a fraudulent transaction can complete. On-device scoring can happen in under 20 milliseconds, before the transaction is authorized.
- Personalization without a data lake flips the current model. Today, banks aggregate customer behavior into centralized data warehouses to train personalization models. Customers tolerate this. They do not love it. On-device learning means the model that understands spending patterns, risk tolerance, and financial goals lives entirely on the customer's device — no aggregation, no centralization, and arguably stronger personalization because the signal is richer at the individual level.
- These three forces are not independent — they reinforce each other. The bank that can offer genuinely private, instant, personalized intelligence has a differentiation story that no cloud-only competitor can replicate.

**Key stat or story to tell verbally:**
"A major European bank discovered their cloud fraud scoring system was adding 280 milliseconds of latency to every transaction. On mobile, that is perceptible — customers noticed and complained. More critically, it meant fraudulent transactions were completing before the score was returned. On-device scoring eliminates that latency floor entirely."

**Transition cue:**
"So the opportunity in financial services is clear. The next question is which platform infrastructure to build on — and right now there are six serious players racing to own AI at the edge."

**Flagged questions:**
- *"Can't we achieve privacy with better cloud security and data governance?"*
  Suggested answer: You can reduce risk, but you cannot achieve structural zero-transfer privacy through governance. Every time data moves to a server — even a secure, compliant, audited server — it creates a transfer event, a log entry, a potential breach surface. On-device inference eliminates that event entirely. For financial data subject to GDPR, CCPA, or sector-specific residency rules, structural prevention is a different category of guarantee than policy-based prevention.
- *"Our fraud system already has ML at the network layer. What does device-level add?"*
  Suggested answer: Network-level fraud detection catches known patterns after the transaction initiates. Device-level inference can operate before the user even submits — analyzing behavioral signals like typing cadence, location context, and device state in milliseconds. The two layers are complementary; device-level adds a first line of defense that is invisible to the network.

---

## Slide 4 — The Platform Race

**Talking points:**
- Six players, six different strategic bets on where value gets captured. Apple owns the chip, the OS, the framework, and the distribution channel — the most vertically integrated position in the market. Google bets on open weights and cross-platform reach with Gemma running on Android and iOS. Microsoft embeds Phi Silica into the Windows kernel and Copilot into every enterprise surface. Meta uses its three-billion-user distribution as the delivery mechanism for Llama. Qualcomm is the infrastructure layer — their Hexagon NPU is inside products from every other player. Samsung is closest to the carrier and enterprise use case, with on-device scam detection and real-time call screening.
- The strategic question your institution must answer is: which platform do your customers use, and which platform aligns with your data governance requirements? For consumer banking on iOS and macOS, Apple is the obvious starting point. For enterprise Windows environments, Microsoft's stack is the natural fit. The right answer is probably both, with a routing layer.
- Platform lock-in is a real risk. The adapter format Apple uses — `.fmadapter` — is not compatible with the GGUF format used by open-source models on Android or Windows. Your training investment is platform-specific. Build your data strategy to be platform-agnostic even if your deployment is platform-specific.
- The race is accelerating. Each of these vendors made significant platform announcements in the last 12 months. The window to build category-defining applications before these capabilities are table stakes is measured in years, not decades.

**Key stat or story to tell verbally:**
"Qualcomm's Hexagon NPU is 46% faster generation over generation. They have over a hundred pre-optimized models in their AI Hub today. They do not make the end-user product — they are the Intel of this wave. Understanding the silicon layer matters because it tells you which capabilities are hardware-constrained today and which will be performance-competitive within two product generations."

**Transition cue:**
"Understanding the landscape is necessary context. But strategy without proof is just a slide deck. Let me show you what we built — running code, on real hardware, today."

**Flagged questions:**
- *"Should we wait until a clear platform winner emerges before investing?"*
  Suggested answer: The platform race will likely not produce a single winner in consumer financial services — Apple and Android together cover 98% of smartphones, and enterprise Windows is a third significant surface. Waiting for consolidation means ceding the early-mover advantage. The lower-risk approach is to invest in platform-agnostic data assets — training data, evaluation frameworks, domain expertise — that compound regardless of which platform runtime you deploy to.
- *"Is Apple's framework production-ready?"*
  Suggested answer: The Foundation Models framework targets iOS 26 and macOS 26, currently in developer beta. General availability is expected with the OS release cycle. The API is stable enough for production architecture planning today. The right posture is to build POCs now, finalize production architecture as beta stability increases, and be positioned to ship when GA lands.

---

## Slide 5 — What We Built

**Talking points:**
- Three features, three domain adapters, all on-device. This is not a research project or a vendor demo — it is a working Swift package running on Apple Silicon hardware in this room. Portfolio drift detection, earnings signal extraction, and risk assessment scoring all operate without a network call.
- The technical foundation is Apple's Foundation Models framework with the `@Generable` macro for structured output. The model does not return a string that you parse — it returns a typed Swift struct with compile-time guarantees. That is the difference between a chatbot and an intelligence layer in a production application.
- The adapters are LoRA weight deltas at rank 32 — approximately 160 megabytes per adapter, trained on curated domain-specific conversations. The base model is the OS-provided ~3B parameter model. The adapter layers the domain knowledge on top without modifying the base.
- This demonstrates the full production path: data curation, adapter training, on-device deployment, and SwiftUI integration. Every step in the pipeline is complete and testable.

**Key stat or story to tell verbally:**
"I trained the portfolio drift adapter on 200 curated examples. Total training time on an M3 Pro was under two hours. Total data curation time was roughly four hours. The resulting adapter correctly handles boundary cases — a position at minus 0.9% of target, which is within the plus-or-minus 1% tolerance — that the base model misclassifies. Domain knowledge transferred from 200 well-constructed examples."

**Transition cue:**
"Let me show you what the end user actually sees — the full brokerage-grade interface that wraps these intelligence features."

**Flagged questions:**
- *"How hard was this to build?"*
  Suggested answer: The interface layer is straightforward SwiftUI development. The genuinely new work is the adapter training pipeline — understanding Apple's training data format, the Python environment requirements, and the structured output patterns. An experienced iOS team with one ML engineer could replicate this POC in two to three weeks. The institutional investment is in data curation, which scales with the quality and specificity of your domain.
- *"Is 200 training examples really enough?"*
  Suggested answer: For targeted domain adaptation — teaching the model a specific decision boundary, like the plus-or-minus 1% drift threshold — yes, 200 high-quality examples is sufficient. The LoRA technique is designed for data-efficient fine-tuning. For broader capability improvements, you would want 1,000 to 5,000 examples. The data quality matters more than the quantity for narrow tasks.

---

## Slide 6 — Dashboard View

**Talking points:**
- This is what the end user sees — brokerage-grade quality, native iOS performance, zero cloud dependency. The Meridian Family Trust account shows $12.8M in assets, 17 holdings, seven asset classes in the allocation chart. This is not a mockup — the SwiftUI code that powers this view is the same code running in the POC.
- Real-time reactive updates are worth emphasizing. When the model generates an updated drift analysis or risk score, the `@Observable` view model updates and SwiftUI re-renders automatically — no polling, no manual refresh. The intelligence layer integrates directly into the reactive UI system.
- The quality bar matters strategically. If you are telling customers that AI-powered financial intelligence lives on their device, the interface must feel like a premium financial product, not a developer prototype. This demonstrates that the technology and the design quality can coexist.
- The allocation chart, holdings table, and performance card are all driven by real data structures in the Swift package. Nothing in this interface is hardcoded for the presentation.

**Key stat or story to tell verbally:**
"Native iOS apps have a measurable retention advantage over React Native and web-based mobile experiences. When you combine native performance with AI intelligence that operates without latency spikes or connectivity requirements, you have an engagement story that is difficult for a competitor building on web technology to replicate."

**Transition cue:**
"Behind this dashboard are three intelligence features. Let me walk through the first: real-time portfolio drift detection."

**Flagged questions:**
- *"Can this scale to real portfolio sizes — hundreds of holdings, multiple accounts?"*
  Suggested answer: The current POC processes 12 to 17 holdings within the 4,096 token context window. For larger portfolios, a chunking and aggregation layer handles analysis in segments — the orchestration logic, not the model capability, is the engineering challenge. Phase 4 of the roadmap addresses exactly this with smart routing that breaks large portfolios into analysis segments.
- *"What about accessibility and internationalization?"*
  Suggested answer: SwiftUI has best-in-class accessibility support built in — VoiceOver, Dynamic Type, and high-contrast modes are available by default. Internationalization for currency formatting and number display is handled by standard Swift formatters. These are production concerns that the POC scaffolds but does not fully implement — appropriate for a phase-based buildout.

---

## Slide 7 — Portfolio Drift Detection

**Talking points:**
- The model analyzes 12 holdings against target allocations and classifies each one in real-time, streaming the output as it reasons. You can watch the indicators appear as the model works through the portfolio. This is not a batch result — it is live structured generation.
- The adapter learns the plus-or-minus one percent tolerance boundary that the base model misses. This is the canonical example of domain adaptation: the base model is a general-purpose language model that has no concept of a rebalancing tolerance band. The adapter encodes exactly that institutional rule.
- The comparison panel is the clearest demonstration of adapter value. Same 12-holding prompt, same base model, different adapter. The adapter-tuned version correctly marks MSFT at minus 0.9% as ON TARGET. The base model marks it as UNDER-ALLOCATED. That classification error would generate a spurious trade recommendation. The adapter eliminates it.
- The rebalancing actions panel goes beyond classification — it recommends specific trades with tax treatment awareness. AAPL has been held 8 months, so selling triggers short-term capital gains treatment. That context is encoded in the adapter training data and surfaces in the recommendation.

**Key stat or story to tell verbally:**
"Every spurious rebalancing trade has a cost: transaction fees, potential tax event, and advisor time to explain to the client why the recommendation changed since last quarter. If your system generates 3% false positive rate on drift classifications across a large book of business, you are creating operational noise that erodes trust. The adapter reduces that false positive rate on boundary cases by training the model on the specific decision rules your firm uses."

**Transition cue:**
"Drift detection is a classification task — the model applies rules to structured data. The earnings signal feature shows a different capability: extracting structured intelligence from unstructured text."

**Flagged questions:**
- *"Our rebalancing logic is more complex than a tolerance band. Can the adapter handle that?"*
  Suggested answer: Adapters are trained on examples that encode your specific rules. If your firm uses a tiered tolerance system — tighter bands for taxable accounts, wider for tax-deferred — you write training examples that reflect that. The adapter learns your institutional logic from the examples, not from an explicit rule specification. The richer and more representative your training data, the more nuanced the behavior.
- *"How does this handle real-time market prices? The allocations change as prices move."*
  Suggested answer: The model receives current market values as input — the app fetches prices and computes current allocation percentages before constructing the prompt. The model's job is classification and recommendation, not price calculation. The integration point between your market data feed and the model input is an application layer concern, not a model constraint.

---

## Slide 8 — Earnings Signal Extraction

**Talking points:**
- Live SEC EDGAR 8-K data, processed on-device. Your research queries — which tickers you are watching, when you are pulling filings, what you are looking for — never leave the device. In a world where information advantage matters, protecting your research signals is a competitive concern, not just a compliance one.
- The output is structured extraction, not summarization. The model produces a typed Swift struct: EPS beat or miss with the magnitude, revenue variance, guidance direction, and management tone classified as bullish, neutral, or bearish. This is the difference between a chatbot that writes a paragraph about earnings and an intelligence layer that feeds structured data into downstream systems.
- The Notable Signals section captures qualitative inflection points — data center revenue up 427% year over year, guidance raised for the third consecutive quarter — that require reading the full transcript to surface. The model compresses a 45-minute earnings call review into a 3-second on-device inference.
- The research confidentiality angle is worth dwelling on. Sell-side analysts and portfolio managers have genuine concerns about their query patterns being visible to external APIs. When you submit earnings analysis queries to a cloud model, the provider can see which companies you are researching and when. On-device inference eliminates that exposure entirely.

**Key stat or story to tell verbally:**
"A portfolio manager at a mid-sized hedge fund described their concern this way: 'We never query a cloud AI about a position we're about to take. The risk isn't the answer — it's the question.' On-device inference removes that concern structurally. The question never travels."

**Transition cue:**
"Earnings analysis protects your research signals. The next feature protects something even more sensitive — the full picture of what a client owns."

**Flagged questions:**
- *"Couldn't we just process SEC filings in a cloud batch job? Why does this need to be on-device?"*
  Suggested answer: For publicly available filings, cloud batch processing is reasonable. The on-device value is in two scenarios: real-time analysis at the moment of publication — before your cloud job runs — and in analysis that combines public filings with private portfolio data, such as identifying how a specific earnings result affects a specific client's concentrated position. That combination query touches private data and cannot go to a cloud model.
- *"How does the model handle earnings calls in languages other than English?"*
  Suggested answer: The base Foundation Models model has multilingual capability, but the adapter was trained on English-language SEC filings. For non-English earnings materials, the extraction quality would depend on the base model's multilingual performance without domain adaptation. It is a solvable problem with multilingual training data — it is a scope decision, not a technical ceiling.

---

## Slide 9 — Risk Assessment

**Talking points:**
- Six-factor risk scoring — concentration, volatility, liquidity, sector exposure, geographic exposure, and maximum drawdown risk — entirely on-device. The full portfolio is the input; the structured risk report is the output. No portion of a client's holdings is transmitted to any external system.
- Privacy by architecture has a specific legal and compliance meaning here. Data residency regulations in multiple jurisdictions require that certain categories of financial data be processed within specific geographic boundaries. When you process on the device the client holds, you have the strongest possible data residency guarantee — the data never moved.
- The mitigation priority tiers — IMMEDIATE, SHORT-TERM, LONG-TERM — are the output that has operational value beyond the score itself. An advisor receiving a risk report with a specific list of prioritized actions can have a productive client conversation without needing to interpret a raw score.
- The model reasons before it scores. The `@Generable` output type puts the explanation fields before the score field — this is not cosmetic. Structured output generation is sequential, so forcing the model to articulate its reasoning before assigning a number produces more calibrated scores. This is a subtle but important API pattern.

**Key stat or story to tell verbally:**
"A wealth management firm serves clients with net worth above $10 million. Full portfolio exposure for those clients — every holding, every concentration, every illiquid alternative investment — is among the most sensitive data they handle. Sending that to a cloud API for risk scoring is a governance conversation that slows every implementation cycle. Removing the server call removes the conversation."

**Transition cue:**
"We have seen three features, each demonstrating a different capability. The foundation underneath all of them is the same: domain-specific LoRA adapters. Let me explain how those are created — because the adapter is where your proprietary intelligence lives."

**Flagged questions:**
- *"How does the model handle alternative investments — private equity, hedge funds — that do not have daily pricing?"*
  Suggested answer: The current POC handles liquid securities with market prices. Illiquid alternatives require a valuation estimate as input — the model accepts whatever value you provide for the concentration and exposure calculations. The risk scoring logic is agnostic to liquidity source; the liquidity factor score specifically captures whether positions are liquid. This is an extension point for production implementation.
- *"What about regulatory capital models — Basel III risk weights, for example?"*
  Suggested answer: The current adapter encodes a retail portfolio risk framework, not a regulatory capital framework. Regulatory capital calculations have specific formula requirements that the model approximates rather than computes exactly. The appropriate architecture is to use the model for qualitative risk assessment and explanation, and a deterministic calculation engine for regulatory capital numbers that require mathematical precision.

---

## Slide 10 — The Domain Moat

**Talking points:**
- LoRA adapters are approximately 160 megabytes of proprietary domain intelligence. The base model is the OS — it belongs to Apple, it runs on every Apple device, and it is available to every developer. The adapter is yours. It encodes the decision rules, the domain vocabulary, the calibration choices, and the institutional knowledge that your firm has accumulated.
- The four-step training pipeline is: curate domain-specific conversations, train the adapter using Apple's Python toolkit, validate against the held-out evaluation set, and distribute via Background Assets. Each step is documented, repeatable, and improvable. The pipeline is infrastructure, not a one-time project.
- The key strategic insight is that foundation models are commoditizing. The base capability — language understanding, structured generation, tool calling — will be available from multiple vendors at near-zero marginal cost. The differentiator is domain-specific adaptation built on proprietary data. Your training data is your moat.
- Building the data flywheel now matters. Analyst feedback on model outputs, advisor corrections, client interaction patterns — each of these is a training signal. The institutions that build systematic feedback loops today will have dramatically better adapters in 24 months than competitors who start then.

**Key stat or story to tell verbally:**
"At LoRA rank 32, the adapter modifies approximately 66.6 million parameters out of the model's 3.18 billion total — roughly 2% of the weights. Those 2% encode the difference between a general-purpose language model and a model that understands your rebalancing tolerance rules, your risk factor definitions, and your earnings signal taxonomy. Two percent of the weights, 100% of the domain specificity."

**Transition cue:**
"The adapter training pipeline is the foundation. Now let me show you the use cases that are ready to pilot based on what we have built — applications with clear business value and measurable ROI."

**Flagged questions:**
- *"What prevents a competitor from training the same adapter on the same data?"*
  Suggested answer: Two things. First, the training data itself — if your data is proprietary, derived from advisor decisions, client interactions, or internal risk models, a competitor cannot replicate it. Second, the calibration feedback loop — an adapter trained on six months of advisor correction data is significantly more accurate than one trained on publicly available examples. The moat is time-in-market compounding on proprietary signal, not a technical lock.
- *"How often do adapters need to be retrained as market conditions change?"*
  Suggested answer: The adapter encodes decision logic and domain vocabulary, not market values. It does not need to be retrained because interest rates changed. It would need updating if your rebalancing policy changed, if you added new asset classes to your framework, or if evaluation data showed systematic drift in classification accuracy. A quarterly evaluation cycle with incremental retraining is a reasonable production posture.

---

## Slide 11 — Near-Term Wins

**Talking points:**
- Fraud interruption is the highest-ROI pilot because the baseline is measurable and the latency improvement is direct. Current cloud-routed fraud scoring adds 150 to 400 milliseconds per transaction. On-device scoring completes in under 20 milliseconds. The delta is fraud that completes in the latency gap — a quantifiable loss figure that gives the pilot a clear success metric.
- The private financial copilot is the strongest differentiation story. A conversational intelligence layer that helps customers understand their spending, set goals, and plan for events — with no query ever leaving the device — is a trust story that cloud-based financial chatbots cannot tell. Early engagement data from fintech apps with AI assistants shows measurably higher daily active usage.
- In-the-moment nudges apply on-device inference to behavioral economics. When a customer opens the app 20 minutes before a large purchase, the model can surface relevant context — current balance, upcoming recurring charges, savings goal proximity — without the nudge being triggered by a server response. The latency difference between a 400ms cloud response and a 15ms on-device response is the difference between a nudge that appears before the decision and one that appears after.
- Document intelligence has the clearest operational friction story. Statement analysis, tax document summarization, mortgage document extraction — these are tasks that today require either manual review or cloud API calls. On-device processing eliminates both the privacy concern and the per-call API cost for high-volume document workflows.

**Key stat or story to tell verbally:**
"A regional bank measured the cost of each call to their cloud AI document processing vendor at $0.003 per page. At 2 million pages per month, that is $6,000 monthly in variable AI cost. On-device processing shifts that cost to a one-time adapter training investment. At scale, the operational math changes significantly."

**Transition cue:**
"These four pilots are grounded in current technology. But the next two years will introduce capabilities that open a fundamentally different frontier. Let me show you what is coming."

**Flagged questions:**
- *"What is the realistic timeline to pilot fraud interruption?"*
  Suggested answer: With existing transaction data for training, the adapter training phase is four to six weeks. Integration with the existing transaction authorization path is an engineering project estimated at six to ten weeks depending on existing infrastructure. A realistic pilot timeline with controlled transaction volume is three to four months from start to first results.
- *"How do we measure ROI on the private copilot feature?"*
  Suggested answer: Three measurable outcomes: daily active usage rate versus control group with cloud-based assistant, customer support call deflection rate for questions the copilot answers, and NPS differential between users who engage with the copilot regularly and those who do not. Each has precedent from existing financial app A/B test literature.

---

## Slide 12 — The Next Frontier

**Talking points:**
- Vision language models bring a camera to every financial interaction. When the model can see what is on the screen, fraud scene reconstruction changes entirely — a device that can analyze a suspicious payment screen, a phishing attempt, or an unusual transaction confirmation in real time, before the customer acts on it.
- Voice intelligence for banking is not a new idea, but it is a new capability. Current voice banking is command parsing. What becomes possible with an on-device voice intelligence layer is a full financial concierge — capable of answering contextual questions, reasoning about account state, and handling multi-step transactions conversationally, all without the privacy exposure of a cloud voice service.
- Screen-native financial analysis means the model understands what is displayed, not just what is stored in a database. A customer looking at a brokerage statement from another institution, a trading app, or a tax document can get real-time analysis from their bank's intelligence layer without the bank ever receiving the document.
- This slide is intentionally aspirational. The purpose is to establish that today's investment in on-device intelligence infrastructure is compounding — the adapter training pipeline, the domain data, the integration patterns — all of these carry forward as multimodal capabilities arrive.

**Key stat or story to tell verbally:**
"In 2023, voice-based financial fraud cost consumers an estimated $1.8 billion in the United States alone. The common thread across schemes was a human in the loop who could not distinguish an authentic call from a fraudulent one. A voice intelligence layer running on the customer's device — analyzing call patterns, flagging anomalies, and providing real-time context — addresses that gap at the point of attack."

**Transition cue:**
"The vision is inspiring. The business case needs to be concrete. Let me ground each of these frontiers in a specific value proposition and measurable outcome."

**Flagged questions:**
- *"Is Apple's Foundation Models framework going to support vision and voice?"*
  Suggested answer: Apple has not publicly committed to a multimodal expansion of the Foundation Models API as of the current beta. The trajectory of the platform — Apple's investment in Vision Pro, the on-device image processing capabilities in Core ML, and the obvious strategic interest in multimodal AI — suggests this direction. The prudent posture is to build domain expertise and data infrastructure now, positioned to integrate multimodal capabilities when the framework supports them.
- *"Isn't voice banking a solved problem? We already have phone IVR."*
  Suggested answer: IVR is command parsing with a decision tree. Voice intelligence is conversational reasoning with context. The difference is the ability to handle questions like "Should I move money out of my savings to cover this check that is pending?" which requires understanding account state, transaction history, and financial context. That is not an IVR capability.

---

## Slide 13 — The Business Case

**Talking points:**
- Vision language models applied to fraud detection have a direct loss-reduction story. Quantify baseline fraud loss in the product categories the pilot would cover, apply a conservative detection improvement rate — call it 15 to 25% lift on visual fraud scene recognition — and the dollar figure drives the business case. The pilot does not need to be perfect; it needs to improve the baseline measurably.
- The voice co-pilot ROI is driven by error reduction and reversal cost. Voice banking errors — wrong amount, wrong account, misheard payee — generate manual reversal workflows that cost $15 to $40 per incident in operational labor. A co-pilot that confirms transaction intent before execution, at the speed of conversation, measurably reduces that error rate.
- The private copilot engagement story connects to lifetime value. Digital banking customers who use AI-assisted features in top fintech apps have higher product attachment rates — more products per customer, lower churn. The copilot is not just a feature; it is a retention mechanism dressed as a service.
- Each business case deserves its own one-page analysis with baseline, improvement assumption, and sensitivity range. Executives should not have to take the ROI on faith — the pilot design should include the measurement framework from day one.

**Key stat or story to tell verbally:**
"Card issuers with real-time transaction monitoring that includes device-side signals — not just network-side — see fraud detection rates 18 to 23% higher than network-only approaches, according to published industry benchmarks. The marginal signal that on-device intelligence adds is behavioral and contextual: is this transaction consistent with how this customer normally uses this card, in this location, at this time of day? That signal is richer on the device than it is at the network layer."

**Transition cue:**
"We have covered the near-term and the frontier. Let me push further out — the speculative horizon that defines what we are actually building toward."

**Flagged questions:**
- *"How do we account for model errors in the business case? What is the liability?"*
  Suggested answer: On-device AI for financial decisions is best positioned as a decision-support layer, not an autonomous decision engine. The model surfaces information, flags anomalies, and presents recommendations — a human or a deterministic rule engine makes the final authorization. That architecture limits liability while delivering most of the value. As accuracy data accumulates from the pilot, the automation threshold can be raised incrementally with evidence.
- *"Can you show us the specific numbers for our institution?"*
  Suggested answer: The figures here are drawn from industry benchmarks. Calibrating to your specific transaction volumes, fraud rates, support costs, and customer base requires your data. The pilot design I will propose in the last slide includes a baselining phase specifically to generate your institution-specific ROI model.

---

## Slide 14 — The Speculative Horizon

**Talking points:**
- The ambient financial guardian is the 2030 vision for always-on, context-aware financial protection. A model that understands your financial life — income patterns, spending context, relationship to money — running continuously on the device, surfacing interventions at the right moment without being asked. Not a notification, not an alert — a presence.
- The branchless relationship banker completes the transition from the branch as the primary relationship channel. Today the branch is the fallback for complex needs — mortgage advice, estate planning, business banking. An on-device intelligence layer that can handle the complexity of those conversations, backed by a human escalation path for decisions that require it, makes the device the branch.
- The emotion-aware service agent acknowledges that financial stress is real and that the moment a customer calls about a missed payment or an overdraft is a high-stakes service interaction. A model that can read tone, pace, and context — without storing or transmitting that sensitive signal — and route to the right response in real time is a fundamentally different customer experience than an IVR tree.
- These are not promises — they are strategic bets. The purpose of naming them is to calibrate the infrastructure investment. Building toward these visions requires starting with the right architectural foundation today.

**Key stat or story to tell verbally:**
"Financial anxiety is the most common form of anxiety in the United States, cited by over 70% of adults in recurring surveys. The bank that successfully positions itself as a financial guardian rather than a transaction processor has a differentiated relationship with customers that no fintech can replicate — because the trust required for that relationship is built over decades, not months."

**Transition cue:**
"The horizon is bold. The path to get there requires smart architectural choices about where to run intelligence — and the honest answer is that the edge handles some things better than the cloud, and the cloud handles some things better than the edge. Let me show you how to route between them."

**Flagged questions:**
- *"Isn't this too far out to be actionable for our planning cycle?"*
  Suggested answer: The 2030 visions inform the 2026 architecture decisions. If the ambient financial guardian is a destination, then the data infrastructure — on-device model integration, adapter training pipeline, behavioral signal capture — needs to be built now. The strategic value is not in predicting the future exactly but in making today's investments compound toward it rather than away from it.
- *"What is the regulatory path for emotion-aware AI in banking?"*
  Suggested answer: Regulatory clarity on AI in financial services is evolving rapidly — the EU AI Act, the CFPB's guidance on AI in lending, and OCC bulletins on model risk management all touch this space. The emotion-aware service agent is several years from a clear regulatory path. The near-term work is building the infrastructure and demonstrating accuracy in lower-stakes contexts, so that the regulatory conversation can be grounded in real-world evidence.

---

## Slide 15 — Smart Routing

**Talking points:**
- The hybrid architecture is the production answer. Apple on-device for instant, private consumer UX — fraud interruption, portfolio monitoring, earnings analysis at the moment of relevance. Open models running locally on enterprise hardware for long-context analysis — full earnings call transcripts, multi-document due diligence, regulatory filings. Cloud frontier models for tasks that require deep reasoning, world knowledge, or context lengths beyond what the device supports.
- Apple's gaps are real and worth naming directly. The 4,096 token context window cannot hold a full earnings call transcript. The guardrails on financial risk language require careful prompt engineering. There is no multimodal support yet. The adapter format is not portable to Android. A production architecture acknowledges these constraints and routes around them rather than pretending they do not exist.
- The routing logic should be transparent to the user. From their perspective, the intelligence layer responds. Whether the inference ran on-device, on a local server, or in the cloud is an infrastructure detail that the application manages. The user-facing guarantee is that sensitive personal financial data always processes on-device; only anonymized or public data reaches external models.
- Smart routing also has a cost dimension. On-device inference is free per call after the training investment. Cloud inference has a variable cost per call. A well-designed routing layer pushes high-volume, sensitive, latency-sensitive queries to the device and reserves cloud capacity for tasks that genuinely require it.

**Key stat or story to tell verbally:**
"A mortgage servicing platform evaluated three architectures: cloud-only, on-device-only, and hybrid routing. Cloud-only failed data residency requirements for European customers. On-device-only could not handle the 40-page mortgage document analysis without chunking overhead that degraded accuracy. Hybrid routing — device for customer data queries, local model for document analysis, cloud for complex multi-document reasoning — passed every constraint. The routing layer was 200 lines of Swift."

**Transition cue:**
"The architecture is clear. Now let me show you the timeline — what to pilot now, what to build next, and what to plan for."

**Flagged questions:**
- *"How do we decide at runtime which model to use?"*
  Suggested answer: The routing decision is based on three factors: data sensitivity, context length required, and connectivity state. If the query touches personal account data, route to device. If the query requires more than 3,000 tokens of input, route to local or cloud model with long context. If the device is offline, route to device unconditionally. These three rules handle the vast majority of financial application query patterns. Edge cases get escalated to the cloud fallback.
- *"What is the integration cost of maintaining two or three model endpoints?"*
  Suggested answer: The abstraction layer is a protocol in Swift — one interface, multiple implementations. The routing logic is a function that examines query metadata and selects the implementation. Adding a new model endpoint is adding a new conforming type. Teams that build this abstraction in the pilot phase carry it forward to production without rearchitecting. The upfront cost is days, not weeks.

---

## Slide 16 — The Roadmap

**Talking points:**
- The timeline has three phases: Now to 2027 is the pilot phase — build the adapters, deploy the first features, measure the ROI, establish the data flywheel. 2027 to 2028 is the multimodal phase — as vision and voice capabilities arrive in the platform frameworks, extend the intelligence layer into new modalities. 2029 to 2030 is the ambient phase — the always-on guardian and relationship banking visions become technically achievable.
- Three strategic decisions need to be made now because they have long lead times. The platform bet — which devices and operating systems you optimize for first — determines your adapter format, your distribution mechanism, and your developer capability requirements. The data strategy — how you capture, label, and compound training signal — determines your adapter quality ceiling. The team investment — ML engineers, domain data specialists, platform engineers — determines your velocity.
- The roadmap is not a commitment; it is a framework for sequencing decisions. The pilot phase generates evidence that informs the multimodal and ambient phase investments. You do not need to commit to 2030 today — you need to make the 2026 pilot decisions that keep 2030 accessible.
- The window to differentiate is measured in years, not decades. The mobile banking transition between 2008 and 2016 created a durable competitive hierarchy that has been difficult to invert since. The institutions that invested early in mobile-native experiences built advantages that persisted. The edge AI transition has similar dynamics.

**Key stat or story to tell verbally:**
"In 2010, three years after the iPhone launched, roughly half of large US banks still did not have a native iOS app. By 2014, mobile banking was table stakes — not a differentiator, a requirement. The institutions that treated mobile as a strategic priority in 2010 had four years of operational learning before the laggards were forced to catch up. We are at the 2010 equivalent moment for on-device AI."

**Transition cue:**
"The roadmap tells you where we are going. The call to action tells you where to start. Let me give you three specific pilots for this quarter."

**Flagged questions:**
- *"What team and budget size are you assuming for this roadmap?"*
  Suggested answer: The pilot phase is scoped for a team of two to four engineers — one iOS platform engineer, one ML or data engineer, one domain specialist — working over 12 to 16 weeks per pilot. The primary budget item is engineering time; cloud and infrastructure costs for the pilot phase are minimal because on-device inference has no per-call variable cost. A realistic pilot budget is $300,000 to $600,000 fully loaded for the first feature, scaling down as the team builds institutional knowledge.
- *"How does this interact with our existing AI governance and model risk management framework?"*
  Suggested answer: On-device inference simplifies some model risk management questions — there is no external vendor API to assess, no data transfer to audit, and the model is a system framework with Apple as the responsible party for the base capability. Your model risk obligations focus on the adapter training data, the output validation, and the decision-support boundaries you set. Documenting the training data provenance and the human oversight workflow for adapter-influenced decisions is the core governance requirement.

---

## Slide 17 — Call to Action

**Talking points:**
- Three pilots this quarter, sequenced by ROI and differentiation value. Fraud interruption first because it has the clearest baseline, the most direct loss-reduction story, and the most straightforward success metric. Private copilot second because it has the strongest differentiation story — no cloud competitor can match the structural privacy guarantee. Document intelligence third because it has the most immediate operational friction and the most quantifiable cost reduction.
- The infrastructure is ready. Apple Silicon devices are in customers' pockets. The Foundation Models framework ships with iOS 26 this year. The adapter training pipeline is documented and repeatable. The POC running on-device today demonstrates the complete production path. The technology risk is lower than it has ever been.
- The domain expertise is yours. No vendor, no platform provider, and no competitor has the institutional knowledge of your customers' financial behavior, your risk framework, your compliance requirements, and your advisor workflows that you have accumulated. That knowledge, encoded in training data, is the adapter — and it is your moat.
- The window to differentiate is now. Not because the technology will disappear — it will not — but because the first-mover advantage in AI-native banking features is durable. Customers who discover genuinely useful on-device financial intelligence in your app will not go looking for it elsewhere.

**Key stat or story to tell verbally:**
"The three pilots I am proposing would run concurrently over 12 to 16 weeks. At the end of that period, you will have real usage data, a measured ROI baseline, and an adapter training pipeline that is an institutional asset. The alternative — waiting for the technology to mature further, for the competitive landscape to clarify, for the regulatory framework to stabilize — means making that investment after competitors have already captured the learning curve advantage. The infrastructure is ready. The domain expertise is yours. The window to differentiate is now."

**Transition cue:**
This is the final slide — open for Q&A. "I will pause here and take questions on any part of the architecture, the training pipeline, the business case, or the pilot design."

**Flagged questions:**
- *"What is the first step if we want to move forward?"*
  Suggested answer: Three parallel tracks for the next 30 days. First, a data audit — identify what existing labeled data you have that could seed adapter training for each pilot use case. Second, a platform assessment — determine which of your customer-facing apps are iOS-native and which teams have Swift and SwiftUI capability. Third, a governance scoping session — understand what model risk management documentation is required for on-device AI at your institution before the pilot starts. Those three inputs define the pilot kickoff plan.
- *"Why should we do this with you rather than a major AI vendor?"*
  Suggested answer: The major AI vendors — OpenAI, Anthropic, Google, Microsoft — offer cloud-based APIs that are powerful but structurally incompatible with the privacy guarantees that make on-device intelligence valuable for financial services. They do not train domain-specific adapters for Apple's on-device framework. The on-device capability is a platform capability, not a vendor capability. What I am proposing is building your proprietary domain adapter on top of Apple's platform — an asset your institution owns, not a subscription to someone else's model.

---

*Total slide count: 17 | Recommended pace: 2 minutes per slide | Builds to 34 minutes + 10 minutes Q&A*
