#!/usr/bin/env python3
"""
Generate JSONL training data for the portfolio drift detection adapter.

Produces diverse portfolio → drift analysis conversations for fine-tuning
Apple's Foundation Models on-device model.

Usage:
    python generate_portfolio_data.py --output ../data/portfolio-drift/train.jsonl --count 200
    python generate_portfolio_data.py --output ../data/portfolio-drift/eval.jsonl --count 20
"""

import argparse
import json
import random
from pathlib import Path

# --- Stock Universe ---
STOCKS = [
    ("AAPL", "Apple Inc."),
    ("MSFT", "Microsoft Corp."),
    ("GOOGL", "Alphabet Inc."),
    ("AMZN", "Amazon.com Inc."),
    ("NVDA", "NVIDIA Corp."),
    ("META", "Meta Platforms Inc."),
    ("TSLA", "Tesla Inc."),
    ("BRK.B", "Berkshire Hathaway"),
    ("JPM", "JPMorgan Chase & Co."),
    ("V", "Visa Inc."),
    ("JNJ", "Johnson & Johnson"),
    ("UNH", "UnitedHealth Group"),
    ("XOM", "Exxon Mobil Corp."),
    ("PG", "Procter & Gamble"),
    ("HD", "Home Depot Inc."),
    ("MA", "Mastercard Inc."),
    ("COST", "Costco Wholesale"),
    ("ABBV", "AbbVie Inc."),
    ("CRM", "Salesforce Inc."),
    ("PFE", "Pfizer Inc."),
]

ETFS = [
    ("SPY", "S&P 500 ETF"),
    ("QQQ", "Nasdaq-100 ETF"),
    ("VTI", "Vanguard Total Stock Market"),
    ("BND", "Vanguard Bond ETF"),
    ("VWO", "Vanguard EM ETF"),
    ("GLD", "SPDR Gold Trust"),
    ("IWM", "iShares Russell 2000"),
    ("VNQ", "Vanguard Real Estate ETF"),
    ("TLT", "iShares 20+ Year Treasury"),
    ("AGG", "iShares Core Aggregate Bond"),
]

ACCOUNT_TYPES = ["all", "retirement", "taxable"]

USER_PROMPTS = [
    "Analyze my {account} portfolio for drift from target allocations.",
    "Check if my {account} portfolio needs rebalancing.",
    "How has my {account} portfolio drifted from its targets?",
    "Is my {account} portfolio allocation still on track?",
    "Review my {account} portfolio drift and suggest rebalancing actions.",
    "What's the current drift status of my {account} holdings?",
    "Do I need to rebalance my {account} portfolio?",
    "Give me a drift analysis for my {account} portfolio.",
    "Assess whether my {account} portfolio is aligned with target allocations.",
    "Show me which holdings in my {account} portfolio are off-target.",
]

SYSTEM_INSTRUCTION = (
    "You are an on-device investment portfolio analyzer. "
    "Analyze portfolio holdings for drift from target allocations. "
    "Classify each holding as over-allocated, under-allocated, or on-target "
    "(within ±1% of target). Calculate drift percentages and recommend "
    "rebalancing actions. Consider tax implications for sells. "
    "Be concise but thorough."
)


