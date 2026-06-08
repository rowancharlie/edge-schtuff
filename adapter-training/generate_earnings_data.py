#!/usr/bin/env python3
"""
Generate training data for the earnings signal extraction adapter.

Outputs:
  data/earnings-signals/train.jsonl — 200 samples
  data/earnings-signals/eval.jsonl  — 20 samples

Each line is a bare JSON array:
  [system_msg, user_msg, assistant_msg]

The assistant content is a single-line JSON string matching EarningsSignalReport.
"""

import json
import random
from pathlib import Path

random.seed(7)  # reproducible

# ---------------------------------------------------------------------------
# System prompt — identical for every sample
# ---------------------------------------------------------------------------
SYSTEM_PROMPT = (
    "You are an on-device financial analyst specializing in earnings call analysis. "
    "Your role is to:\n\n"
    "1. Use the fetchEarningsTranscript tool to get the earnings call transcript\n"
    "2. Extract key financial figures (revenue, EPS, margins, segment data)\n"
    "3. Determine how each figure compared to expectations (beat/met/missed/not-stated)\n"
    "4. Assess the overall guidance direction (raised/maintained/lowered)\n"
    "5. Identify notable signals (surprises, strategic shifts, risk warnings)\n\n"
    "Rules:\n"
    "- Always provide reasoning BEFORE making a classification\n"
    "- Extract actual numbers as stated in the transcript\n"
    "- Compare to consensus estimates when mentioned\n"
    "- Be specific about context (YoY growth, record highs, etc.)\n"
    "- Sentiment should reflect the overall tone, not just one metric\n"
    "- Limit figures to the most important 5-8 metrics\n"
    "- Limit signals to 3-5 most impactful items"
)

# ---------------------------------------------------------------------------
# User prompt templates (~30+ unique phrasings)
# ---------------------------------------------------------------------------
USER_TEMPLATES = [
    "Analyze the latest earnings call for {ticker}.",
    "What were the key takeaways from {ticker}'s quarterly results?",
    "Break down {ticker}'s most recent earnings report.",
    "Extract the financial highlights from {ticker}'s earnings call.",
    "Give me a signal analysis of {ticker}'s earnings.",
    "Summarize the earnings call for {ticker} and flag any surprises.",
    "What signals came out of {ticker}'s earnings?",
    "Run an earnings analysis on {ticker}'s latest quarter.",
    "Analyze {ticker}'s quarterly earnings and extract key metrics.",
    "What did {ticker} report this quarter? Extract the main signals.",
    "Pull the key financial figures from {ticker}'s earnings call.",
    "What are the most important takeaways from {ticker}'s earnings release?",
    "Examine {ticker}'s latest earnings call for notable signals.",
    "Provide an earnings signal report for {ticker}.",
    "Dig into {ticker}'s most recent quarter and highlight surprises.",
    "What stood out in {ticker}'s earnings call this quarter?",
    "Analyze the earnings transcript for {ticker} and assess sentiment.",
    "Give me an overview of {ticker}'s quarterly performance.",
    "Extract key revenue, EPS, and guidance signals from {ticker}'s call.",
    "What guidance did {ticker} provide and how did results compare to expectations?",
    "Summarize {ticker}'s earnings call highlights for me.",
    "Flag the top signals from {ticker}'s most recent earnings report.",
    "What were {ticker}'s beats or misses this quarter?",
    "Evaluate {ticker}'s earnings results and tell me the overall sentiment.",
    "Break down the financial performance and outlook from {ticker}'s earnings call.",
    "What's the read on {ticker}'s earnings — bullish, bearish, or neutral?",
    "Give me a structured breakdown of {ticker}'s earnings call signals.",
    "Analyze guidance and key figures from {ticker}'s recent earnings.",
    "How did {ticker} do this quarter? Walk me through the numbers.",
    "What were the biggest surprises in {ticker}'s latest earnings call?",
    "Assess the earnings quality and forward guidance for {ticker}.",
    "Extract revenue, margins, and segment data from {ticker}'s earnings transcript.",
]

