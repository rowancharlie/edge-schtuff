#!/usr/bin/env python3
"""
Generate training data for the portfolio risk assessment adapter.

Produces:
  data/risk-scoring/train.jsonl  — 200 samples
  data/risk-scoring/eval.jsonl   — 20 samples

Each line is a bare JSON array:
  [{"role":"system","content":"..."}, {"role":"user","content":"..."},
   {"role":"assistant","content":"<JSON string>"}]

Score-level mapping (enforced):
  1-3  → "low"
  4-5  → "moderate"
  6-7  → "high"
  8-10 → "critical"
"""

import json
import random
from pathlib import Path

random.seed(7)

# ── System prompt (identical for every sample) ───────────────────────────────
SYSTEM_PROMPT = (
    "You are an on-device portfolio risk analyst. All analysis is performed privately "
    "on the user's device — no data is transmitted externally. Your role is to:\n\n"
    "1. Use the fetchPortfolioRiskData tool to get portfolio holdings with risk metrics\n"
    "2. Assess concentration risk (single-stock and sector overweights)\n"
    "3. Evaluate volatility risk (high-beta and high-volatility holdings)\n"
    "4. Check correlation risk (correlated holdings amplifying drawdowns)\n"
    "5. Review sector exposure (over/underweight relative to benchmarks)\n"
    "6. Assess liquidity and diversification (international exposure, asset classes)\n\n"
    "Rules:\n"
    "- Always provide reasoning BEFORE assigning a score or classification\n"
    "- Score each risk factor 1-10 (1=minimal risk, 10=extreme risk)\n"
    "- Classify risk levels: low (1-3), moderate (4-5), high (6-7), critical (8-10)\n"
    "- Consider both individual position risk and portfolio-level systemic risk\n"
    "- Factor in correlation between holdings when assessing concentration\n"
    "- Compare sector weights to a balanced benchmark (~25% tech for S&P 500)\n"
    "- Suggest specific, actionable mitigations prioritized by urgency\n"
    "- Be direct about risks — do not sugarcoat critical findings"
)

# ── User prompt templates ─────────────────────────────────────────────────────
USER_PROMPTS = [
    "Perform a comprehensive risk assessment of my {acct_type} portfolio.",
    "What are the biggest risks in my {acct_type} investment portfolio?",
    "Analyze my {acct_type} portfolio for concentration and volatility risks.",
    "How risky is my current {acct_type} portfolio allocation?",
    "Give me a full risk breakdown of my {acct_type} holdings.",
    "Assess the risk profile of my {acct_type} portfolio.",
    "Run a risk analysis on my {acct_type} account.",
    "What risks should I be aware of in my {acct_type} portfolio?",
    "Flag any significant risk factors in my {acct_type} holdings.",
    "I need a risk assessment for my {acct_type} portfolio.",
    "Can you identify the main risks in my current allocation?",
    "Evaluate the overall risk level of my investment portfolio.",
    "What's the risk score for my {acct_type} portfolio?",
    "Do a deep-dive risk analysis on my holdings.",
    "Where is my portfolio most exposed to risk?",
    "Give me a risk report — concentration, volatility, everything.",
    "How concentrated is my {acct_type} portfolio, and what are the risks?",
    "Assess my portfolio for sector concentration and volatility exposure.",
    "Tell me if my {acct_type} portfolio has dangerous risk concentrations.",
    "Run a full portfolio risk check on my {acct_type} account.",
    "What's my overall portfolio risk level?",
    "Identify and score the key risks in my holdings.",
    "Is my {acct_type} portfolio too risky?",
    "Analyze the risk factors in my investment portfolio.",
    "Give me an honest risk assessment — don't hold back.",
    "What are the systemic risks in my {acct_type} portfolio?",
    "How exposed am I to volatility in my current allocation?",
    "Check my {acct_type} portfolio for dangerous concentrations.",
    "Provide a risk scorecard for my investment holdings.",
    "Score my portfolio on concentration, volatility, and correlation risk.",
    "Give me a prioritized list of risks in my {acct_type} portfolio.",
    "What would happen to my portfolio in a market downturn?",
    "How correlated are my holdings — am I diversified enough?",
    "Assess whether my {acct_type} allocation is appropriate for my risk tolerance.",
    "What are the top three risks I should address immediately?",
    "Analyze my {acct_type} portfolio and recommend risk mitigations.",
]

ACCOUNT_TYPES = [
    "taxable", "IRA", "Roth IRA", "401k", "brokerage",
    "retirement", "joint", "trust", "self-directed IRA",
]