def generate_portfolio(num_holdings: int = 7) -> list:
    """Generate a random portfolio with holdings and targets."""
    all_securities = STOCKS + ETFS
    selected = random.sample(all_securities, min(num_holdings, len(all_securities)))

    # Generate target allocations that sum to 100
    raw_targets = [random.uniform(3, 30) for _ in selected]
    total = sum(raw_targets)
    targets = [round(t / total * 100, 1) for t in raw_targets]
    # Fix rounding to ensure sum is 100
    diff = 100.0 - sum(targets)
    targets[0] = round(targets[0] + diff, 1)

    # Generate current allocations with varying drift
    holdings = []
    current_allocs = []
    for i, (ticker, name) in enumerate(selected):
        target = targets[i]
        # Random drift: some on-target, some drifted
        drift_type = random.choices(
            ["none", "small", "moderate", "large"],
            weights=[0.3, 0.3, 0.25, 0.15],
        )[0]
        if drift_type == "none":
            drift = random.uniform(-0.5, 0.5)
        elif drift_type == "small":
            drift = random.uniform(-3, 3)
        elif drift_type == "moderate":
            drift = random.uniform(-7, 7)
        else:
            drift = random.uniform(-12, 12)

        current = max(0.5, round(target + drift, 1))
        current_allocs.append(current)

    # Normalize current allocations to sum to 100
    total_current = sum(current_allocs)
    current_allocs = [round(c / total_current * 100, 1) for c in current_allocs]
    diff = 100.0 - sum(current_allocs)
    current_allocs[0] = round(current_allocs[0] + diff, 1)

    for i, (ticker, name) in enumerate(selected):
        holdings.append({
            "ticker": ticker,
            "company": name,
            "current": current_allocs[i],
            "target": targets[i],
        })

    return holdings


def classify_drift(current: float, target: float) -> tuple[str, str]:
    """Classify drift status and generate reasoning."""
    drift = round(current - target, 1)
    abs_drift = abs(drift)

    if abs_drift <= 1.0:
        status = "on-target"
        reasoning = f"Within acceptable range at {current:.1f}% vs {target:.1f}% target"
    elif drift > 0:
        status = "over-allocated"
        if abs_drift > 5:
            reasoning = f"Significantly over target at {current:.1f}% vs {target:.1f}% target, {abs_drift:.1f}% above allocation"
        else:
            reasoning = f"Moderately above target at {current:.1f}% vs {target:.1f}% target"
    else:
        status = "under-allocated"
        if abs_drift > 5:
            reasoning = f"Significantly under target at {current:.1f}% vs {target:.1f}% target, {abs_drift:.1f}% below allocation"
        else:
            reasoning = f"Moderately below target at {current:.1f}% vs {target:.1f}% target"

    return status, reasoning


def generate_action(ticker: str, status: str, drift: float) -> dict:
    """Generate rebalancing action for a drifted holding."""
    abs_drift = abs(drift)
    if abs_drift <= 1.0:
        return {
            "ticker": ticker,
            "reasoning": "No action needed, allocation is within target range",
            "action": "hold",
            "adjustmentPercentage": 0.0,
        }

    if drift > 0:
        reasoning_options = [
            f"Reduce position by {abs_drift:.1f}% to return to target allocation",
            f"Consider selling to bring allocation back to target. Check for tax-loss harvesting opportunities",
            f"Trim position to rebalance. If in taxable account, consider capital gains impact",
        ]
        return {
            "ticker": ticker,
            "reasoning": random.choice(reasoning_options),
            "action": "sell",
            "adjustmentPercentage": round(abs_drift, 1),
        }
    else:
        reasoning_options = [
            f"Increase position by {abs_drift:.1f}% to reach target allocation",
            f"Buy additional shares to close the {abs_drift:.1f}% gap from target",
            f"Add to position during next rebalancing cycle",
        ]
        return {
            "ticker": ticker,
            "reasoning": random.choice(reasoning_options),
            "action": "buy",
            "adjustmentPercentage": round(abs_drift, 1),
        }


def generate_summary(analyses: list[dict], actions: list[dict]) -> str:
    """Generate a portfolio summary."""
    over = sum(1 for a in analyses if a["status"] == "over-allocated")
    under = sum(1 for a in analyses if a["status"] == "under-allocated")
    on_target = sum(1 for a in analyses if a["status"] == "on-target")
    total = len(analyses)

    max_drift = max(abs(a["driftPercentage"]) for a in analyses)
    sells = sum(1 for a in actions if a["action"] == "sell")
    buys = sum(1 for a in actions if a["action"] == "buy")

    summaries = []
    if on_target == total:
        summaries.append("Portfolio is well-balanced with all holdings within target ranges. No rebalancing needed at this time.")
    elif max_drift > 8:
        summaries.append(f"Portfolio has significant drift requiring attention. {over} holdings are over-allocated and {under} are under-allocated, with maximum drift of {max_drift:.1f}%.")
    elif max_drift > 4:
        summaries.append(f"Portfolio shows moderate drift. {over + under} of {total} holdings have drifted from targets. Consider rebalancing {sells} sell{'s' if sells != 1 else ''} and {buys} buy{'s' if buys != 1 else ''}.")
    else:
        summaries.append(f"Portfolio is mostly aligned with targets. Minor drift detected in {over + under} holdings. {on_target} of {total} holdings are on-target.")

    return random.choice(summaries) if len(summaries) == 1 else summaries[0]