# ---------------------------------------------------------------------------
# Company universe — 40+ real tickers with realistic revenue ranges (per quarter, $B)
# ---------------------------------------------------------------------------
COMPANIES = {
    # Technology
    "AAPL":  {"sector": "Technology",   "rev_range": (85, 125),  "eps_range": (1.20, 2.20)},
    "MSFT":  {"sector": "Technology",   "rev_range": (55, 75),   "eps_range": (2.50, 3.80)},
    "GOOGL": {"sector": "Technology",   "rev_range": (75, 95),   "eps_range": (1.60, 2.40)},
    "AMZN":  {"sector": "Technology",   "rev_range": (140, 190), "eps_range": (0.80, 1.80)},
    "META":  {"sector": "Technology",   "rev_range": (35, 52),   "eps_range": (4.20, 6.80)},
    "NVDA":  {"sector": "Technology",   "rev_range": (25, 45),   "eps_range": (4.50, 7.50)},
    "CRM":   {"sector": "Technology",   "rev_range": (8.5, 11),  "eps_range": (1.80, 2.60)},
    "ADBE":  {"sector": "Technology",   "rev_range": (4.8, 5.8), "eps_range": (3.80, 4.80)},
    "INTC":  {"sector": "Technology",   "rev_range": (12, 17),   "eps_range": (0.10, 0.60)},
    "AMD":   {"sector": "Technology",   "rev_range": (5.5, 8.5), "eps_range": (0.60, 1.20)},
    "ORCL":  {"sector": "Technology",   "rev_range": (13, 16),   "eps_range": (1.40, 2.00)},
    "CSCO":  {"sector": "Technology",   "rev_range": (13, 16),   "eps_range": (0.80, 1.10)},
    "IBM":   {"sector": "Technology",   "rev_range": (14, 18),   "eps_range": (1.80, 2.60)},
    # Financials
    "JPM":   {"sector": "Financials",   "rev_range": (38, 47),   "eps_range": (3.80, 5.20)},
    "BAC":   {"sector": "Financials",   "rev_range": (24, 30),   "eps_range": (0.70, 1.10)},
    "GS":    {"sector": "Financials",   "rev_range": (11, 16),   "eps_range": (8.50, 14.00)},
    "MS":    {"sector": "Financials",   "rev_range": (14, 18),   "eps_range": (1.80, 2.80)},
    "WFC":   {"sector": "Financials",   "rev_range": (19, 24),   "eps_range": (1.00, 1.60)},
    "V":     {"sector": "Financials",   "rev_range": (8.5, 10),  "eps_range": (2.20, 2.80)},
    "MA":    {"sector": "Financials",   "rev_range": (6.5, 8.0), "eps_range": (3.20, 4.20)},
    "AXP":   {"sector": "Financials",   "rev_range": (15, 18),   "eps_range": (3.20, 4.40)},
    "C":     {"sector": "Financials",   "rev_range": (19, 25),   "eps_range": (1.50, 2.40)},
    # Healthcare
    "JNJ":   {"sector": "Healthcare",   "rev_range": (21, 26),   "eps_range": (2.40, 3.00)},
    "UNH":   {"sector": "Healthcare",   "rev_range": (95, 115),  "eps_range": (6.00, 8.50)},
    "PFE":   {"sector": "Healthcare",   "rev_range": (13, 18),   "eps_range": (0.40, 0.90)},
    "ABBV":  {"sector": "Healthcare",   "rev_range": (13, 16),   "eps_range": (2.80, 3.80)},
    "MRK":   {"sector": "Healthcare",   "rev_range": (14, 18),   "eps_range": (1.80, 2.60)},
    "LLY":   {"sector": "Healthcare",   "rev_range": (9, 14),    "eps_range": (2.40, 4.60)},
    "TMO":   {"sector": "Healthcare",   "rev_range": (10, 13),   "eps_range": (4.50, 6.00)},
    "ABT":   {"sector": "Healthcare",   "rev_range": (9.5, 12),  "eps_range": (1.00, 1.60)},
    # Consumer
    "WMT":   {"sector": "Consumer",     "rev_range": (155, 175), "eps_range": (0.55, 0.80)},
    "COST":  {"sector": "Consumer",     "rev_range": (58, 70),   "eps_range": (3.50, 4.80)},
    "KO":    {"sector": "Consumer",     "rev_range": (10, 13),   "eps_range": (0.65, 0.85)},
    "PEP":   {"sector": "Consumer",     "rev_range": (17, 22),   "eps_range": (1.60, 2.20)},
    "MCD":   {"sector": "Consumer",     "rev_range": (6.5, 8.0), "eps_range": (2.70, 3.60)},
    "NKE":   {"sector": "Consumer",     "rev_range": (11, 14),   "eps_range": (0.70, 1.20)},
    "SBUX":  {"sector": "Consumer",     "rev_range": (8.5, 10),  "eps_range": (0.60, 1.00)},
    "HD":    {"sector": "Consumer",     "rev_range": (36, 44),   "eps_range": (3.50, 5.00)},
    "TGT":   {"sector": "Consumer",     "rev_range": (24, 32),   "eps_range": (1.60, 3.20)},
    "PG":    {"sector": "Consumer",     "rev_range": (19, 23),   "eps_range": (1.50, 2.10)},
    # Energy
    "XOM":   {"sector": "Energy",       "rev_range": (82, 110),  "eps_range": (1.80, 3.20)},
    "CVX":   {"sector": "Energy",       "rev_range": (48, 65),   "eps_range": (2.20, 4.00)},
    "COP":   {"sector": "Energy",       "rev_range": (14, 20),   "eps_range": (1.80, 3.40)},
    "SLB":   {"sector": "Energy",       "rev_range": (8.5, 10),  "eps_range": (0.70, 1.00)},
    # Industrials
    "CAT":   {"sector": "Industrials",  "rev_range": (14, 18),   "eps_range": (4.50, 6.50)},
    "BA":    {"sector": "Industrials",  "rev_range": (17, 23),   "eps_range": (-0.50, 2.50)},
    "GE":    {"sector": "Industrials",  "rev_range": (18, 24),   "eps_range": (0.80, 1.60)},
    "MMM":   {"sector": "Industrials",  "rev_range": (8.0, 10),  "eps_range": (1.80, 2.60)},
    "HON":   {"sector": "Industrials",  "rev_range": (9.5, 12),  "eps_range": (2.20, 2.80)},
    "UPS":   {"sector": "Industrials",  "rev_range": (21, 26),   "eps_range": (1.80, 3.00)},
    "DE":    {"sector": "Industrials",  "rev_range": (13, 18),   "eps_range": (6.50, 10.00)},
    # Telecom
    "T":     {"sector": "Telecom",      "rev_range": (29, 33),   "eps_range": (0.55, 0.75)},
    "VZ":    {"sector": "Telecom",      "rev_range": (33, 37),   "eps_range": (1.05, 1.35)},
    "TMUS":  {"sector": "Telecom",      "rev_range": (19, 23),   "eps_range": (1.80, 2.60)},
}

ALL_TICKERS = list(COMPANIES.keys())

# ---------------------------------------------------------------------------
# Scenario sentiment distribution: ~35% bullish, ~25% neutral, ~25% mixed, ~15% bearish
# "mixed" maps to "neutral" in sentiment field — it just affects which signals we pick
# ---------------------------------------------------------------------------
SENTIMENT_WEIGHTS = ["bullish"] * 35 + ["neutral"] * 25 + ["mixed"] * 25 + ["bearish"] * 15

QUARTERS = ["Q1 2025", "Q2 2025", "Q3 2025", "Q4 2024", "Q1 2026"]
FISCAL_QUARTERS = ["first", "second", "third", "fourth"]

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------

def fmt_b(val: float) -> str:
    """Format a dollar value in billions."""
    return f"${val:.1f} billion"

def fmt_m(val: float) -> str:
    """Format a dollar value in millions."""
    return f"${val:.0f} million"

def fmt_eps(val: float) -> str:
    """Format an EPS value."""
    return f"${val:.2f}"

def pct(val: float) -> str:
    """Format a percentage."""
    sign = "+" if val >= 0 else ""
    return f"{sign}{val:.1f}%"

