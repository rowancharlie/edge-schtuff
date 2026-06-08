import json
import random
import math
from pathlib import Path

random.seed(42)

SYSTEM_PROMPT = "You are an on-device investment portfolio analyzer. Analyze portfolio holdings for drift from target allocations. Classify each holding as over-allocated, under-allocated, or on-target (within ±1% of target). Calculate drift percentages and recommend rebalancing actions. Consider tax implications for sells. Be concise but thorough."

# Expanded ticker universe
TICKERS = [
    "AAPL", "MSFT", "GOOGL", "AMZN", "NVDA", "META", "TSLA", "BRK.B", "JPM", "V",
    "JNJ", "UNH", "PG", "HD", "MA", "DIS", "PFE", "ABBV", "KO", "PEP",
    "MRK", "CSCO", "INTC", "AMD", "NFLX", "ADBE", "CRM", "ORCL", "QCOM", "TXN",
    "SPY", "QQQ", "VTI", "VOO", "IWM", "VEA", "VWO", "EFA", "IEMG", "SCHF",
    "BND", "AGG", "TLT", "IEF", "VCIT", "LQD", "HYG", "TIP", "SHY", "GOVT",
    "GLD", "SLV", "XLE", "XLF", "XLK", "XLV", "XLI", "XLP", "XLU", "XLRE",
    "VNQ", "SCHD", "DVY", "VIG", "NOBL", "WMT", "COST", "LOW", "NKE", "SBUX",
    "BA", "CAT", "MMM", "GE", "HON", "LMT", "RTX", "UPS", "FDX", "DE"
]

# Expanded user prompt templates (60+ unique)
USER_PROMPTS = [
    "Give me a drift analysis for my {acct_type} portfolio.",
    "Do I need to rebalance my {acct_type} portfolio?",
    "Analyze my {acct_type} portfolio for drift from target allocations.",
    "Review my {acct_type} portfolio drift and suggest rebalancing actions.",
    "Check my portfolio drift.",
    "How's my {acct_type} portfolio doing against targets?",
    "Show me where my portfolio has drifted.",
    "Run a drift check on my holdings.",
    "What positions need rebalancing in my {acct_type} account?",
    "Analyze drift for my investment portfolio.",
    "Is my portfolio still balanced?",
    "Which holdings are off-target in my {acct_type} portfolio?",
    "Give me a rebalancing report for my holdings.",
    "Check if any positions need adjustment.",
    "My portfolio might need rebalancing, can you check?",
    "Analyze the allocation drift in my {acct_type} account.",
    "How far have my holdings drifted from their targets?",
    "Run a portfolio health check on my allocations.",
    "What's the drift status of my {acct_type} portfolio?",
    "Tell me which positions are over or under their targets.",
    "I'd like a drift report for my {acct_type} holdings.",
    "Are any of my positions significantly off-target?",
    "Check my {acct_type} portfolio for any allocation issues.",
    "Give me a quick drift analysis.",
    "Should I rebalance anything in my portfolio right now?",
    "What does my portfolio drift look like?",
    "Analyze my current allocations vs targets.",
    "Report on my {acct_type} portfolio's drift status.",
    "Which of my holdings need attention?",
    "How misaligned is my portfolio from the target allocation?",
    "Can you check if my {acct_type} portfolio needs rebalancing?",
    "Look at my portfolio allocations and tell me what's off.",
    "Run a rebalancing analysis on my {acct_type} account.",
    "What trades would bring my portfolio back to target?",
    "Show me the over-allocated and under-allocated positions.",
    "Drift check please.",
    "Analyze my allocation drift and recommend trades.",
    "How's my portfolio allocation looking?",
    "Check my portfolio against target weights.",
    "What's out of balance in my holdings?",
    "Give me a complete drift analysis with rebalancing suggestions.",
    "I want to see how my {acct_type} portfolio has drifted.",
    "Provide a drift report with buy/sell recommendations.",
    "Are my allocations still on track?",
    "Which positions should I trim or add to?",
    "Analyze my {acct_type} portfolio and suggest trades to rebalance.",
    "How much has my portfolio drifted from the plan?",
    "Run drift detection on my current holdings.",
    "What rebalancing moves should I make?",
    "Check allocation drift for all my holdings.",
    "My portfolio needs a checkup — analyze the drift.",
    "Compare my current allocations to target and recommend changes.",
    "Evaluate my {acct_type} portfolio for drift.",
    "Give me a breakdown of which positions are off-target.",
    "Assess my portfolio drift and tax-efficient rebalancing options.",
    "Quick rebalancing check on my {acct_type} portfolio.",
    "What's the current drift in my portfolio?",
    "Analyze holdings drift and suggest adjustments.",
    "I need a drift analysis — what should I buy or sell?",
    "Review my allocations and flag anything that needs rebalancing.",
    "Check if my {acct_type} portfolio is within tolerance.",
]

ACCOUNT_TYPES = ["taxable", "IRA", "Roth IRA", "401k", "brokerage", "retirement", "joint", "trust"]

