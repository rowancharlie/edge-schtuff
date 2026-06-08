import Foundation
import FoundationModels

// MARK: - Risk Assessment Session (Phase 3)

/// Manages on-device portfolio risk assessment using Foundation Models.
/// All analysis happens on-device — sensitive financial data never leaves the device.
@MainActor
@Observable
public final class RiskAssessmentSession {
    public private(set) var isAnalyzing = false
    public private(set) var lastReport: RiskAssessmentReport?
    public private(set) var partialReport: RiskAssessmentReport.PartiallyGenerated?
    public var errorMessage: String?

    nonisolated public static let instructions = """
    You are an on-device portfolio risk analyst. All analysis is performed privately \
    on the user's device — no data is transmitted externally. Your role is to:

    1. Use the fetchPortfolioRiskData tool to get portfolio holdings with risk metrics
    2. Assess concentration risk (single-stock and sector overweights)
    3. Evaluate volatility risk (high-beta and high-volatility holdings)
    4. Check correlation risk (correlated holdings amplifying drawdowns)
    5. Review sector exposure (over/underweight relative to benchmarks)
    6. Assess liquidity and diversification (international exposure, asset classes)

    Rules:
    - Always provide reasoning BEFORE assigning a score or classification
    - Score each risk factor 1-10 (1=minimal risk, 10=extreme risk)
    - Classify risk levels: low (1-3), moderate (4-5), high (6-7), critical (8-10)
    - Consider both individual position risk and portfolio-level systemic risk
    - Factor in correlation between holdings when assessing concentration
    - Compare sector weights to a balanced benchmark (~25% tech for S&P 500)
    - Suggest specific, actionable mitigations prioritized by urgency
    - Be direct about risks — do not sugarcoat critical findings
    """

    public init() {}

    /// Check if the on-device model is available.
    public var isModelAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Load a pre-built sample report for demonstration purposes.
    /// - Parameter quality: "base" for a weaker baseline, "adapter" for a stronger result.
    public func loadSampleReport(quality: String) {
        lastReport = quality == "adapter"
            ? Self.sampleAdapterReport()
            : Self.sampleBaseReport()
        partialReport = nil
        errorMessage = nil
        isAnalyzing = false
    }

    /// Reset the session state.
    public func reset() {
        lastReport = nil
        partialReport = nil
        errorMessage = nil
    }

    /// Run portfolio risk assessment with streaming updates.
    public func assessRisk(model: SystemLanguageModel? = nil) async {
        guard isModelAvailable else {
            errorMessage = "Apple Intelligence is not available on this device."
            return
        }

        isAnalyzing = true
        errorMessage = nil
        partialReport = nil
        lastReport = nil

        do {
            let session: LanguageModelSession
            if let model {
                session = LanguageModelSession(
                    model: model,
                    tools: [FetchPortfolioRiskDataTool()],
                    instructions: Self.instructions
                )
            } else {
                session = LanguageModelSession(
                    tools: [FetchPortfolioRiskDataTool()],
                    instructions: Self.instructions
                )
            }

            let prompt = "Perform a comprehensive risk assessment of my portfolio. Fetch the portfolio risk data, then analyze concentration risk, sector exposure, volatility risk, correlation risk, and diversification. Provide an overall risk score and prioritized mitigation recommendations."

            let stream = session.streamResponse(
                to: prompt,
                generating: RiskAssessmentReport.self
            )

            for try await partial in stream {
                partialReport = partial.content
            }

            if let final_ = partialReport {
                lastReport = RiskAssessmentReport(
                    summary: final_.summary ?? "",
                    factors: final_.factors?.compactMap { partial in
                        guard let name = partial.name,
                              let reasoning = partial.reasoning,
                              let score = partial.score,
                              let level = partial.level else { return nil }
                        return RiskFactor(
                            name: name,
                            reasoning: reasoning,
                            score: score,
                            level: level
                        )
                    } ?? [],
                    overallReasoning: final_.overallReasoning ?? "",
                    overallScore: final_.overallScore ?? 5,
                    overallLevel: final_.overallLevel ?? "moderate",
                    mitigations: final_.mitigations?.compactMap { partial in
                        guard let reasoning = partial.reasoning,
                              let priority = partial.priority,
                              let action = partial.action,
                              let impact = partial.expectedImpact else { return nil }
                        return RiskMitigation(
                            reasoning: reasoning,
                            priority: priority,
                            action: action,
                            expectedImpact: impact
                        )
                    } ?? []
                )
            }
        } catch {
            errorMessage = "Risk assessment failed: \(error.localizedDescription)"
        }

        partialReport = nil
        isAnalyzing = false
    }

    // MARK: - Sample Reports

    /// A weaker result simulating what the base model produces.
    private static func sampleBaseReport() -> RiskAssessmentReport {
        RiskAssessmentReport(
            summary: "The portfolio contains stocks and ETFs across several sectors. Some positions are larger than others. Overall risk appears moderate.",
            factors: [
                RiskFactor(name: "Concentration Risk", reasoning: "The portfolio has multiple holdings with varying weights.", score: 5, level: "moderate"),
                RiskFactor(name: "Sector Exposure", reasoning: "Technology stocks make up a portion of the portfolio.", score: 5, level: "moderate"),
                RiskFactor(name: "Volatility Risk", reasoning: "Some holdings have higher volatility than others.", score: 5, level: "moderate"),
                RiskFactor(name: "Diversification", reasoning: "The portfolio includes stocks and bonds.", score: 4, level: "moderate"),
            ],
            overallReasoning: "The portfolio has a mix of assets. Risk level appears moderate.",
            overallScore: 5,
            overallLevel: "moderate",
            mitigations: [
                RiskMitigation(reasoning: "Consider rebalancing periodically.", priority: "long-term", action: "Review portfolio allocations", expectedImpact: "moderate"),
                RiskMitigation(reasoning: "Diversification could be improved.", priority: "long-term", action: "Add more diversified holdings", expectedImpact: "moderate"),
            ]
        )
    }