def rv(lo: float, hi: float, decimals: int = 2) -> float:
    """Random float in [lo, hi]."""
    return round(random.uniform(lo, hi), decimals)

def pick(*items):
    return random.choice(items)

def slightly_above(val: float, pct_range=(0.01, 0.04)) -> float:
    return round(val * (1 + random.uniform(*pct_range)), 2)

def slightly_below(val: float, pct_range=(0.01, 0.04)) -> float:
    return round(val * (1 - random.uniform(*pct_range)), 2)

def yoy(val: float, growth_lo: float, growth_hi: float) -> tuple[float, float]:
    """Return (current, prior_year) with random YoY growth."""
    growth = random.uniform(growth_lo, growth_hi) / 100
    prior = round(val / (1 + growth), 2)
    return val, prior

# ---------------------------------------------------------------------------
# Per-scenario report builders
# ---------------------------------------------------------------------------

def make_report(ticker: str, scenario: str) -> dict:
    """Generate a full EarningsSignalReport dict for a given ticker and scenario."""
    co = COMPANIES[ticker]
    rev_lo, rev_hi = co["rev_range"]
    eps_lo, eps_hi = co["eps_range"]
    quarter = random.choice(QUARTERS)
    fq = random.choice(FISCAL_QUARTERS)
    sector = co["sector"]

    # Base revenue
    rev = rv(rev_lo, rev_hi, 1)

    # Derive EPS
    eps = rv(eps_lo, eps_hi)

    # Operating margin baseline (sector-appropriate)
    margin_map = {
        "Technology": (28, 45), "Financials": (20, 35), "Healthcare": (18, 32),
        "Consumer": (5, 18), "Energy": (10, 22), "Industrials": (12, 22), "Telecom": (15, 25),
    }
    m_lo, m_hi = margin_map.get(sector, (15, 30))
    op_margin = rv(m_lo, m_hi, 1)

    if scenario == "bullish":
        return _bullish_report(ticker, quarter, fq, rev, eps, op_margin, sector)
    elif scenario == "bearish":
        return _bearish_report(ticker, quarter, fq, rev, eps, op_margin, sector)
    elif scenario == "mixed":
        return _mixed_report(ticker, quarter, fq, rev, eps, op_margin, sector)
    else:  # neutral
        return _neutral_report(ticker, quarter, fq, rev, eps, op_margin, sector)


def _bullish_report(ticker, quarter, fq, rev, eps, op_margin, sector) -> dict:
    est_rev = slightly_below(rev, (0.01, 0.035))
    est_eps = slightly_below(eps, (0.02, 0.05))
    rev_yoy = rv(8, 22, 1)
    eps_yoy = rv(12, 35, 1)

    # Sector-specific additional figures
    extra_figures = _extra_figures(ticker, sector, "bullish")

    summary = (
        f"{ticker} delivered a strong {quarter} report, beating revenue estimates by "
        f"{pct((rev-est_rev)/est_rev*100).lstrip('+')} and EPS by "
        f"{pct((eps-est_eps)/est_eps*100).lstrip('+')} . "
        f"Revenue grew {pct(rev_yoy)} year-over-year, reflecting broad-based demand strength. "
        f"Management raised full-year guidance, citing sustained momentum across key segments."
    )

    figures = [
        {
            "metric": "Revenue",
            "reportedValue": fmt_b(rev),
            "context": f"up {pct(rev_yoy)} year-over-year, above consensus of {fmt_b(est_rev)}",
            "vsExpectations": "beat",
        },
        {
            "metric": "EPS (diluted)",
            "reportedValue": fmt_eps(eps),
            "context": f"up {pct(eps_yoy)} year-over-year, beat consensus of {fmt_eps(est_eps)}",
            "vsExpectations": "beat",
        },
        {
            "metric": "Operating Margin",
            "reportedValue": f"{op_margin}%",
            "context": f"expanded {rv(1.5, 3.5, 1)} percentage points year-over-year, record high",
            "vsExpectations": "beat",
        },
    ] + extra_figures

    guidance_dir = "raised"
    g_reasoning = (
        f"Management explicitly raised full-year revenue guidance by approximately "
        f"{rv(2, 5, 1)}%, citing strong pipeline visibility and operational leverage. "
        f"The raised guide was above the high end of prior consensus range, a clear positive signal."
    )

    s_reasoning = (
        f"The combination of top- and bottom-line beats, margin expansion, and a raised guide "
        f"signals strong operational execution. Broad-based demand with no segment weakness "
        f"supports a bullish overall read."
    )

    signals = [
        {
            "reasoning": f"Revenue of {fmt_b(rev)} came in {pct((rev-est_rev)/est_rev*100)} above consensus of {fmt_b(est_rev)}, a meaningful beat that indicates demand is stronger than the street modeled.",
            "category": "positive-surprise",
            "headline": f"{ticker} revenue beats by {pct((rev-est_rev)/est_rev*100)}",
        },
        {
            "reasoning": "Management's decision to raise the full-year guide suggests visibility into sustained demand, not just a one-quarter pull-forward.",
            "category": "guidance-change",
            "headline": "Full-year guidance raised above prior high end",
        },
        {
            "reasoning": f"Operating margins hit {op_margin}%, an expansion driven by operating leverage and cost discipline — positive for future earnings power.",
            "category": "positive-surprise",
            "headline": f"Operating margin expansion to {op_margin}% exceeds expectations",
        },
    ]
    # Optionally add a 4th or 5th signal
    n_extra = random.randint(0, 2)
    signals += random.sample(_extra_signals("bullish", ticker), min(n_extra, len(_extra_signals("bullish", ticker))))
    signals = signals[:5]

    return {
        "ticker": ticker,
        "summary": summary,
        "figures": figures[:8],
        "guidanceReasoning": g_reasoning,
        "guidanceDirection": guidance_dir,
        "sentimentReasoning": s_reasoning,
        "sentiment": "bullish",
        "signals": signals,
    }


