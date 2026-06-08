#!/usr/bin/env python3
"""Build PowerPoint from edge-ai-executive.html content + captured PNGs."""

from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
import os

ASSETS = os.path.join(os.path.dirname(__file__), "pptx-assets")

# Color palette matching the HTML
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
BG = RGBColor(0xFF, 0xFF, 0xFF)
TEXT = RGBColor(0x1D, 0x1D, 0x1F)
MUTED = RGBColor(0x6E, 0x6E, 0x73)
ACCENT = RGBColor(0x00, 0x71, 0xE3)
ACCENT2 = RGBColor(0x7B, 0x61, 0xFF)
GREEN = RGBColor(0x28, 0xA7, 0x45)
AMBER = RGBColor(0xBF, 0x87, 0x00)
RED = RGBColor(0xD9, 0x30, 0x25)
DARK_BG = RGBColor(0x0A, 0x0A, 0x0F)
DARK_CARD_BG = RGBColor(0x18, 0x18, 0x1E)

prs = Presentation()
prs.slide_width = Inches(16)
prs.slide_height = Inches(9)

BLANK_LAYOUT = prs.slide_layouts[6]  # blank


def add_bg(slide, color=BG):
    bg = slide.background
    fill = bg.fill
    fill.solid()
    fill.fore_color.rgb = color


def add_text(slide, left, top, width, height, text, font_size=14, bold=False,
             color=TEXT, alignment=PP_ALIGN.LEFT, font_name="Calibri"):
    txBox = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = txBox.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    p.text = text
    p.font.size = Pt(font_size)
    p.font.bold = bold
    p.font.color.rgb = color
    p.font.name = font_name
    p.alignment = alignment
    return txBox


def add_para(text_frame, text, font_size=14, bold=False, color=TEXT, space_before=0, alignment=PP_ALIGN.LEFT):
    p = text_frame.add_paragraph()
    p.text = text
    p.font.size = Pt(font_size)
    p.font.bold = bold
    p.font.color.rgb = color
    p.font.name = "Calibri"
    p.alignment = alignment
    if space_before:
        p.space_before = Pt(space_before)
    return p


def add_eyebrow(slide, left, top, text, color=ACCENT):
    return add_text(slide, left, top, 6, 0.4, text, font_size=11, bold=True, color=color)


def add_title(slide, left, top, text, width=12, font_size=36):
    return add_text(slide, left, top, width, 1.2, text, font_size=font_size, bold=True, color=TEXT)


def add_image(slide, filename, left, top, width=None, height=None):
    path = os.path.join(ASSETS, filename)
    if not os.path.exists(path):
        print(f"  WARN: {filename} not found")
        return None
    kwargs = {"image_file": path, "left": Inches(left), "top": Inches(top)}
    if width:
        kwargs["width"] = Inches(width)
    if height:
        kwargs["height"] = Inches(height)
    return slide.shapes.add_picture(**kwargs)


def add_shape_bg(slide, left, top, width, height, color, alpha=None):
    shape = slide.shapes.add_shape(
        MSO_SHAPE.ROUNDED_RECTANGLE,
        Inches(left), Inches(top), Inches(width), Inches(height))
    shape.fill.solid()
    shape.fill.fore_color.rgb = color
    shape.line.fill.background()
    shape.rotation = 0.0
    return shape


# ─── S1: Opening Hook ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 2.5, "EDGE AI FOR FINANCIAL SERVICES")
add_text(s, 2, 3.2, 12, 2, "Your customer's next financial decision\nwill be made by a model that never left their phone.",
         font_size=40, bold=True, color=TEXT)
add_text(s, 2, 5.5, 10, 0.8, "On-device intelligence is the next platform shift. This is what it looks like in production.",
         font_size=18, color=MUTED)
add_text(s, 2, 7.5, 6, 0.4, "Powered by Apple Foundation Models  |  LoRA Adapters  |  100% On-Device",
         font_size=11, bold=True, color=MUTED)