    /// A stronger, more precise result simulating trained adapter output.
    private static func sampleAdapterReport() -> RiskAssessmentReport {
        RiskAssessmentReport(
            summary: "This portfolio carries elevated risk driven by heavy technology concentration (40.4% direct + 5.6% QQQ overlap = ~46% effective tech exposure) and significant single-stock concentration in AAPL (14.2%) and NVDA (11.8%). The top 2 holdings represent 26% of the portfolio, with high correlation (0.72) amplifying drawdown risk.",
            factors: [
                RiskFactor(
                    name: "Concentration Risk",
                    reasoning: "The top 2 holdings (AAPL 14.2%, NVDA 11.8%) represent 26% of the portfolio. The top 5 holdings account for 49.1%. While no single position exceeds 15%, the combined weight in correlated mega-cap tech creates meaningful idiosyncratic risk — an earnings miss from AAPL alone could impact 14% of portfolio value.",
                    score: 6, level: "high"
                ),
                RiskFactor(
                    name: "Sector Exposure Risk",
                    reasoning: "Technology accounts for 40.4% of direct holdings, plus QQQ adds another ~5.6% tech-heavy exposure, bringing effective tech weight to ~46%. This is nearly double the S&P 500 benchmark weight of ~28%. A tech-sector rotation or regulatory event would disproportionately impact this portfolio.",
                    score: 7, level: "high"
                ),
                RiskFactor(
                    name: "Volatility Risk",
                    reasoning: "NVDA has exceptionally high 30-day volatility of 52.1% and a beta of 1.72 — meaning it amplifies market moves by 72%. The portfolio-weighted beta of 0.95 appears moderate only because bond ETFs (BND, TLT) offset the tech holdings. Removing the 11.4% fixed income, the equity-only beta exceeds 1.15.",
                    score: 6, level: "high"
                ),
                RiskFactor(
                    name: "Correlation Risk",
                    reasoning: "AAPL-MSFT correlation of 0.81, AAPL-NVDA of 0.72, and NVDA-QQQ of 0.89 indicate that the top holdings will move together in a downturn. Apparent diversification across 18 names is undermined by high factor loadings on growth, rate sensitivity, and USD strength.",
                    score: 7, level: "high"
                ),
                RiskFactor(
                    name: "Geographic Diversification",
                    reasoning: "International exposure is only 2.1% (VWO), far below the 15-20% typically recommended for a balanced portfolio. The portfolio is almost entirely dependent on US equity markets, providing no buffer against domestic economic or policy shocks.",
                    score: 6, level: "high"
                ),
                RiskFactor(
                    name: "Fixed Income Allocation",
                    reasoning: "Bond allocation of 11.4% (BND 7.1%, TLT 4.3%) is significantly below the 16% target. The portfolio is underweight in the asset class that provides the most reliable drawdown protection, reducing its ability to weather equity sell-offs.",
                    score: 4, level: "moderate"
                ),
            ],
            overallReasoning: "Synthesizing all factors: the portfolio's 46% effective tech exposure, 26% top-2 concentration, high inter-holding correlations (0.72-0.89), and minimal international diversification (2.1%) create a risk profile that is elevated across multiple dimensions. The fixed income underweight provides insufficient ballast. While individual positions are quality names, the portfolio construction amplifies sector-specific and systematic risk beyond what most long-term strategies should tolerate.",
            overallScore: 6,
            overallLevel: "high",
            mitigations: [
                RiskMitigation(
                    reasoning: "NVDA's 52.1% volatility and 1.72 beta represent the single largest source of portfolio variance. At 11.8% weight, a 20% NVDA drawdown would cost 2.4% at the portfolio level.",
                    priority: "immediate",
                    action: "Trim NVDA from 11.8% to 7% by selling approximately $617K. Redeploy proceeds to BND and VWO to simultaneously reduce volatility and improve diversification.",
                    expectedImpact: "significant"
                ),
                RiskMitigation(
                    reasoning: "The 11.4% bond allocation is 4.6% below the 16% target, leaving the portfolio underprotected against equity drawdowns and rate volatility.",
                    priority: "short-term",
                    action: "Increase BND position from 7.1% to 12% and add 4% in short-duration treasuries (SHY) over the next 30 days. Fund from trimming AAPL and GOOGL by 2% each.",
                    expectedImpact: "significant"
                ),
                RiskMitigation(
                    reasoning: "At 2.1%, international exposure provides virtually no geographic diversification benefit. Most institutional portfolios target 15-20% international.",
                    priority: "short-term",
                    action: "Build VWO position from 2.1% to 6% and add 4% in VXUS (developed markets) over 60 days. Source from reducing QQQ overlap with direct tech holdings.",
                    expectedImpact: "moderate"
                ),
                RiskMitigation(
                    reasoning: "Implementing systematic drift monitoring ensures concentration risk doesn't re-accumulate after rebalancing.",
                    priority: "long-term",
                    action: "Set quarterly rebalancing triggers at ±3% drift from targets. Establish sector caps at 30% for any single sector and 10% for any individual holding.",
                    expectedImpact: "moderate"
                ),
            ]
        )
    }
}