def _bearish_report(ticker, quarter, fq, rev, eps, op_margin, sector) -> dict:
    # Miss: reported below estimates
    est_rev = slightly_above(rev, (0.02, 0.05))
    est_eps = slightly_above(eps, (0.03, 0.08))
    rev_yoy = rv(-8, 4, 1)
    eps_yoy = rv(-20, 2, 1)

    extra_figures = _extra_figures(ticker, sector, "bearish")

    summary = (
        f"{ticker} reported a disappointing {quarter}, missing revenue estimates by "
        f"{pct(abs((rev-est_rev)/est_rev*100)).lstrip('+')} and EPS by "
        f"{pct(abs((eps-est_eps)/est_eps*100)).lstrip('+')}. "
        f"Revenue {'declined' if rev_yoy < 0 else 'grew a modest'} {abs(rev_yoy):.1f}% year-over-year "
        f"as demand softened across key segments. "
        f"Management lowered full-year guidance, citing macro headwinds and elevated competition."
    )

    figures = [
        {
            "metric": "Revenue",
            "reportedValue": fmt_b(rev),
            "context": f"{'down' if rev_yoy < 0 else 'up'} {abs(rev_yoy):.1f}% year-over-year, missed consensus of {fmt_b(est_rev)}",
            "vsExpectations": "missed",
        },
        {
            "metric": "EPS (diluted)",
            "reportedValue": fmt_eps(max(eps, 0.01)),
            "context": f"{'down' if eps_yoy < 0 else 'up'} {abs(eps_yoy):.1f}% year-over-year, missed consensus of {fmt_eps(est_eps)}",
            "vsExpectations": "missed",
        },
        {
            "metric": "Operating Margin",
            "reportedValue": f"{max(op_margin - rv(2, 5, 1), 1.0):.1f}%",
            "context": f"compressed {rv(1.5, 4.5, 1)} percentage points year-over-year on higher costs",
            "vsExpectations": "missed",
        },
    ] + extra_figures

    guidance_dir = "lowered"
    g_reasoning = (
        f"Management lowered full-year guidance by approximately {rv(3, 8, 1)}%, "
        f"citing softening demand, higher input costs, and increased competitive pressure. "
        f"The revised guide fell below the low end of prior consensus, amplifying the downside."
    )

    s_reasoning = (
        f"Multiple misses across revenue, EPS, and margins combined with a guide-down "
        f"signal deteriorating business conditions. No single segment demonstrated meaningful "
        f"offset, making the overall read bearish."
    )

    signals = [
        {
            "reasoning": f"Revenue of {fmt_b(rev)} missed consensus by {pct(abs((rev-est_rev)/est_rev*100))}, indicating weaker-than-expected demand that could persist into future quarters.",
            "category": "negative-surprise",
            "headline": f"{ticker} revenue misses by {pct(abs((rev-est_rev)/est_rev*100))}",
        },
        {
            "reasoning": "Guidance reduction signals management's own lowered confidence in near-term demand recovery — a more durable negative than a one-quarter miss.",
            "category": "guidance-change",
            "headline": "Full-year guidance cut below prior consensus low",
        },
        {
            "reasoning": "Margin contraction on top of a revenue miss suggests the company cannot offset volume pressure with cost cuts alone, compressing earnings leverage.",
            "category": "negative-surprise",
            "headline": "Operating margin contracts amid revenue weakness",
        },
    ]
    n_extra = random.randint(0, 2)
    signals += random.sample(_extra_signals("bearish", ticker), min(n_extra, len(_extra_signals("bearish", ticker))))
    signals = signals[:5]

    return {
        "ticker": ticker,
        "summary": summary,
        "figures": figures[:8],
        "guidanceReasoning": g_reasoning,
        "guidanceDirection": guidance_dir,
        "sentimentReasoning": s_reasoning,
        "sentiment": "bearish",
        "signals": signals,
    }


def _neutral_report(ticker, quarter, fq, rev, eps, op_margin, sector) -> dict:
    # In-line: very close to estimates
    est_rev = round(rev * random.uniform(0.998, 1.012), 1)
    est_eps = round(eps * random.uniform(0.995, 1.015), 2)
    rev_yoy = rv(2, 8, 1)
    eps_yoy = rv(2, 10, 1)

    extra_figures = _extra_figures(ticker, sector, "neutral")

    miss_or_meet_rev = "beat" if rev >= est_rev else "met" if abs(rev - est_rev) / est_rev < 0.005 else "missed"
    vs_exp_eps = "beat" if eps >= est_eps else "met" if abs(eps - est_eps) / est_eps < 0.005 else "missed"

    summary = (
        f"{ticker} reported {quarter} results largely in line with expectations, with revenue "
        f"of {fmt_b(rev)} versus consensus of {fmt_b(est_rev)} and EPS of {fmt_eps(eps)} versus "
        f"consensus of {fmt_eps(est_eps)}. Revenue grew {pct(rev_yoy)} year-over-year, reflecting "
        f"steady but unspectacular demand. Management maintained full-year guidance, offering no "
        f"material positive or negative catalyst."
    )

    figures = [
        {
            "metric": "Revenue",
            "reportedValue": fmt_b(rev),
            "context": f"up {pct(rev_yoy)} year-over-year, roughly in line with consensus of {fmt_b(est_rev)}",
            "vsExpectations": miss_or_meet_rev,
        },
        {
            "metric": "EPS (diluted)",
            "reportedValue": fmt_eps(eps),
            "context": f"up {pct(eps_yoy)} year-over-year, in line with consensus of {fmt_eps(est_eps)}",
            "vsExpectations": vs_exp_eps,
        },
        {
            "metric": "Operating Margin",
            "reportedValue": f"{op_margin}%",
            "context": f"{'expanded' if random.random() > 0.5 else 'stable at'} {rv(0.2, 1.0, 1)} percentage points year-over-year",
            "vsExpectations": "met",
        },
    ] + extra_figures

    guidance_dir = "maintained"
    g_reasoning = (
        f"Management reiterated full-year guidance at the midpoint of the prior range, "
        f"citing stable demand trends without incremental visibility into acceleration or deceleration. "
        f"No changes to segment outlooks were communicated."
    )

    s_reasoning = (
        f"Results came in close to consensus across all major metrics without a clear positive "
        f"or negative catalyst. Maintained guidance and steady growth suggest the business is "
        f"executing in line with the plan but not generating upside surprises."
    )

    signals = [
        {
            "reasoning": f"Revenue of {fmt_b(rev)} was within {pct(abs((rev-est_rev)/est_rev*100))} of consensus — a clean in-line print that neither excites nor disappoints.",
            "category": "positive-surprise" if rev >= est_rev else "negative-surprise",
            "headline": f"{ticker} posts in-line revenue of {fmt_b(rev)}",
        },
        {
            "reasoning": "Maintained guidance provides stability but no upside catalyst; the market had already priced in the midpoint, so there is limited re-rating potential.",
            "category": "guidance-change",
            "headline": "Full-year guidance unchanged at prior midpoint",
        },
    ]
    n_extra = random.randint(1, 2)
    signals += random.sample(_extra_signals("neutral", ticker), min(n_extra, len(_extra_signals("neutral", ticker))))
    signals = signals[:5]

    return {
        "ticker": ticker,
        "summary": summary,
        "figures": figures[:8],
        "guidanceReasoning": g_reasoning,
        "guidanceDirection": guidance_dir,
        "sentimentReasoning": s_reasoning,
        "sentiment": "neutral",
        "signals": signals,
    }