# ─── S2: The Inflection Point ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.5, "The Inflection Point")
add_title(s, 2, 2.0, "Three forces converging — now")
# Three columns
cols = [
    ("Hardware", "Apple Neural Engine hits 38 TOPS. Qualcomm Hexagon at 45 TOPS. Enough compute to run 3B-parameter models at interactive speed.", ACCENT),
    ("Frameworks", "Apple Foundation Models ships with macOS 26 / iOS 26. Google drops Gemini Nano into Android 16. The SDK layer is real.", ACCENT2),
    ("Regulation", "EU AI Act. CFPB 1033. Privacy is no longer a feature — it's a compliance requirement. On-device inference is the shortest path.", GREEN),
]
for i, (title, desc, clr) in enumerate(cols):
    x = 2 + i * 4.2
    add_text(s, x, 3.5, 3.8, 0.5, title, font_size=18, bold=True, color=clr)
    add_text(s, x, 4.2, 3.8, 2, desc, font_size=13, color=MUTED)

# ─── S3: Why Financial Services? ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.5, "Why Financial Services First?")
add_title(s, 2, 2.0, "The industry where privacy isn't optional")
rows = [
    ("Sensitivity Ceiling", "Portfolio positions, risk scores, transaction patterns — maximally sensitive data that cannot transit a network.", ACCENT),
    ("Latency Kills", "Fraud detection in 200ms, not 2 seconds. The difference between blocking a scam and explaining one.", RED),
    ("Regulatory Tailwind", "CFPB 1033, EU AI Act, GDPR. On-device inference is the shortest compliance path.", GREEN),
    ("Engagement Gap", "Banking apps average 8 opens/month. AI copilots can 3x that by making every open useful.", AMBER),
]
for i, (title, desc, clr) in enumerate(rows):
    y = 3.3 + i * 1.3
    add_text(s, 2, y, 3.5, 0.5, title, font_size=15, bold=True, color=clr)
    add_text(s, 5.8, y, 9, 0.9, desc, font_size=13, color=MUTED)

# ─── S4: The Platform Race ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.0, "The Competitive Landscape")
add_title(s, 2, 1.5, "Every major platform is shipping on-device AI")
add_image(s, "s4-platform-grid.png", 1.5, 3.0, width=13)

# ─── S5: What We Built ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.5, "The Proof of Concept")
add_title(s, 2, 2.0, "A working financial AI app — 100% on-device")
features = [
    ("Portfolio Drift Detection", "Streaming structured analysis of holdings vs. targets. Real-time rebalancing recommendations.", ACCENT),
    ("Earnings Signal Extraction", "SEC EDGAR 8-K filings parsed into typed Swift structs. Revenue, EPS, guidance, sentiment — all structured.", GREEN),
    ("Risk Assessment Scoring", "6-factor risk model: concentration, volatility, liquidity, sector, geographic, drawdown.", AMBER),
]
for i, (title, desc, clr) in enumerate(features):
    y = 3.5 + i * 1.4
    add_text(s, 2, y, 4, 0.5, title, font_size=16, bold=True, color=clr)
    add_text(s, 2, y + 0.5, 10, 0.7, desc, font_size=13, color=MUTED)
# Stats
stats = [("3", "LoRA Adapters"), ("500+", "Training Examples"), ("100%", "JSON Validity"), ("M3 Pro", "Trained On-Device")]
for i, (val, label) in enumerate(stats):
    x = 2 + i * 3
    add_text(s, x, 7.2, 2.5, 0.6, val, font_size=28, bold=True, color=ACCENT2, alignment=PP_ALIGN.CENTER)
    add_text(s, x, 7.8, 2.5, 0.4, label, font_size=10, bold=True, color=MUTED, alignment=PP_ALIGN.CENTER)

# ─── S6: Dashboard View ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 0.8, "The App — Live Demo")
add_title(s, 2, 1.3, "Dashboard View — brokerage-grade UI")
add_image(s, "s6-iphone-dashboard.png", 1.5, 2.5, height=6)
# Feature cards on right
features_r = [
    ("Real Portfolio Data", "Meridian Family Trust — $12.8M across 17 holdings. All values, drift percentages and allocations are live data.", ACCENT),
    ("@Observable + Swift Charts", "@Observable drives reactive updates. The donut uses Swift Charts SectorMark.", ACCENT2),
    ("4-Tab Navigation", "Portfolio, Earnings, Risk, AI Assistant. Each tab backed by a dedicated LanguageModelSession.", GREEN),
]
for i, (title, desc, clr) in enumerate(features_r):
    y = 2.8 + i * 1.5
    add_text(s, 6.5, y, 8, 0.5, title, font_size=15, bold=True, color=clr)
    add_text(s, 6.5, y + 0.45, 8, 0.8, desc, font_size=12, color=MUTED)