# Tax-aware reasoning templates
SELL_REASONING = [
    "Reduce position by {pct:.1f}% to return to target allocation",
    "Trim position to rebalance. If in taxable account, consider capital gains impact",
    "Consider selling to bring allocation back to target. Check for tax-loss harvesting opportunities",
    "Sell {pct:.1f}% to rebalance. Long-term gains qualify for preferential tax rates",
    "Trim by {pct:.1f}%. Consider spreading sells across tax years to minimize impact",
    "Reduce overweight position. If held less than 1 year, short-term gains apply",
    "Sell to rebalance. Pair with tax-loss harvesting on underperforming positions",
    "Trim position by {pct:.1f}% to return to target. Consider tax lot selection for optimal tax treatment",
]

BUY_REASONING = [
    "Add to position during next rebalancing cycle",
    "Increase position by {pct:.1f}% to reach target allocation",
    "Buy additional shares to close the {pct:.1f}% gap from target",
    "Increase allocation by {pct:.1f}%. Consider dollar-cost averaging over several weeks",
    "Add {pct:.1f}% to reach target. Use proceeds from trimmed overweight positions",
    "Buy to close the gap. Consider using new contributions rather than selling other positions",
    "Increase position to target. Good opportunity to add at current levels",
]

# Reasoning templates for analyses
OVER_REASONING = [
    "Moderately above target at {curr:.1f}% vs {tgt:.1f}% target",
    "Significantly over target at {curr:.1f}% vs {tgt:.1f}% target, {drift:.1f}% above allocation",
    "Above target allocation at {curr:.1f}% vs {tgt:.1f}% target",
    "Overweight by {drift:.1f}% — current {curr:.1f}% exceeds {tgt:.1f}% target",
    "Over-allocated at {curr:.1f}% compared to {tgt:.1f}% target",
]

UNDER_REASONING = [
    "Moderately below target at {curr:.1f}% vs {tgt:.1f}% target",
    "Significantly under target at {curr:.1f}% vs {tgt:.1f}% target, {drift:.1f}% below allocation",
    "Below target allocation at {curr:.1f}% vs {tgt:.1f}% target",
    "Underweight by {drift:.1f}% — current {curr:.1f}% vs {tgt:.1f}% target",
    "Under-allocated at {curr:.1f}% compared to {tgt:.1f}% target",
]

ON_TARGET_REASONING = [
    "Within acceptable range at {curr:.1f}% vs {tgt:.1f}% target",
    "On target at {curr:.1f}% vs {tgt:.1f}% target, drift within ±1% threshold",
    "Close to target — {curr:.1f}% vs {tgt:.1f}% target",
    "Holding steady near target at {curr:.1f}% vs {tgt:.1f}% target",
    "Within tolerance at {curr:.1f}% compared to {tgt:.1f}% target",
]


def generate_portfolio(num_holdings):
    """Generate a random portfolio with targets and current allocations."""
    tickers = random.sample(TICKERS, num_holdings)
    
    # Generate target allocations that sum to 100
    raw_targets = [random.uniform(2, 30) for _ in range(num_holdings)]
    total = sum(raw_targets)
    targets = [round(t / total * 100, 1) for t in raw_targets]
    # Fix rounding to sum to 100
    diff = round(100 - sum(targets), 1)
    targets[0] = round(targets[0] + diff, 1)
    
    holdings = []
    for i, ticker in enumerate(tickers):
        target = targets[i]
        
        # Generate drift with intentional distribution:
        # ~30% on-target (within ±1%), ~35% over, ~35% under
        roll = random.random()
        if roll < 0.30:
            # On-target: drift between -1.0 and +1.0
            drift = round(random.uniform(-0.9, 0.9), 1)
        elif roll < 0.50:
            # Boundary cases (critical for learning ±1% rule)
            drift = round(random.choice([
                random.uniform(0.9, 1.1),   # right at +1%
                random.uniform(-1.1, -0.9), # right at -1%
                random.uniform(1.0, 1.5),   # just over +1%
                random.uniform(-1.5, -1.0), # just under -1%
            ]), 1)
        elif roll < 0.75:
            # Over-allocated: positive drift > 1%
            drift = round(random.uniform(1.1, 8.0), 1)
        else:
            # Under-allocated: negative drift < -1%
            drift = round(random.uniform(-8.0, -1.1), 1)
        
        current = round(target + drift, 1)
        if current < 0.1:
            current = 0.1
            drift = round(current - target, 1)
        
        # Classify based on ±1% threshold
        if drift > 1.0:
            status = "over-allocated"
        elif drift < -1.0:
            status = "under-allocated"
        else:
            status = "on-target"
        
        holdings.append({
            "ticker": ticker,
            "target": target,
            "current": current,
            "drift": drift,
            "status": status,
        })
    
    return holdings