def _mixed_report(ticker, quarter, fq, rev, eps, op_margin, sector) -> dict:
    """Beat on one line, miss on another — net neutral sentiment."""
    beat_rev = random.random() > 0.5
    est_rev = slightly_below(rev, (0.01, 0.03)) if beat_rev else slightly_above(rev, (0.01, 0.03))
    est_eps = slightly_above(eps, (0.02, 0.05)) if beat_rev else slightly_below(eps, (0.01, 0.03))
    rev_yoy = rv(3, 12, 1)
    eps_yoy = rv(-5, 8, 1)

    extra_figures = _extra_figures(ticker, sector, "mixed")

    rev_vs = "beat" if beat_rev else "missed"
    eps_vs = "missed" if beat_rev else "beat"

    summary = (
        f"{ticker} delivered a mixed {quarter}, {'beating revenue but missing EPS' if beat_rev else 'missing revenue but beating EPS'} estimates. "
        f"Revenue of {fmt_b(rev)} {'exceeded' if beat_rev else 'fell short of'} consensus of {fmt_b(est_rev)}, "
        f"while EPS of {fmt_eps(eps)} {'disappointed' if beat_rev else 'exceeded'} the {fmt_eps(est_eps)} consensus. "
        f"Management maintained full-year guidance, keeping the outlook stable despite the mixed print."
    )

    figures = [
        {
            "metric": "Revenue",
            "reportedValue": fmt_b(rev),
            "context": f"up {pct(rev_yoy)} year-over-year, {'above' if beat_rev else 'below'} consensus of {fmt_b(est_rev)}",
            "vsExpectations": rev_vs,
        },
        {
            "metric": "EPS (diluted)",
            "reportedValue": fmt_eps(eps),
            "context": f"{'down' if eps_yoy < 0 else 'up'} {abs(eps_yoy):.1f}% year-over-year, {'below' if beat_rev else 'above'} consensus of {fmt_eps(est_eps)}",
            "vsExpectations": eps_vs,
        },
        {
            "metric": "Operating Margin",
            "reportedValue": f"{op_margin}%",
            "context": f"{'pressured' if beat_rev else 'expanded'} {rv(0.5, 2.5, 1)} percentage points year-over-year",
            "vsExpectations": "met" if random.random() > 0.5 else ("beat" if not beat_rev else "missed"),
        },
    ] + extra_figures

    guidance_dir = random.choice(["maintained", "maintained", "raised", "lowered"])
    g_reasoning = (
        f"Despite the mixed quarter, management {'maintained' if guidance_dir == 'maintained' else guidance_dir} full-year guidance. "
        f"{'Stability in the guide suggests confidence in the full-year trajectory despite this quarter.' if guidance_dir == 'maintained' else 'The guide adjustment reflects the net impact of offsetting segment trends.'}"
    )

    s_reasoning = (
        f"The quarter featured offsetting positives and negatives: a {'revenue beat but EPS miss' if beat_rev else 'revenue miss but EPS beat'} "
        f"leaves the market without a clear directional signal. Until the mix of beats and misses resolves consistently, "
        f"the overall sentiment is neutral."
    )

    signals = [
        {
            "reasoning": f"{'Revenue beat reflects strong top-line demand, but' if beat_rev else 'Revenue miss suggests demand softness, though'} margin {'compression' if beat_rev else 'beat'} creates an offsetting signal.",
            "category": "positive-surprise" if beat_rev else "negative-surprise",
            "headline": f"{'Revenue beat' if beat_rev else 'Revenue miss'} offset by {'EPS miss' if beat_rev else 'EPS beat'}",
        },
        {
            "reasoning": "The divergence between top-line and bottom-line performance hints at underlying mix shifts that could resolve positively or negatively in coming quarters.",
            "category": "risk-warning",
            "headline": "Revenue/EPS divergence signals potential mix headwinds",
        },
    ]
    n_extra = random.randint(1, 3)
    signals += random.sample(_extra_signals("mixed", ticker), min(n_extra, len(_extra_signals("mixed", ticker))))
    signals = signals[:5]

    return {
        "ticker": ticker,
        "summary": summary,
        "figures": figures[:8],
        "guidanceReasoning": g_reasoning,
        "guidanceDirection": guidance_dir,
        "sentimentReasoning": s_reasoning,
        "sentiment": "neutral",
        "signals": signals,
    }


# ---------------------------------------------------------------------------
# Sector-specific additional figures
# ---------------------------------------------------------------------------