# ─── S7: Portfolio Drift ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 0.8, "Feature 1 — Portfolio Drift Detection")
add_title(s, 2, 1.3, "Drift analysis — streaming structured output")
add_image(s, "s7-iphone-drift.png", 1.5, 2.5, height=6)
feats7 = [
    ("Streaming Structured Output", "streamResponse(to:generating:) yields PartiallyGenerated values. UI updates token-by-token.", ACCENT2),
    ("Adapter vs Base Model", "Base model misses UNH at -1.1% and misclassifies MSFT. The adapter gets both right.", ACCENT),
    ("±1% Boundary — The Key Test", "The adapter learns the business rule: holdings within ±1% are 'on-target.'", GREEN),
]
for i, (title, desc, clr) in enumerate(feats7):
    y = 2.8 + i * 1.5
    add_text(s, 6.5, y, 8, 0.5, title, font_size=15, bold=True, color=clr)
    add_text(s, 6.5, y + 0.45, 8, 0.8, desc, font_size=12, color=MUTED)

# ─── S8: Earnings Signal ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 0.8, "Feature 2 — Earnings Signal Extraction")
add_title(s, 2, 1.3, "Real SEC EDGAR data — structured on-device")
add_image(s, "s8-iphone-earnings.png", 1.5, 2.5, height=6)
feats8 = [
    ("Typed @Generable Output", "The model generates a typed EarningsReport Swift struct — not a string. Fields: epsBeat, guidanceStatus, sentimentScore.", GREEN),
    ("SEC EDGAR Integration", "8-K filings pulled directly from EDGAR. On-device NLP means your research queries never reach an external API.", ACCENT),
    ("Signal vs. Noise", "Surfaces qualitative signals — buyback programs, guidance tone, segment acceleration — beyond headline EPS.", AMBER),
]
for i, (title, desc, clr) in enumerate(feats8):
    y = 2.8 + i * 1.5
    add_text(s, 6.5, y, 8, 0.5, title, font_size=15, bold=True, color=clr)
    add_text(s, 6.5, y + 0.45, 8, 0.8, desc, font_size=12, color=MUTED)

# ─── S9: Risk Assessment ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 0.8, "Feature 3 — Risk Assessment")
add_title(s, 2, 1.3, "6-factor risk scoring — fully on-device")
add_image(s, "s9-iphone-risk.png", 1.5, 2.5, height=6)
feats9 = [
    ("Privacy by Architecture", "Full portfolio exposure is maximally sensitive. On-device inference means no server call exists — a structural guarantee.", GREEN),
    ("Adapter vs Base Model", "Base gives generic advice. Adapter cites 37% vs 28% S&P500 benchmark, beta 1.18 → 1.02, specific trim amounts.", ACCENT2),
    ("6 Risk Dimensions", "Concentration, Volatility, Liquidity, Sector, Geographic, Drawdown. Prioritized: IMMEDIATE, SHORT-TERM, LONG-TERM.", AMBER),
]
for i, (title, desc, clr) in enumerate(feats9):
    y = 2.8 + i * 1.5
    add_text(s, 6.5, y, 8, 0.5, title, font_size=15, bold=True, color=clr)
    add_text(s, 6.5, y + 0.45, 8, 0.8, desc, font_size=12, color=MUTED)

# ─── S10: The Domain Moat ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.0, "The Competitive Advantage")
add_title(s, 2, 1.5, "LoRA adapters — 160MB of proprietary domain intelligence")
add_image(s, "s10-domain-moat.png", 1.5, 3.0, width=13)