# ── Ticker universe by sector ─────────────────────────────────────────────────
SECTORS = {
    "Technology": ["AAPL", "MSFT", "NVDA", "GOOGL", "META", "AMD", "INTC", "QCOM",
                   "ADBE", "CRM", "ORCL", "CSCO", "TXN", "AVGO", "MU", "NOW", "SNOW", "PLTR"],
    "Consumer Discretionary": ["AMZN", "TSLA", "HD", "MCD", "NKE", "SBUX", "LOW",
                               "BKNG", "TJX", "F", "GM", "EBAY", "ETSY"],
    "Healthcare": ["UNH", "JNJ", "LLY", "ABBV", "PFE", "MRK", "TMO", "DHR",
                   "AMGN", "GILD", "BIIB", "REGN", "VRTX", "MRNA"],
    "Financials": ["JPM", "BAC", "WFC", "GS", "MS", "V", "MA", "AXP",
                   "BLK", "C", "USB", "TFC", "SCHW", "COF"],
    "Industrials": ["BA", "CAT", "HON", "GE", "MMM", "UPS", "FDX", "LMT",
                    "RTX", "DE", "EMR", "ETN", "PH"],
    "Energy": ["XOM", "CVX", "COP", "EOG", "SLB", "MPC", "PSX", "VLO",
               "PXD", "OXY", "DVN", "HAL"],
    "Consumer Staples": ["PG", "KO", "PEP", "WMT", "COST", "PM", "MO",
                         "CL", "KMB", "GIS", "K", "HSY"],
    "Real Estate": ["AMT", "PLD", "EQIX", "CCI", "SPG", "O", "WELL",
                    "DLR", "PSA", "EQR", "VNQ", "XLRE"],
    "Utilities": ["NEE", "DUK", "SO", "D", "AEP", "EXC", "SRE", "XEL",
                  "WEC", "ED", "XLU"],
    "Materials": ["LIN", "APD", "SHW", "FCX", "NEM", "DOW", "DD", "PPG",
                  "ALB", "MOS", "CF"],
    "Communication": ["NFLX", "DIS", "CMCSA", "T", "VZ", "TMUS", "CHTR", "WBD"],
    "Bonds": ["BND", "AGG", "TLT", "IEF", "SHY", "VCIT", "LQD", "HYG",
              "TIP", "GOVT", "BNDX", "MUB"],
    "ETFs": ["SPY", "QQQ", "VTI", "VOO", "IWM", "VEA", "VWO", "EFA",
             "IEMG", "SCHF", "SCHD", "DVY", "VIG", "NOBL", "VB", "VO"],
    "International": ["TSM", "ASML", "BABA", "NVO", "SAP", "TTE", "SHEL",
                      "BP", "RIO", "BHP", "SONY", "TM", "SNY", "UL"],
    "Speculative": ["GME", "AMC", "BBBY", "MSTR", "COIN", "HOOD", "LCID",
                    "RIVN", "NKLA", "SPCE", "SOFI", "UPST", "CLOV"],
}

# Beta and volatility ranges by sector (min, max)
SECTOR_BETA_RANGE = {
    "Technology": (1.1, 1.8),
    "Consumer Discretionary": (1.0, 1.6),
    "Healthcare": (0.6, 1.1),
    "Financials": (0.9, 1.4),
    "Industrials": (0.8, 1.3),
    "Energy": (0.9, 1.5),
    "Consumer Staples": (0.3, 0.7),
    "Real Estate": (0.7, 1.2),
    "Utilities": (0.2, 0.5),
    "Materials": (0.8, 1.4),
    "Communication": (0.9, 1.4),
    "Bonds": (0.0, 0.3),
    "ETFs": (0.8, 1.1),
    "International": (0.8, 1.3),
    "Speculative": (1.5, 3.0),
}

SECTOR_VOL_RANGE = {
    "Technology": (20, 45),
    "Consumer Discretionary": (20, 50),
    "Healthcare": (15, 35),
    "Financials": (18, 35),
    "Industrials": (15, 30),
    "Energy": (25, 50),
    "Consumer Staples": (10, 20),
    "Real Estate": (15, 30),
    "Utilities": (10, 18),
    "Materials": (20, 40),
    "Communication": (20, 40),
    "Bonds": (3, 12),
    "ETFs": (10, 22),
    "International": (18, 40),
    "Speculative": (50, 120),
}

SECTOR_PE_RANGE = {
    "Technology": (20, 80),
    "Consumer Discretionary": (15, 60),
    "Healthcare": (12, 50),
    "Financials": (8, 18),
    "Industrials": (12, 30),
    "Energy": (8, 20),
    "Consumer Staples": (15, 28),
    "Real Estate": (20, 50),
    "Utilities": (15, 25),
    "Materials": (10, 25),
    "Communication": (15, 40),
    "Bonds": (0, 0),
    "ETFs": (18, 30),
    "International": (10, 30),
    "Speculative": (0, 0),  # No P/E for meme stocks
}

# ── Portfolio archetypes ──────────────────────────────────────────────────────
def score_to_level(score: int) -> str:
    if score <= 3:
        return "low"
    elif score <= 5:
        return "moderate"
    elif score <= 7:
        return "high"
    else:
        return "critical"


def rand_beta(sector: str) -> float:
    lo, hi = SECTOR_BETA_RANGE.get(sector, (0.8, 1.3))
    return round(random.uniform(lo, hi), 2)


def rand_vol(sector: str) -> float:
    lo, hi = SECTOR_VOL_RANGE.get(sector, (15, 35))
    return round(random.uniform(lo, hi), 1)


def rand_pe(sector: str) -> float:
    lo, hi = SECTOR_PE_RANGE.get(sector, (15, 30))
    if lo == 0 and hi == 0:
        return 0.0
    return round(random.uniform(lo, hi), 1)


def pick_ticker(sector: str, used: set) -> tuple[str, str]:
    """Pick a ticker from the sector not yet used. Returns (ticker, sector)."""
    pool = [t for t in SECTORS[sector] if t not in used]
    if not pool:
        # Fallback to any sector
        for s, tickers in SECTORS.items():
            pool = [t for t in tickers if t not in used]
            if pool:
                sector = s
                break
    ticker = random.choice(pool)
    used.add(ticker)
    return ticker, sector


# ── Eight archetype generators ────────────────────────────────────────────────