def _extra_figures(ticker: str, sector: str, scenario: str) -> list[dict]:
    """Generate 2-5 realistic sector-specific financial figures."""
    trend = "beat" if scenario == "bullish" else ("missed" if scenario == "bearish" else "met")
    mixed_vs = lambda: random.choice(["beat", "met", "missed"])

    if sector == "Technology":
        cloud_rev = rv(8, 95, 1)
        figures = [
            {
                "metric": "Cloud / Subscription Revenue",
                "reportedValue": fmt_b(cloud_rev),
                "context": f"up {rv(15, 38, 1)}% year-over-year, {'record quarter' if scenario == 'bullish' else 'growth deceleration noted'}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Gross Margin",
                "reportedValue": f"{rv(42, 72, 1)}%",
                "context": f"{'expanded' if scenario == 'bullish' else 'compressed'} {rv(0.5, 2.5, 1)} percentage points year-over-year",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "R&D Expense",
                "reportedValue": fmt_b(rv(3, 20, 1)),
                "context": f"{'increased' if scenario in ('bullish','neutral') else 'elevated'} as % of revenue, reflecting AI investment",
                "vsExpectations": "not-stated",
            },
        ]
    elif sector == "Financials":
        figures = [
            {
                "metric": "Net Interest Income",
                "reportedValue": fmt_b(rv(12, 25, 1)),
                "context": f"{'expanded' if scenario == 'bullish' else 'contracted'} {rv(1, 8, 1)}% year-over-year on rate {'tailwinds' if scenario == 'bullish' else 'headwinds'}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Return on Equity (ROE)",
                "reportedValue": f"{rv(8, 18, 1)}%",
                "context": f"{'above' if scenario == 'bullish' else 'below'} the {rv(10, 14, 1)}% target",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Provision for Credit Losses",
                "reportedValue": fmt_b(rv(1.2, 5.5, 1)),
                "context": f"{'lower' if scenario == 'bullish' else 'higher'} than expected, signaling {'improving' if scenario == 'bullish' else 'deteriorating'} credit quality",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "CET1 Capital Ratio",
                "reportedValue": f"{rv(11, 15, 1)}%",
                "context": "above regulatory minimum, supports capital return programs",
                "vsExpectations": "not-stated",
            },
        ]
    elif sector == "Healthcare":
        figures = [
            {
                "metric": "Pharmaceutical / Drug Revenue",
                "reportedValue": fmt_b(rv(6, 15, 1)),
                "context": f"{'driven by' if scenario == 'bullish' else 'impacted by patent cliff on'} key product, up {rv(-5, 25, 1):.1f}% YoY",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Medical Cost Ratio (MCR)",
                "reportedValue": f"{rv(82, 92, 1)}%",
                "context": f"{'below' if scenario == 'bullish' else 'above'} guidance range of {rv(83, 88, 1):.1f}%-{rv(88, 91, 1):.1f}%",
                "vsExpectations": "beat" if scenario == "bullish" else ("missed" if scenario == "bearish" else "met"),
            },
            {
                "metric": "Pipeline Milestone",
                "reportedValue": "Phase 3 trial data",
                "context": f"{'positive' if scenario == 'bullish' else 'disappointing'} readout for lead compound, potential approval in {random.choice(['2025','2026'])}",
                "vsExpectations": "not-stated",
            },
        ]
    elif sector == "Consumer":
        comp_growth = rv(-3, 7, 1) if scenario != "bearish" else rv(-6, -1, 1)
        figures = [
            {
                "metric": "Comparable Store Sales",
                "reportedValue": pct(comp_growth),
                "context": f"{'positive' if comp_growth >= 0 else 'negative'} comps, {'above' if scenario == 'bullish' else 'below'} consensus of {pct(rv(0, 4, 1))}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Gross Margin",
                "reportedValue": f"{rv(22, 55, 1)}%",
                "context": f"{'expanded' if scenario == 'bullish' else 'contracted'} {rv(0.5, 2.5, 1)} percentage points on {'pricing power' if scenario == 'bullish' else 'cost pressure'}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "E-commerce / Digital Sales",
                "reportedValue": fmt_b(rv(2, 15, 1)),
                "context": f"up {rv(5, 25, 1):.1f}% year-over-year, representing {rv(10, 35, 0):.0f}% of total revenue",
                "vsExpectations": "not-stated",
            },
        ]
    elif sector == "Energy":
        prod = rv(1.5, 4.5, 1)
        figures = [
            {
                "metric": "Oil & Gas Production",
                "reportedValue": f"{prod} million BOE/day",
                "context": f"{'up' if scenario != 'bearish' else 'down'} {rv(1, 8, 1):.1f}% year-over-year, {'above' if scenario == 'bullish' else 'below'} guidance",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Free Cash Flow",
                "reportedValue": fmt_b(rv(3, 12, 1)),
                "context": f"{'strong' if scenario == 'bullish' else 'pressured'} FCF supports {'buyback acceleration' if scenario == 'bullish' else 'dividend sustainability questions'}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Realized Oil Price",
                "reportedValue": f"${rv(62, 88, 2)}/barrel",
                "context": f"{'above' if scenario == 'bullish' else 'below'} breakeven; WTI averaged ${rv(65, 85, 2)}/barrel in quarter",
                "vsExpectations": "not-stated",
            },
        ]
    elif sector == "Industrials":
        figures = [
            {
                "metric": "Backlog / Order Book",
                "reportedValue": fmt_b(rv(15, 80, 1)),
                "context": f"{'record backlog' if scenario == 'bullish' else 'backlog declined'} {rv(2, 12, 1):.1f}% sequentially, book-to-bill of {rv(0.85, 1.35, 2):.2f}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Adjusted Operating Profit",
                "reportedValue": fmt_b(rv(1.5, 6, 1)),
                "context": f"margin of {rv(10, 20, 1):.1f}%, {'expanding' if scenario == 'bullish' else 'contracting'} on {'pricing gains' if scenario == 'bullish' else 'cost inflation'}",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Free Cash Flow Conversion",
                "reportedValue": f"{rv(80, 110, 0):.0f}%",
                "context": "of net income, {'ahead' if scenario == 'bullish' else 'below'} the 90%+ target",
                "vsExpectations": "not-stated",
            },
        ]
    else:  # Telecom
        figures = [
            {
                "metric": "Net Subscriber Additions",
                "reportedValue": f"{rv(0.3, 1.8, 1):.1f} million",
                "context": f"postpaid phone net adds, {'above' if scenario == 'bullish' else 'below'} consensus of {rv(0.4, 1.5, 1):.1f} million",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "ARPU",
                "reportedValue": f"${rv(48, 68, 2):.2f}",
                "context": f"average revenue per user, {'up' if scenario != 'bearish' else 'down'} {rv(0.5, 3.5, 1):.1f}% year-over-year",
                "vsExpectations": trend if scenario != "mixed" else mixed_vs(),
            },
            {
                "metric": "Capital Expenditure",
                "reportedValue": fmt_b(rv(3.5, 7, 1)),
                "context": f"5G network buildout, {rv(10, 18, 1):.1f}% of revenue; {'on-track' if scenario != 'bearish' else 'elevated'} vs full-year plan",
                "vsExpectations": "not-stated",
            },
        ]

    return random.sample(figures, min(len(figures), random.randint(2, len(figures))))