# ─── S11: Near-Term Wins ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 0.8, "Ready to Build")
add_title(s, 2, 1.3, "What you can build today — use cases ready to pilot")
add_image(s, "s11-iphone-fraud.png", 1.5, 2.5, height=6)
feats11 = [
    ("Fraud Interruption Before Submission", "Local model detects risky transfer patterns and social engineering cues. Interrupts before it leaves the device.", ACCENT),
    ("Private Financial Copilot", "On-device cash flow summaries, spending analysis. No data leaves the phone. Every customer gets a private banker.", GREEN),
    ("In-the-Moment Nudges", "\"You may overdraft before payday\" — triggered locally in <100ms. Real-time financial awareness.", AMBER),
    ("Document Intelligence", "Point the camera at a bank statement or tax form. The device extracts charges, flags anomalies — all locally.", ACCENT2),
]
for i, (title, desc, clr) in enumerate(feats11):
    y = 2.5 + i * 1.35
    add_text(s, 6.5, y, 8, 0.5, title, font_size=14, bold=True, color=clr)
    add_text(s, 6.5, y + 0.4, 8, 0.7, desc, font_size=11, color=MUTED)

# ─── S12: The Next Frontier ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s, RGBColor(0xFA, 0xFA, 0xFC))
add_eyebrow(s, 2, 0.8, "The Next Frontier")
add_title(s, 2, 1.3, "When the phone can see and hear your finances")
add_text(s, 2, 2.3, 10, 0.5, "Multimodal on-device AI opens capabilities that text alone cannot deliver.", font_size=14, color=MUTED)
add_image(s, "s12-iphone-vlm.png", 1.2, 3.0, height=5.5)
# VLM column
add_text(s, 5.8, 3.0, 4.5, 0.4, "Vision Language Models", font_size=14, bold=True, color=ACCENT2)
vlm = [("Screen-Native Financial Analyst", "Statement screenshots become structured data. Receipt photos become categorized expenses."),
       ("Fraud Scene Reconstruction", "Customer photographs a suspicious check. VLM identifies forgery patterns on device."),
       ("Visual Wealth Navigator", "Point camera at a property listing. Get instant affordability analysis against your portfolio.")]
for i, (t, d) in enumerate(vlm):
    y = 3.6 + i * 1.5
    add_text(s, 5.8, y, 4.5, 0.4, t, font_size=12, bold=True, color=TEXT)
    add_text(s, 5.8, y + 0.35, 4.5, 0.8, d, font_size=10, color=MUTED)
# Voice column
add_text(s, 10.8, 3.0, 4.5, 0.4, "Voice Intelligence", font_size=14, bold=True, color=GREEN)
voice = [("Multi-Turn Banking Concierge", "\"Move $5,000 from savings to checking, then schedule rent for Friday.\""),
         ("High-Trust Transaction Co-Pilot", "Voice confirmation for wire transfers. Biometric voice + on-device intent parsing."),
         ("Voice-to-Workflow Orchestration", "\"File a dispute on my last Uber charge\" — voice in, structured workflow out.")]
for i, (t, d) in enumerate(voice):
    y = 3.6 + i * 1.5
    add_text(s, 10.8, y, 4.5, 0.4, t, font_size=12, bold=True, color=TEXT)
    add_text(s, 10.8, y + 0.35, 4.5, 0.8, d, font_size=10, color=MUTED)

# ─── S13: Business Case ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.5, "The Business Case")
add_title(s, 2, 2.0, "From inspiration to institution — what each capability unlocks")
cards13 = [
    ("VLM for Fraud Detection", "Loss reduction without friction. Customers photograph suspicious items; the device flags risk before the customer acts.",
     "Measure: social engineering fraud rate + CSAT on flagged transactions", GREEN),
    ("Voice Co-Pilot for Complex Transactions", "Fewer errors, fewer reversals. Voice-guided wire transfers reduce mis-keyed amounts and wrong-account sends.",
     "Measure: wire fraud rate, reversal rate, time-to-completion", AMBER),
    ("Private Copilot for Engagement", "Private banking insights for every customer. On-device financial health summaries drive daily app opens.",
     "Measure: app engagement, NPS on financial health features", ACCENT),
]
for i, (title, desc, measure, clr) in enumerate(cards13):
    y = 3.3 + i * 1.8
    # Left accent bar
    bar = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(2), Inches(y), Inches(0.08), Inches(1.4))
    bar.fill.solid()
    bar.fill.fore_color.rgb = clr
    bar.line.fill.background()
    add_text(s, 2.4, y + 0.1, 11, 0.5, title, font_size=16, bold=True, color=TEXT)
    add_text(s, 2.4, y + 0.6, 11, 0.5, desc, font_size=12, color=MUTED)
    add_text(s, 2.4, y + 1.05, 11, 0.3, measure, font_size=10, bold=True, color=clr)