def tech_heavy_portfolio(total_value: float) -> dict:
    """50-70% tech, high beta, young-investor profile."""
    used: set = set()
    holdings = []
    tech_weight = random.uniform(50, 70)
    num_tech = random.randint(3, 6)
    tech_weights = _split_weight(tech_weight, num_tech)
    for w in tech_weights:
        t, s = pick_ticker("Technology", used)
        holdings.append(_holding(t, s, w))

    remaining = 100.0 - tech_weight
    other_sectors = random.sample(["Consumer Discretionary", "ETFs", "Speculative",
                                   "Communication", "Financials"], k=random.randint(2, 4))
    other_weights = _split_weight(remaining, len(other_sectors))
    for sec, w in zip(other_sectors, other_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    return _portfolio_dict(holdings, "Growth Tech Portfolio", total_value, "2023-06-15")


def balanced_moderate_portfolio(total_value: float) -> dict:
    """40% stocks, 30% bonds, 20% ETFs, 10% alternatives."""
    used: set = set()
    holdings = []
    # Stocks (~40%)
    stock_secs = random.sample(["Technology", "Healthcare", "Financials",
                                "Industrials", "Consumer Staples"], k=3)
    stock_weights = _split_weight(40, len(stock_secs))
    for sec, w in zip(stock_secs, stock_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    # Bonds (~30%)
    bond_weights = _split_weight(30, random.randint(2, 3))
    for w in bond_weights:
        t, s = pick_ticker("Bonds", used)
        holdings.append(_holding(t, s, w))

    # ETFs (~20%)
    etf_weights = _split_weight(20, random.randint(2, 3))
    for w in etf_weights:
        t, s = pick_ticker("ETFs", used)
        holdings.append(_holding(t, s, w))

    # Alternatives / international (~10%)
    alt_sec = random.choice(["International", "Real Estate"])
    t, s = pick_ticker(alt_sec, used)
    holdings.append(_holding(t, s, 10.0))

    holdings = _normalize_weights(holdings)
    return _portfolio_dict(holdings, "Balanced Growth Portfolio", total_value, "2024-01-10")


def conservative_income_portfolio(total_value: float) -> dict:
    """60%+ bonds/dividends, low beta, retiree."""
    used: set = set()
    holdings = []
    # Bonds (50-65%)
    bond_pct = random.uniform(50, 65)
    bond_weights = _split_weight(bond_pct, random.randint(3, 5))
    for w in bond_weights:
        t, s = pick_ticker("Bonds", used)
        holdings.append(_holding(t, s, w))

    # Dividend stocks (20-30%)
    div_pct = random.uniform(20, 30)
    div_secs = random.sample(["Consumer Staples", "Utilities", "Real Estate"], k=random.randint(2, 3))
    div_weights = _split_weight(div_pct, len(div_secs))
    for sec, w in zip(div_secs, div_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    remaining = 100.0 - bond_pct - div_pct
    t, s = pick_ticker("ETFs", used)
    holdings.append(_holding(t, s, remaining))

    holdings = _normalize_weights(holdings)
    return _portfolio_dict(holdings, "Conservative Income Portfolio", total_value, "2023-11-20")


def concentrated_portfolio(total_value: float) -> dict:
    """2-3 stocks = 60%+ of portfolio — extreme concentration."""
    used: set = set()
    holdings = []
    num_conc = random.randint(2, 3)
    conc_total = random.uniform(60, 85)
    conc_weights = _split_weight(conc_total, num_conc)
    conc_secs = random.sample(list(SECTORS.keys())[:5], k=num_conc)  # major sectors
    for sec, w in zip(conc_secs, conc_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    # Remaining sprinkled across misc
    remaining = 100.0 - conc_total
    filler_secs = random.sample(["ETFs", "Bonds", "Healthcare", "Financials"], k=random.randint(2, 4))
    filler_weights = _split_weight(remaining, len(filler_secs))
    for sec, w in zip(filler_secs, filler_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    return _portfolio_dict(holdings, "Concentrated Position Portfolio", total_value, "2024-03-01")


def diversified_large_portfolio(total_value: float) -> dict:
    """15-25 holdings, well-balanced sectors."""
    used: set = set()
    holdings = []
    all_secs = list(SECTORS.keys())
    num_holdings = random.randint(15, 22)
    # Sample broadly across sectors
    chosen_secs = []
    for _ in range(num_holdings):
        sec = random.choice(all_secs)
        chosen_secs.append(sec)

    weights = _split_weight(100, num_holdings)
    for sec, w in zip(chosen_secs, weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    holdings = _normalize_weights(holdings)
    return _portfolio_dict(holdings, "Diversified Core Portfolio", total_value, "2024-02-14")


def speculative_portfolio(total_value: float) -> dict:
    """Meme stocks, crypto-adjacent, very high volatility."""
    used: set = set()
    holdings = []
    # Speculative core (50-70%)
    spec_pct = random.uniform(50, 70)
    spec_weights = _split_weight(spec_pct, random.randint(3, 6))
    for w in spec_weights:
        t, s = pick_ticker("Speculative", used)
        holdings.append(_holding(t, s, w))

    # High-beta tech (20-30%)
    tech_pct = random.uniform(20, 30)
    tech_weights = _split_weight(tech_pct, random.randint(2, 3))
    for w in tech_weights:
        t, s = pick_ticker("Technology", used)
        holdings.append(_holding(t, s, w))

    remaining = 100.0 - spec_pct - tech_pct
    if remaining > 1:
        t, s = pick_ticker("ETFs", used)
        holdings.append(_holding(t, s, remaining))

    holdings = _normalize_weights(holdings)
    return _portfolio_dict(holdings, "High-Octane Speculation Portfolio", total_value, "2024-04-01")


def international_heavy_portfolio(total_value: float) -> dict:
    """30%+ international/emerging markets."""
    used: set = set()
    holdings = []
    # International (30-50%)
    intl_pct = random.uniform(30, 50)
    intl_weights = _split_weight(intl_pct, random.randint(3, 6))
    for w in intl_weights:
        t, s = pick_ticker("International", used)
        holdings.append(_holding(t, s, w))

    # EM ETFs
    em_pct = random.uniform(10, 20)
    t, s = pick_ticker("ETFs", used)  # EFA, VWO, IEMG
    holdings.append(_holding(t, s, em_pct))

    # Domestic mix
    remaining = 100.0 - intl_pct - em_pct
    dom_secs = random.sample(["Technology", "Financials", "Healthcare", "ETFs"], k=random.randint(2, 4))
    dom_weights = _split_weight(remaining, len(dom_secs))
    for sec, w in zip(dom_secs, dom_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    holdings = _normalize_weights(holdings)
    return _portfolio_dict(holdings, "Global Diversified Portfolio", total_value, "2023-09-05")


def sector_bet_portfolio(total_value: float) -> dict:
    """60%+ in one sector (energy, healthcare, financials, etc.)."""
    bet_sector = random.choice(["Energy", "Healthcare", "Financials",
                                "Real Estate", "Utilities", "Materials"])
    used: set = set()
    holdings = []
    bet_pct = random.uniform(60, 80)
    bet_tickers = min(len(SECTORS[bet_sector]), random.randint(4, 7))
    bet_weights = _split_weight(bet_pct, bet_tickers)
    for w in bet_weights:
        t, s = pick_ticker(bet_sector, used)
        holdings.append(_holding(t, s, w))

    remaining = 100.0 - bet_pct
    other_secs = random.sample([s for s in SECTORS if s != bet_sector and s != "Speculative"],
                               k=random.randint(2, 4))
    other_weights = _split_weight(remaining, len(other_secs))
    for sec, w in zip(other_secs, other_weights):
        t, s = pick_ticker(sec, used)
        holdings.append(_holding(t, s, w))

    return _portfolio_dict(holdings, f"{bet_sector} Sector Bet Portfolio", total_value, "2024-01-28")


# ── Portfolio building helpers ────────────────────────────────────────────────

def _split_weight(total: float, n: int) -> list[float]:
    """Split a total weight into n parts that sum to total."""
    if n == 1:
        return [round(total, 1)]
    cuts = sorted(random.uniform(0, total) for _ in range(n - 1))
    parts = []
    prev = 0.0
    for c in cuts:
        parts.append(round(c - prev, 1))
        prev = c
    parts.append(round(total - prev, 1))
    # Ensure no part < 1%
    parts = [max(1.0, p) for p in parts]
    return parts


def _holding(ticker: str, sector: str, weight: float) -> dict:
    return {
        "ticker": ticker,
        "sector": sector,
        "weight": round(weight, 1),
        "beta": rand_beta(sector),
        "vol_30d": rand_vol(sector),
        "pe": rand_pe(sector),
    }


def _normalize_weights(holdings: list[dict]) -> list[dict]:
    """Re-scale weights so they sum to exactly 100.0."""
    total = sum(h["weight"] for h in holdings)
    if total == 0:
        return holdings
    for h in holdings:
        h["weight"] = round(h["weight"] / total * 100, 1)
    # Fix rounding residual on first holding
    diff = round(100.0 - sum(h["weight"] for h in holdings), 1)
    holdings[0]["weight"] = round(holdings[0]["weight"] + diff, 1)
    return holdings


def _portfolio_dict(holdings: list[dict], name: str, value: float, rebalanced: str) -> dict:
    return {
        "name": name,
        "value": value,
        "holdings": holdings,
        "rebalanced": rebalanced,
    }


def _format_portfolio_text(portfolio: dict) -> str:
    """Build the holdings table text that goes in the user message."""
    name = portfolio["name"]
    value = portfolio["value"]
    holdings = portfolio["holdings"]
    rebalanced = portfolio["rebalanced"]

    # Format value
    if value >= 1_000_000:
        val_str = f"${value / 1_000_000:.2f}M"
    else:
        val_str = f"${value / 1_000:.0f}K"

    lines = [
        f"Portfolio Risk Profile — {name}",
        f"Total Value: {val_str} | {len(holdings)} Holdings | Last Rebalanced: {rebalanced}",
        "",
        "HOLDINGS WITH RISK METRICS:",
        "| Ticker | Sector | Weight | Beta | 30d Vol | P/E |",
        "|--------|--------|--------|------|---------|-----|",
    ]

    for h in holdings:
        pe_str = f"{h['pe']:.1f}" if h["pe"] > 0 else "N/A"
        lines.append(
            f"| {h['ticker']:<6} | {h['sector']:<22} | {h['weight']:>5.1f}% "
            f"| {h['beta']:.2f} | {h['vol_30d']:>5.1f}% | {pe_str:>5} |"
        )

    # Sector concentration
    sector_map: dict[str, list] = {}
    for h in holdings:
        sector_map.setdefault(h["sector"], []).append(h)

    lines.append("")
    lines.append("SECTOR CONCENTRATION:")
    for sec, sec_holdings in sorted(sector_map.items(), key=lambda x: -sum(h["weight"] for h in x[1])):
        total_w = round(sum(h["weight"] for h in sec_holdings), 1)
        tickers_str = ", ".join(f"{h['ticker']} {h['weight']:.1f}%" for h in sec_holdings)
        lines.append(f"{sec}: {total_w}% ({tickers_str})")

    # Key risk metrics
    port_beta = round(sum(h["weight"] / 100 * h["beta"] for h in holdings), 2)
    weighted_vol = round(sum(h["weight"] / 100 * h["vol_30d"] for h in holdings), 1)
    sorted_holdings = sorted(holdings, key=lambda x: -x["weight"])
    top2 = round(sorted_holdings[0]["weight"] + (sorted_holdings[1]["weight"] if len(sorted_holdings) > 1 else 0), 1)
    top3 = round(top2 + (sorted_holdings[2]["weight"] if len(sorted_holdings) > 2 else 0), 1)
    max_sec_w = round(max(sum(h["weight"] for h in v) for v in sector_map.values()), 1)
    max_sec = max(sector_map.items(), key=lambda x: sum(h["weight"] for h in x[1]))[0]

    lines.append("")
    lines.append("KEY RISK METRICS:")
    lines.append(f"- Portfolio Beta: {port_beta:.2f}")
    lines.append(f"- Weighted Avg Volatility: {weighted_vol:.1f}%")
    lines.append(f"- Top 2 Holdings: {top2:.1f}% of portfolio")
    lines.append(f"- Top 3 Holdings: {top3:.1f}% of portfolio")
    lines.append(f"- Largest Sector: {max_sec} at {max_sec_w:.1f}%")
    lines.append(f"- Number of Holdings: {len(holdings)}")

    return "\n".join(lines)


# ── Response generation ───────────────────────────────────────────────────────

# Risk factor templates keyed by factor name.
# Each entry: list of (reasoning_template, base_score_range) tuples.
# Reasoning uses {portfolio} placeholders filled in at runtime.

FACTOR_TEMPLATES = {
    "Concentration Risk": [
        ("The top 2 holdings represent {top2:.1f}% of the portfolio, indicating {conc_desc} "
         "single-stock concentration. High dependence on a few names amplifies idiosyncratic "
         "risk from earnings misses, executive departures, or sector headwinds.",
         None),
    ],
    "Sector Exposure Risk": [
        ("The largest sector, {max_sec}, accounts for {max_sec_w:.1f}% of the portfolio versus "
         "the ~25% benchmark weight for technology (S&P 500). Overweight sector exposure "
         "amplifies drawdowns during sector-specific corrections and regulatory events.",
         None),
    ],
    "Volatility Risk": [
        ("Weighted average 30-day realized volatility is {weighted_vol:.1f}%, and portfolio beta "
         "is {port_beta:.2f}. {vol_desc} Elevated beta means the portfolio amplifies broad "
         "market moves, increasing drawdown depth in bear markets.",
         None),
    ],
    "Correlation Risk": [
        ("Holdings in {corr_sectors} share high factor loadings (growth, rate sensitivity, "
         "USD strength). In a risk-off event, correlated assets tend to sell off "
         "simultaneously, undermining apparent diversification.",
         None),
    ],
    "Valuation Risk": [
        ("Several holdings carry elevated P/E multiples ({high_pe_tickers}). Stretched "
         "valuations increase sensitivity to interest rate changes and earnings disappointments. "
         "A compression of multiples could erode portfolio value even without a recession.",
         None),
    ],
    "Interest Rate Risk": [
        ("The portfolio has {bond_pct:.1f}% in fixed-income instruments with meaningful "
         "duration. Rising interest rates would reduce bond prices, and high-multiple growth "
         "stocks are also rate-sensitive via discounted cash flow valuations.",
         None),
    ],
    "Liquidity Risk": [
        ("Several positions ({illiquid_tickers}) trade with lower average daily volume or "
         "are small-cap names. In a forced-liquidation scenario or market stress, bid-ask "
         "spreads widen and exits at fair value become difficult.",
         None),
    ],
    "Geographic Risk": [
        ("The portfolio has {intl_pct:.1f}% exposure to international or emerging-market "
         "assets. Concentrated geographic exposure introduces currency risk, geopolitical "
         "uncertainty, and regulatory divergence beyond domestic market risk.",
         None),
    ],
    "Currency Risk": [
        ("{intl_pct:.1f}% of the portfolio is denominated in or economically tied to "
         "non-USD currencies. USD strengthening reduces the dollar value of international "
         "returns, acting as a hidden drag on performance.",
         None),
    ],
    "Dividend/Income Risk": [
        ("The portfolio relies on dividend-paying equities and fixed-income for {income_pct:.1f}% "
         "of its allocation. Dividend cuts during recessions or rate-driven bond price "
         "declines can disrupt expected income streams.",
         None),
    ],
}

FACTOR_NAMES = list(FACTOR_TEMPLATES.keys())

MITIGATION_TEMPLATES = {
    "immediate": [
        ("The portfolio's {risk_desc} creates near-term drawdown risk that exceeds acceptable "
         "thresholds. Immediate action is needed to prevent compounding losses.",
         "Reduce the largest overweight position ({top_ticker}) to no more than 10% of "
         "portfolio value by trimming into strength or using covered calls to de-risk."),
        ("Critical concentration in {max_sec} leaves the portfolio dangerously exposed to "
         "a single sector correction. This warrants urgent rebalancing.",
         "Sell down {max_sec} exposure from {max_sec_w:.1f}% to below 30% by rotating "
         "proceeds into broad-market ETFs (e.g., VTI or SPY) to restore balance immediately."),
    ],
    "short-term": [
        ("The volatility and beta profile of the portfolio ({port_beta:.2f} beta) will "
         "amplify losses in a market correction. Hedging or diversification should be "
         "implemented within the next 1-3 months.",
         "Add low-correlation defensive holdings (e.g., XLP, XLU, or BND) targeting "
         "at least 15% in bonds/defensive equities to dampen portfolio volatility."),
        ("Valuation risk from stretched P/E multiples warrants gradual de-risking before "
         "earnings season or Fed rate decisions.",
         "Rotate a portion of high-multiple growth positions into value-tilted ETFs "
         "(e.g., VTV, SCHD) to reduce sensitivity to multiple compression over 1-3 months."),
        ("Geographic and currency concentrations should be rebalanced to avoid outsized "
         "macro-driven drawdowns.",
         "Reduce single-country international exposure and add a hedged international fund "
         "to manage currency drag. Target no more than 15% in any single foreign market."),
    ],
    "long-term": [
        ("Improving overall diversification across asset classes, sectors, and geographies "
         "will compound risk-adjusted returns over multi-year horizons.",
         "Implement a systematic rebalancing policy (e.g., quarterly or ±5% drift triggers) "
         "to maintain target allocations and prevent concentration from re-accumulating."),
        ("Building an income buffer through dividend-paying equities and short-duration bonds "
         "reduces reliance on capital appreciation in volatile markets.",
         "Gradually allocate 10-15% to dividend-growth ETFs (e.g., SCHD, VIG) and short "
         "duration bonds (SHY, GOVT) to improve income stability over the next 12 months."),
        ("Liquidity constraints from illiquid small-cap holdings limit tactical flexibility "
         "in market dislocations.",
         "Transition small-cap single-name positions into IWM or VB over the next 6-12 "
         "months to maintain small-cap exposure with improved liquidity."),
    ],
}

SUMMARY_TEMPLATES = {
    "low": [
        "This portfolio demonstrates strong risk management with well-diversified holdings "
        "across sectors and asset classes. Concentration and volatility metrics are within "
        "acceptable ranges, and no immediate rebalancing is required.",
        "The portfolio exhibits low overall risk, with balanced sector exposure and "
        "conservative beta. Incremental improvements to international diversification "
        "would further strengthen the risk profile.",
    ],
    "moderate": [
        "The portfolio carries moderate risk driven primarily by {primary_risk}. "
        "While not immediately concerning, targeted rebalancing over the next quarter "
        "would improve the risk-adjusted return profile.",
        "Overall risk is manageable but elevated in {primary_risk}. The portfolio "
        "benefits from reasonable diversification, though sector concentration warrants "
        "monitoring and measured position trimming.",
    ],
    "high": [
        "The portfolio has a high overall risk profile, dominated by {primary_risk} "
        "and amplified by correlated holdings. Meaningful rebalancing is recommended "
        "in the near term to reduce tail-risk exposure.",
        "Significant risk concentration in {primary_risk} creates meaningful drawdown "
        "potential. The portfolio needs active de-risking; the current allocation is "
        "inconsistent with a balanced long-term investment strategy.",
    ],
    "critical": [
        "The portfolio is critically over-concentrated and carries extreme risk. "
        "{primary_risk} dominates the allocation, leaving virtually no downside protection. "
        "Immediate action is required to prevent catastrophic losses in a downturn.",
        "Critical risk levels detected across multiple dimensions, primarily {primary_risk}. "
        "The current portfolio construction is unsuitable for most risk tolerances and "
        "requires urgent and substantial restructuring.",
    ],
}

# ── Score distribution targets ────────────────────────────────────────────────
# 15% low (1-3), 35% moderate (4-5), 35% high (6-7), 15% critical (8-10)
OVERALL_SCORE_DISTRIBUTION = (
    [(1, 0.05), (2, 0.05), (3, 0.05)] +   # low    15%
    [(4, 0.175), (5, 0.175)] +             # mod    35%
    [(6, 0.175), (7, 0.175)] +             # high   35%
    [(8, 0.05), (9, 0.05), (10, 0.05)]    # crit   15%
)

SCORES_POOL = []
WEIGHTS_POOL = []
for s, w in OVERALL_SCORE_DISTRIBUTION:
    SCORES_POOL.append(s)
    WEIGHTS_POOL.append(w)


def pick_overall_score() -> int:
    return random.choices(SCORES_POOL, weights=WEIGHTS_POOL, k=1)[0]


def factor_score_for_overall(overall: int) -> int:
    """Return a factor score that is plausibly near the overall score (±2)."""
    lo = max(1, overall - 2)
    hi = min(10, overall + 2)
    return random.randint(lo, hi)


def _compute_metrics(portfolio: dict) -> dict:
    holdings = portfolio["holdings"]
    sorted_h = sorted(holdings, key=lambda x: -x["weight"])
    sector_map: dict[str, float] = {}
    for h in holdings:
        sector_map[h["sector"]] = sector_map.get(h["sector"], 0) + h["weight"]

    port_beta = round(sum(h["weight"] / 100 * h["beta"] for h in holdings), 2)
    weighted_vol = round(sum(h["weight"] / 100 * h["vol_30d"] for h in holdings), 1)
    top2 = round(sorted_h[0]["weight"] + (sorted_h[1]["weight"] if len(sorted_h) > 1 else 0), 1)
    max_sec = max(sector_map.items(), key=lambda x: x[1])
    bond_pct = round(sector_map.get("Bonds", 0), 1)
    intl_pct = round(sector_map.get("International", 0) + sector_map.get("ETFs", 0) * 0.3, 1)
    income_pct = round(bond_pct + sector_map.get("Consumer Staples", 0) +
                       sector_map.get("Utilities", 0) + sector_map.get("Real Estate", 0), 1)

    high_pe = [h for h in holdings if h["pe"] > 40]
    high_pe_tickers = ", ".join(h["ticker"] for h in high_pe[:3]) if high_pe else "none flagged"

    spec_tickers = [h["ticker"] for h in holdings if h["sector"] == "Speculative"]
    illiquid_tickers = ", ".join(spec_tickers[:3]) if spec_tickers else sorted_h[-1]["ticker"]

    corr_sectors = list(set(h["sector"] for h in sorted_h[:4]))[:3]
    corr_sectors_str = ", ".join(corr_sectors)

    top_ticker = sorted_h[0]["ticker"]

    conc_desc = "severe" if top2 > 60 else "moderate" if top2 > 40 else "mild"
    vol_desc = ("This is significantly above the ~14% long-run S&P 500 annualized volatility."
                if weighted_vol > 30 else
                "This is modestly elevated relative to a passive index allocation.")

    # risk_desc: concise phrase describing the dominant risk for mitigation templates
    _max_sec_w = round(max_sec[1], 1)
    if _max_sec_w > 50:
        risk_desc = f"heavy {max_sec[0]} concentration ({_max_sec_w:.0f}%)"
    elif top2 > 50:
        risk_desc = f"extreme top-2 concentration ({top2:.0f}%)"
    elif weighted_vol > 35:
        risk_desc = f"elevated volatility ({weighted_vol:.0f}%)"
    elif port_beta > 1.3:
        risk_desc = f"high beta ({port_beta:.2f})"
    else:
        risk_desc = f"sector concentration in {max_sec[0]} ({_max_sec_w:.0f}%)"

    return {
        "port_beta": port_beta,
        "weighted_vol": weighted_vol,
        "top2": top2,
        "max_sec": max_sec[0],
        "max_sec_w": round(max_sec[1], 1),
        "bond_pct": bond_pct,
        "intl_pct": intl_pct,
        "income_pct": income_pct,
        "high_pe_tickers": high_pe_tickers,
        "illiquid_tickers": illiquid_tickers,
        "corr_sectors": corr_sectors_str,
        "top_ticker": top_ticker,
        "conc_desc": conc_desc,
        "vol_desc": vol_desc,
        "risk_desc": risk_desc,
    }


def _build_factor(name: str, metrics: dict, overall_score: int) -> dict:
    score = factor_score_for_overall(overall_score)
    level = score_to_level(score)
    tmpl = FACTOR_TEMPLATES[name][0][0]
    reasoning = tmpl.format(**metrics)
    return {
        "name": name,
        "reasoning": reasoning,
        "score": score,
        "level": level,
    }


def _build_mitigation(priority: str, metrics: dict) -> dict:
    templates = MITIGATION_TEMPLATES[priority]
    tmpl_reason, tmpl_action = random.choice(templates)
    impact = random.choice(["significant", "moderate", "minor"])
    # High-priority mitigations are more likely to have significant impact
    if priority == "immediate":
        impact = random.choices(["significant", "moderate"], weights=[0.7, 0.3])[0]
    elif priority == "short-term":
        impact = random.choices(["significant", "moderate", "minor"], weights=[0.4, 0.4, 0.2])[0]
    reasoning = tmpl_reason.format(**metrics)
    action = tmpl_action.format(**metrics)
    return {
        "reasoning": reasoning,
        "priority": priority,
        "action": action,
        "expectedImpact": impact,
    }


def _pick_factors(overall_score: int, metrics: dict) -> list[dict]:
    """Pick 4-7 risk factors relevant to the portfolio."""
    # Always include core 3
    core = ["Concentration Risk", "Sector Exposure Risk", "Volatility Risk"]
    extra_pool = [f for f in FACTOR_NAMES if f not in core]

    # Add factors based on portfolio characteristics
    relevant_extra = []
    if metrics["bond_pct"] > 10:
        relevant_extra.append("Interest Rate Risk")
        relevant_extra.append("Dividend/Income Risk")
    if metrics["intl_pct"] > 10:
        relevant_extra.append("Geographic Risk")
        relevant_extra.append("Currency Risk")
    if metrics["illiquid_tickers"] != metrics["top_ticker"]:
        relevant_extra.append("Liquidity Risk")
    relevant_extra.append("Correlation Risk")
    relevant_extra.append("Valuation Risk")

    # Remove duplicates, pick a few
    relevant_extra = list(dict.fromkeys(relevant_extra))
    num_extra = random.randint(1, min(4, len(relevant_extra)))
    chosen_extra = random.sample(relevant_extra, k=num_extra)
    chosen_factors = core + chosen_extra
    return [_build_factor(f, metrics, overall_score) for f in chosen_factors]


def _pick_mitigations(overall_score: int, metrics: dict) -> list[dict]:
    """Pick 3-5 mitigations weighted by urgency given risk level."""
    if overall_score >= 8:
        priority_choices = ["immediate", "immediate", "short-term", "short-term", "long-term"]
    elif overall_score >= 6:
        priority_choices = ["immediate", "short-term", "short-term", "long-term", "long-term"]
    elif overall_score >= 4:
        priority_choices = ["short-term", "short-term", "long-term", "long-term"]
    else:
        priority_choices = ["long-term", "long-term", "short-term"]

    n = random.randint(3, min(5, len(priority_choices)))
    priorities = priority_choices[:n]
    return [_build_mitigation(p, metrics) for p in priorities]


def _risk_desc(factors: list[dict]) -> str:
    """Return the name of the highest-scoring factor."""
    return max(factors, key=lambda f: f["score"])["name"]


def generate_sample(overall_score: int) -> list:
    """Generate one complete [system, user, assistant] training sample."""
    # Pick archetype
    archetype_fn = random.choice([
        tech_heavy_portfolio,
        balanced_moderate_portfolio,
        conservative_income_portfolio,
        concentrated_portfolio,
        diversified_large_portfolio,
        speculative_portfolio,
        international_heavy_portfolio,
        sector_bet_portfolio,
    ])
    total_value = random.choice([
        random.uniform(50_000, 200_000),    # small retail
        random.uniform(200_000, 1_000_000), # affluent
        random.uniform(1_000_000, 10_000_000),  # HNW
        random.uniform(10_000_000, 50_000_000), # UHNW
    ])
    portfolio = archetype_fn(total_value)
    metrics = _compute_metrics(portfolio)

    # Build user message
    prompt_tmpl = random.choice(USER_PROMPTS)
    acct_type = random.choice(ACCOUNT_TYPES)
    portfolio_text = _format_portfolio_text(portfolio)
    user_content = f"{prompt_tmpl.format(acct_type=acct_type)}\n\n{portfolio_text}"

    # Build response
    overall_level = score_to_level(overall_score)
    factors = _pick_factors(overall_score, metrics)
    mitigations = _pick_mitigations(overall_score, metrics)
    primary_risk = _risk_desc(factors)

    summary_tmpl = random.choice(SUMMARY_TEMPLATES[overall_level])
    summary = summary_tmpl.format(primary_risk=primary_risk, **metrics)

    overall_reasoning = (
        f"Synthesizing all risk factors: concentration at {metrics['top2']:.1f}% in the top 2 "
        f"holdings, sector weight of {metrics['max_sec_w']:.1f}% in {metrics['max_sec']}, "
        f"portfolio beta of {metrics['port_beta']:.2f}, and weighted volatility of "
        f"{metrics['weighted_vol']:.1f}%. The dominant risk driver is {primary_risk}. "
        f"After weighting each factor by its portfolio impact, the overall risk level is "
        f"{overall_level}."
    )

    response = {
        "summary": summary,
        "factors": factors,
        "overallReasoning": overall_reasoning,
        "overallScore": overall_score,
        "overallLevel": overall_level,
        "mitigations": mitigations,
    }

    return [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": user_content},
        {"role": "assistant", "content": json.dumps(response, separators=(",", ":"))},
    ]


# ── Generate samples with controlled score distribution ───────────────────────
def generate_dataset(n: int) -> list[list]:
    samples = []
    for _ in range(n):
        score = pick_overall_score()
        samples.append(generate_sample(score))
    return samples


# ── Save ──────────────────────────────────────────────────────────────────────
output_dir = Path("data/risk-scoring")
output_dir.mkdir(parents=True, exist_ok=True)

train_samples = generate_dataset(200)
eval_samples = generate_dataset(20)

random.shuffle(train_samples)
random.shuffle(eval_samples)


def save_jsonl(samples: list, path: Path) -> None:
    with open(path, "w") as f:
        for s in samples:
            f.write(json.dumps(s) + "\n")


save_jsonl(train_samples, output_dir / "train.jsonl")
save_jsonl(eval_samples, output_dir / "eval.jsonl")

print(f"Generated {len(train_samples)} train samples -> {output_dir / 'train.jsonl'}")
print(f"Generated {len(eval_samples)} eval samples  -> {output_dir / 'eval.jsonl'}")

# ── Validation ────────────────────────────────────────────────────────────────
print("\nValidating samples...")

errors = []
score_dist: dict[str, int] = {"low": 0, "moderate": 0, "high": 0, "critical": 0}
all_samples = train_samples + eval_samples

for i, sample in enumerate(all_samples):
    # Structure check
    if len(sample) != 3:
        errors.append(f"Sample {i}: expected 3 elements, got {len(sample)}")
        continue
    sys_msg, user_msg, asst_msg = sample
    if sys_msg["role"] != "system":
        errors.append(f"Sample {i}: element 0 role is not 'system'")
    if user_msg["role"] != "user":
        errors.append(f"Sample {i}: element 1 role is not 'user'")
    if asst_msg["role"] != "assistant":
        errors.append(f"Sample {i}: element 2 role is not 'assistant'")

    # Parse assistant JSON
    try:
        resp = json.loads(asst_msg["content"])
    except json.JSONDecodeError as e:
        errors.append(f"Sample {i}: assistant content is not valid JSON: {e}")
        continue

    # Required keys
    for key in ["summary", "factors", "overallReasoning", "overallScore", "overallLevel", "mitigations"]:
        if key not in resp:
            errors.append(f"Sample {i}: missing key '{key}' in response")

    # Score/level mapping
    os_ = resp.get("overallScore", -1)
    ol_ = resp.get("overallLevel", "")
    expected_level = score_to_level(os_) if isinstance(os_, int) else "?"
    if ol_ != expected_level:
        errors.append(f"Sample {i}: overallScore={os_} but overallLevel='{ol_}' (expected '{expected_level}')")
    score_dist[ol_] = score_dist.get(ol_, 0) + 1

    # Factor score/level consistency
    for fi, factor in enumerate(resp.get("factors", [])):
        fs = factor.get("score", -1)
        fl = factor.get("level", "")
        expected_fl = score_to_level(fs) if isinstance(fs, int) and 1 <= fs <= 10 else "?"
        if fl != expected_fl:
            errors.append(f"Sample {i} factor {fi} '{factor.get('name')}': "
                          f"score={fs} but level='{fl}' (expected '{expected_fl}')")
        # Reasoning before score/level — check key order
        keys = list(factor.keys())
        if "reasoning" in keys and "score" in keys:
            if keys.index("reasoning") > keys.index("score"):
                errors.append(f"Sample {i} factor {fi}: 'reasoning' appears after 'score'")

    # Mitigation priority/impact values
    valid_priorities = {"immediate", "short-term", "long-term"}
    valid_impacts = {"significant", "moderate", "minor"}
    for mi, mit in enumerate(resp.get("mitigations", [])):
        if mit.get("priority") not in valid_priorities:
            errors.append(f"Sample {i} mitigation {mi}: invalid priority '{mit.get('priority')}'")
        if mit.get("expectedImpact") not in valid_impacts:
            errors.append(f"Sample {i} mitigation {mi}: invalid expectedImpact '{mit.get('expectedImpact')}'")

if errors:
    print(f"\nFAILED — {len(errors)} validation error(s):")
    for e in errors[:20]:
        print(f"  {e}")
    if len(errors) > 20:
        print(f"  ... and {len(errors) - 20} more")
else:
    print("All samples passed validation.")

# Stats
total = len(all_samples)
print(f"\nOverall score distribution ({total} total samples):")
for level in ["low", "moderate", "high", "critical"]:
    cnt = score_dist.get(level, 0)
    print(f"  {level:>10}: {cnt:>3} ({cnt / total * 100:.0f}%)")

# Spot-check 3 random samples
print("\nSpot-checking 3 random samples:")
for idx in random.sample(range(len(train_samples)), 3):
    s = train_samples[idx]
    resp = json.loads(s[2]["content"])
    print(f"  Sample {idx}: overallScore={resp['overallScore']} "
          f"overallLevel='{resp['overallLevel']}' factors={len(resp['factors'])} "
          f"mitigations={len(resp['mitigations'])}")

print("\nDone.")