# ---------------------------------------------------------------------------
# Extra signals pool
# ---------------------------------------------------------------------------

def _extra_signals(scenario: str, ticker: str) -> list[dict]:
    buyback_amt = rv(2, 25, 1)
    div_increase = rv(5, 18, 1)
    restructure_charge = rv(0.3, 1.8, 1)

    bullish_pool = [
        {
            "reasoning": f"{ticker} announced a new ${buyback_amt}B share repurchase authorization, signaling board confidence in the stock's value and reducing share count.",
            "category": "shareholder-action",
            "headline": f"New ${buyback_amt}B buyback program announced",
        },
        {
            "reasoning": f"Management highlighted AI-driven efficiency gains reducing operating costs by {rv(1, 6, 1):.1f}%, a durable margin tailwind not yet fully reflected in consensus models.",
            "category": "strategic-shift",
            "headline": "AI efficiency gains driving structural margin expansion",
        },
        {
            "reasoning": f"International revenue grew {rv(18, 40, 1):.1f}% year-over-year, outpacing domestic growth and suggesting a new geographic growth vector.",
            "category": "positive-surprise",
            "headline": "International segment accelerates beyond domestic growth",
        },
        {
            "reasoning": f"Dividend raised {div_increase:.1f}%, the {random.choice(['fifth consecutive','third consecutive','fourth straight'])} annual increase, underscoring cash flow confidence.",
            "category": "shareholder-action",
            "headline": f"Dividend increased {div_increase:.1f}% for consecutive year",
        },
        {
            "reasoning": "Customer retention metrics improved to record levels, lowering churn costs and improving the lifetime value of the installed base.",
            "category": "positive-surprise",
            "headline": "Record customer retention signals strong product-market fit",
        },
    ]

    bearish_pool = [
        {
            "reasoning": f"Management flagged a {rv(1.5, 4.5, 1):.1f}% headwind from foreign currency translation in the coming quarter, which is not yet in consensus estimates.",
            "category": "risk-warning",
            "headline": "FX headwind to weigh on next quarter revenue",
        },
        {
            "reasoning": f"The company recorded a ${restructure_charge}B restructuring charge related to workforce reductions, suggesting demand weakness is expected to persist.",
            "category": "negative-surprise",
            "headline": f"${restructure_charge}B restructuring charge signals demand concerns",
        },
        {
            "reasoning": "Inventory levels increased significantly as demand fell short of production; excess inventory typically pressures margins over the next 1-2 quarters.",
            "category": "risk-warning",
            "headline": "Inventory build signals near-term margin pressure",
        },
        {
            "reasoning": "A key product segment lost market share to a competitor for the second consecutive quarter, with no clear catalyst for share recovery in management commentary.",
            "category": "risk-warning",
            "headline": "Competitive share loss accelerating in core segment",
        },
        {
            "reasoning": "Days Sales Outstanding (DSO) expanded materially, suggesting customers are paying more slowly — an early indicator of credit stress in the customer base.",
            "category": "negative-surprise",
            "headline": "DSO expansion suggests customer payment stress",
        },
    ]

    neutral_pool = [
        {
            "reasoning": "Management announced a strategic partnership for AI infrastructure, a long-dated positive that is unlikely to impact near-term financials materially.",
            "category": "strategic-shift",
            "headline": "AI infrastructure partnership announced; long-dated impact",
        },
        {
            "reasoning": f"The company completed a ${rv(0.5, 3.5, 1):.1f}B bolt-on acquisition during the quarter, which is accretive to EPS in year two per management commentary.",
            "category": "strategic-shift",
            "headline": "Bolt-on acquisition closes; accretion expected in year two",
        },
        {
            "reasoning": "Headcount was reduced by approximately 5% as part of ongoing efficiency initiatives; one-time severance costs mask underlying margin improvement.",
            "category": "strategic-shift",
            "headline": "Workforce restructuring masks core margin improvement",
        },
        {
            "reasoning": "The company updated its capital allocation framework, shifting toward higher dividend payouts and lower buyback intensity.",
            "category": "shareholder-action",
            "headline": "Capital allocation shift toward dividends over buybacks",
        },
    ]

    mixed_pool = bullish_pool[:2] + bearish_pool[:2] + neutral_pool[:2]

    pool_map = {
        "bullish": bullish_pool,
        "bearish": bearish_pool,
        "neutral": neutral_pool,
        "mixed": mixed_pool,
    }
    return pool_map.get(scenario, neutral_pool)


# ---------------------------------------------------------------------------
# Sample generator
# ---------------------------------------------------------------------------

def make_sample(ticker: str, scenario: str) -> list:
    """Return a 3-element list [system_msg, user_msg, assistant_msg]."""
    template = random.choice(USER_TEMPLATES)
    user_content = template.format(ticker=ticker)

    report = make_report(ticker, scenario)
    assistant_content = json.dumps(report, separators=(",", ":"))

    return [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": user_content},
        {"role": "assistant", "content": assistant_content},
    ]


def assign_scenarios(n: int) -> list[str]:
    """
    Assign scenario labels for n samples respecting approximate distribution:
    ~35% bullish, ~25% neutral, ~25% mixed, ~15% bearish
    """
    pool = (
        ["bullish"] * 35 +
        ["neutral"] * 25 +
        ["mixed"] * 25 +
        ["bearish"] * 15
    )
    scenarios = []
    for _ in range(n):
        scenarios.append(random.choice(pool))
    return scenarios