# ─── S14: Speculative Horizon ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s, DARK_BG)
add_eyebrow(s, 2, 1.5, "2030 Horizon", color=ACCENT)
add_title(s, 2, 2.0, "The bolder bets — where this goes by 2030")
# Override title color to white
for shape in s.shapes:
    if hasattr(shape, "text_frame"):
        for p in shape.text_frame.paragraphs:
            if p.font.size and p.font.size >= Pt(30):
                p.font.color.rgb = WHITE
cards14 = [
    ("s14-guardian.png", "Ambient Financial Guardian",
     "The phone watches your financial life silently. It intervenes only when a risk threshold is crossed. No dashboards. No alerts. Intelligence that protects without demanding attention.",
     ACCENT2),
    ("s14-banker.png", "Branchless Relationship Banker",
     "High-touch private banking for every account holder. The device knows your goals, cash flow, risk tolerance. The branch visit becomes unnecessary — not because service is worse, but because it's better.",
     GREEN),
    ("s14-emotion.png", "Emotion-Aware Service Agent",
     "The model detects stress and urgency in voice and text. A customer panicking about a stolen card gets a different experience. The churn moment becomes a trust moment.",
     AMBER),
]
for i, (img, title, desc, clr) in enumerate(cards14):
    y = 3.2 + i * 1.9
    # Dark card background
    card = add_shape_bg(s, 1.8, y - 0.1, 12.5, 1.7, DARK_CARD_BG)
    add_image(s, img, 2.0, y, height=1.3)
    add_text(s, 4.0, y, 10, 0.5, title, font_size=16, bold=True, color=clr)
    add_text(s, 4.0, y + 0.5, 10, 0.9, desc, font_size=12, color=RGBColor(0xA0, 0xA0, 0xA5))

# ─── S15: Smart Routing ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.0, "The Right Architecture")
add_title(s, 2, 1.5, "Not cloud vs. edge — route smartly", width=14, font_size=34)
add_text(s, 2, 2.5, 12, 0.5, "Each tool for what it does best. Hybrid routing is not a compromise — it is the architecture.",
         font_size=14, color=MUTED)
add_image(s, "full-s15.png", 1.0, 3.2, width=14)

# ─── S16: The Roadmap ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_eyebrow(s, 2, 1.0, "The Path Forward")
add_title(s, 2, 1.5, "From proof-of-concept to production")
add_image(s, "s16-roadmap.png", 1.5, 3.0, width=13)

# ─── S17: Call to Action ───
s = prs.slides.add_slide(BLANK_LAYOUT)
add_bg(s)
add_text(s, 2, 2.5, 12, 1.5, "The model is on the device.\nThe framework is shipping.\nThe only question is who builds first.",
         font_size=38, bold=True, color=TEXT, alignment=PP_ALIGN.LEFT)
add_text(s, 2, 5.5, 12, 0.8, "Let's build the proof of concept that becomes the product.",
         font_size=20, color=ACCENT)
ctas = ["Identify 2-3 pilot use cases from today's examples",
        "Fund a 90-day adapter training sprint",
        "Ship a TestFlight build to 50 internal users"]
for i, cta in enumerate(ctas):
    add_text(s, 2, 6.8 + i * 0.55, 12, 0.5, f"→  {cta}", font_size=15, color=TEXT)

# ─── Save ───
out_path = os.path.join(os.path.dirname(__file__), "Edge-AI-Financial-Services.pptx")
prs.save(out_path)
print(f"Saved: {out_path}")
print(f"Slides: {len(prs.slides)}")