def generate_tool_call_data(holdings: list[dict], account_type: str) -> str:
    """Generate the portfolio data string as a tool would return it."""
    header = f"Portfolio Holdings ({account_type} accounts):\n\n"
    header += "| Ticker | Company | Current % | Target % |\n"
    header += "|--------|---------|-----------|----------|\n"
    for h in holdings:
        header += f"| {h['ticker']:<6} | {h['company']:<23} | {h['current']:<9.1f} | {h['target']:<8.1f} |\n"

    total_value = random.randint(50000, 2000000)
    months_ago = random.randint(1, 18)
    header += f"\nTotal portfolio value: ${total_value:,}\n"
    header += f"Last rebalanced: {2025 + (months_ago > 12)}-{(12 - months_ago % 12):02d}-{random.randint(1,28):02d}\n"
    return header


def generate_sample(seed=None) -> dict:
    """Generate a single training sample."""
    if seed is not None:
        random.seed(seed)

    account_type = random.choice(ACCOUNT_TYPES)
    num_holdings = random.randint(4, 10)
    holdings = generate_portfolio(num_holdings)

    # Build drift report
    analyses = []
    actions = []
    for h in holdings:
        drift = round(h["current"] - h["target"], 1)
        status, reasoning = classify_drift(h["current"], h["target"])
        analyses.append({
            "ticker": h["ticker"],
            "reasoning": reasoning,
            "status": status,
            "driftPercentage": drift,
        })
        action = generate_action(h["ticker"], status, drift)
        if action:
            actions.append(action)

    # Only include non-hold actions in the response for brevity
    meaningful_actions = [a for a in actions if a["action"] != "hold"]
    if not meaningful_actions:
        meaningful_actions = actions[:1]  # Keep at least one

    summary = generate_summary(analyses, meaningful_actions)

    report = {
        "summary": summary,
        "analyses": analyses,
        "actions": meaningful_actions,
    }

    # Build conversational messages
    user_prompt = random.choice(USER_PROMPTS).format(account=account_type)
    portfolio_data = generate_tool_call_data(holdings, account_type)

    messages = [
        {"role": "system", "content": SYSTEM_INSTRUCTION},
        {"role": "user", "content": user_prompt},
        {"role": "assistant", "content": json.dumps(report, indent=None)},
    ]

    return {"messages": messages}


def main():
    parser = argparse.ArgumentParser(description="Generate portfolio drift training data")
    parser.add_argument("--output", type=str, required=True, help="Output JSONL file path")
    parser.add_argument("--count", type=int, default=200, help="Number of samples to generate")
    parser.add_argument("--seed", type=int, default=42, help="Random seed for reproducibility")
    args = parser.parse_args()

    random.seed(args.seed)
    output_path = Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)

    samples = []
    for i in range(args.count):
        sample = generate_sample()
        samples.append(sample)

    with open(output_path, "w") as f:
        for sample in samples:
            f.write(json.dumps(sample) + "\n")

    print(f"Generated {args.count} samples → {output_path}")

    # Print stats
    total_analyses = sum(
        len(json.loads(s["messages"][2]["content"])["analyses"])
        for s in samples
    )
    print(f"Total holding analyses: {total_analyses}")
    print(f"Average holdings per sample: {total_analyses / args.count:.1f}")


if __name__ == "__main__":
    main()