def generate_dataset(n: int, seed_offset: int = 0) -> list[list]:
    """Generate n samples with company diversity and scenario distribution."""
    random.seed(7 + seed_offset)

    scenarios = assign_scenarios(n)

    # Weighted ticker selection — ensure all 53 tickers appear at least once in 200 samples
    # by seeding with each ticker, then filling randomly
    samples = []

    # Phase 1: ensure each ticker appears at least once (only in train set; eval uses random)
    tickers_to_cover = list(ALL_TICKERS) if n >= len(ALL_TICKERS) else random.sample(ALL_TICKERS, n)
    random.shuffle(tickers_to_cover)

    for i, ticker in enumerate(tickers_to_cover):
        if i >= n:
            break
        scenario = scenarios[i]
        samples.append(make_sample(ticker, scenario))

    # Phase 2: fill remaining slots
    remaining = n - len(tickers_to_cover)
    for i in range(remaining):
        ticker = random.choice(ALL_TICKERS)
        scenario = scenarios[len(tickers_to_cover) + i]
        samples.append(make_sample(ticker, scenario))

    random.shuffle(samples)
    return samples


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main():
    out_dir = Path(__file__).parent / "data" / "earnings-signals"
    out_dir.mkdir(parents=True, exist_ok=True)

    print("Generating training data...")
    train_samples = generate_dataset(200, seed_offset=0)
    train_path = out_dir / "train.jsonl"
    with open(train_path, "w", encoding="utf-8") as f:
        for sample in train_samples:
            f.write(json.dumps(sample, separators=(",", ":")) + "\n")
    print(f"  Wrote {len(train_samples)} samples -> {train_path}")

    print("Generating eval data...")
    eval_samples = generate_dataset(20, seed_offset=999)
    eval_path = out_dir / "eval.jsonl"
    with open(eval_path, "w", encoding="utf-8") as f:
        for sample in eval_samples:
            f.write(json.dumps(sample, separators=(",", ":")) + "\n")
    print(f"  Wrote {len(eval_samples)} samples -> {eval_path}")

    # --- Validation ---
    print("\nValidating output...")
    errors = []

    VALID_VS_EXP = {"beat", "met", "missed", "not-stated"}
    VALID_GUIDANCE = {"raised", "maintained", "lowered", "not-provided"}
    VALID_SENTIMENT = {"bullish", "bearish", "neutral"}
    VALID_SIGNAL_CAT = {
        "positive-surprise", "negative-surprise", "guidance-change",
        "strategic-shift", "risk-warning", "shareholder-action",
    }

    for path, samples in [(train_path, train_samples), (eval_path, eval_samples)]:
        # Re-read from disk to validate the written bytes
        with open(path, "r", encoding="utf-8") as f:
            lines = f.readlines()

        if len(lines) != len(samples):
            errors.append(f"{path.name}: expected {len(samples)} lines, got {len(lines)}")

        for idx, line in enumerate(lines):
            line = line.strip()
            try:
                row = json.loads(line)
            except json.JSONDecodeError as e:
                errors.append(f"{path.name} line {idx+1}: outer JSON parse error — {e}")
                continue

            # Must be a list of 3 elements
            if not isinstance(row, list) or len(row) != 3:
                errors.append(f"{path.name} line {idx+1}: expected list[3], got {type(row).__name__}[{len(row) if isinstance(row, list) else '?'}]")
                continue

            # Roles
            expected_roles = ["system", "user", "assistant"]
            for i, msg in enumerate(row):
                if msg.get("role") != expected_roles[i]:
                    errors.append(f"{path.name} line {idx+1}: msg[{i}] role={msg.get('role')!r}, expected {expected_roles[i]!r}")

            # Parse assistant content as JSON
            try:
                report = json.loads(row[2]["content"])
            except (json.JSONDecodeError, KeyError) as e:
                errors.append(f"{path.name} line {idx+1}: assistant content JSON error — {e}")
                continue

            # Schema checks
            for fig in report.get("figures", []):
                vs = fig.get("vsExpectations")
                if vs not in VALID_VS_EXP:
                    errors.append(f"{path.name} line {idx+1}: invalid vsExpectations={vs!r}")

            if report.get("guidanceDirection") not in VALID_GUIDANCE:
                errors.append(f"{path.name} line {idx+1}: invalid guidanceDirection={report.get('guidanceDirection')!r}")

            if report.get("sentiment") not in VALID_SENTIMENT:
                errors.append(f"{path.name} line {idx+1}: invalid sentiment={report.get('sentiment')!r}")

            for sig in report.get("signals", []):
                cat = sig.get("category")
                if cat not in VALID_SIGNAL_CAT:
                    errors.append(f"{path.name} line {idx+1}: invalid signal category={cat!r}")

            n_figs = len(report.get("figures", []))
            n_sigs = len(report.get("signals", []))
            if not (5 <= n_figs <= 8):
                errors.append(f"{path.name} line {idx+1}: {n_figs} figures (expected 5-8)")
            if not (3 <= n_sigs <= 5):
                errors.append(f"{path.name} line {idx+1}: {n_sigs} signals (expected 3-5)")

    if errors:
        print(f"\nValidation FAILED — {len(errors)} error(s):")
        for e in errors:
            print(f"  - {e}")
        raise SystemExit(1)
    else:
        # Print a few sample summaries for visual confirmation
        print("\nSpot-check (3 random train samples):")
        spot_indices = random.sample(range(len(train_samples)), 3)
        with open(train_path, "r", encoding="utf-8") as f:
            all_train_lines = f.readlines()
        for idx in spot_indices:
            row = json.loads(all_train_lines[idx].strip())
            report = json.loads(row[2]["content"])
            print(
                f"  [{idx:3d}] {report['ticker']:6s} | {report['sentiment']:8s} | "
                f"guidance={report['guidanceDirection']:12s} | "
                f"{len(report['figures'])} figs | {len(report['signals'])} signals | "
                f"user={row[1]['content'][:55]!r}"
            )

        print("\nValidation PASSED. All samples are well-formed.")
        print(f"\nOutput files:")
        print(f"  {train_path}")
        print(f"  {eval_path}")


if __name__ == "__main__":
    main()