def generate_sample():
    """Generate one complete training sample."""
    num_holdings = random.choice([4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 10, 10, 12, 14, 16, 18])
    holdings = generate_portfolio(num_holdings)
    
    # Build user prompt
    prompt_template = random.choice(USER_PROMPTS)
    acct_type = random.choice(ACCOUNT_TYPES)
    user_content = prompt_template.format(acct_type=acct_type)
    
    # Build analyses
    analyses = []
    for h in holdings:
        if h["status"] == "over-allocated":
            reasoning = random.choice(OVER_REASONING).format(
                curr=h["current"], tgt=h["target"], drift=abs(h["drift"])
            )
        elif h["status"] == "under-allocated":
            reasoning = random.choice(UNDER_REASONING).format(
                curr=h["current"], tgt=h["target"], drift=abs(h["drift"])
            )
        else:
            reasoning = random.choice(ON_TARGET_REASONING).format(
                curr=h["current"], tgt=h["target"]
            )
        
        analyses.append({
            "ticker": h["ticker"],
            "reasoning": reasoning,
            "status": h["status"],
            "driftPercentage": h["drift"],
        })
    
    # Build actions (only for holdings that drifted beyond ±1%)
    actions = []
    for h in holdings:
        if h["status"] == "on-target":
            continue
        pct = abs(h["drift"])
        if h["status"] == "over-allocated":
            reasoning = random.choice(SELL_REASONING).format(pct=pct)
            actions.append({
                "ticker": h["ticker"],
                "reasoning": reasoning,
                "action": "sell",
                "adjustmentPercentage": pct,
            })
        else:
            reasoning = random.choice(BUY_REASONING).format(pct=pct)
            actions.append({
                "ticker": h["ticker"],
                "reasoning": reasoning,
                "action": "buy",
                "adjustmentPercentage": pct,
            })
    
    # Build summary
    on_target_count = sum(1 for h in holdings if h["status"] == "on-target")
    drifted_count = len(holdings) - on_target_count
    sell_count = sum(1 for a in actions if a["action"] == "sell")
    buy_count = sum(1 for a in actions if a["action"] == "buy")
    
    if drifted_count == 0:
        summary = f"Portfolio is well-balanced. All {len(holdings)} holdings are within ±1% of targets. No rebalancing needed."
    elif drifted_count <= 2:
        summary = f"Portfolio is mostly aligned with targets. Minor drift detected in {drifted_count} holdings. {on_target_count} of {len(holdings)} holdings are on-target."
    elif drifted_count <= len(holdings) // 2:
        summary = f"Portfolio shows moderate drift. {drifted_count} of {len(holdings)} holdings have drifted from targets. Consider rebalancing {sell_count} sells and {buy_count} buys."
    else:
        summary = f"Portfolio has significant drift requiring attention. {drifted_count} of {len(holdings)} holdings have drifted more than 1% from targets. Recommend rebalancing with {sell_count} sells and {buy_count} buys."
    
    response = {
        "summary": summary,
        "analyses": analyses,
        "actions": actions,
    }
    
    return [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": user_content},
        {"role": "assistant", "content": json.dumps(response, separators=(", ", ": "))},
    ]


# Generate 500 total samples
all_samples = []
for _ in range(500):
    all_samples.append(generate_sample())

# Shuffle
random.shuffle(all_samples)

# Split 80/10/10
train_samples = all_samples[:400]
val_samples = all_samples[400:450]
test_samples = all_samples[450:]

# Save
output_dir = Path("data/portfolio-drift-mk2")
output_dir.mkdir(parents=True, exist_ok=True)

def save_jsonl(samples, path):
    with open(path, "w") as f:
        for s in samples:
            f.write(json.dumps(s) + "\n")

save_jsonl(train_samples, output_dir / "train.jsonl")
save_jsonl(val_samples, output_dir / "val.jsonl")
save_jsonl(test_samples, output_dir / "test.jsonl")

print(f"✅ Generated 500 samples:")
print(f"   Train: {len(train_samples)} → {output_dir / 'train.jsonl'}")
print(f"   Val:   {len(val_samples)} → {output_dir / 'val.jsonl'}")
print(f"   Test:  {len(test_samples)} → {output_dir / 'test.jsonl'}")

# Stats
all_analyses = []
for s in all_samples:
    resp = json.loads(s[2]["content"])
    for a in resp["analyses"]:
        all_analyses.append(a)

statuses = {}
for a in all_analyses:
    statuses[a["status"]] = statuses.get(a["status"], 0) + 1

print(f"\n📊 Classification distribution:")
total_a = len(all_analyses)
for status, count in sorted(statuses.items()):
    print(f"   {status}: {count} ({count/total_a*100:.0f}%)")

# Boundary cases (drift between 0.9 and 1.1 or -1.1 and -0.9)
boundary = sum(1 for a in all_analyses if 0.9 <= abs(a["driftPercentage"]) <= 1.1)
print(f"\n   Boundary cases (|drift| 0.9-1.1%): {boundary} ({boundary/total_a*100:.0f}%)")

# Unique prompts
unique_prompts = set(s[1]["content"] for s in all_samples)
print(f"\n   Unique user prompts: {len(unique_prompts)}")

# Portfolio sizes
sizes = []
for s in all_samples:
    resp = json.loads(s[2]["content"])
    sizes.append(len(resp["analyses"]))
print(f"   Portfolio sizes: {min(sizes)}-{max(sizes)} holdings (avg {sum(sizes)/len(sizes):.0f})")
