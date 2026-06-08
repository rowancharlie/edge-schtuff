#!/usr/bin/env python3
"""Parse speaker-notes.md and inject into PPTX speaker notes."""

import re
from pptx import Presentation
import os

DIR = os.path.dirname(__file__)
PPTX_PATH = os.path.join(DIR, "Edge-AI-Financial-Services.pptx")
NOTES_PATH = os.path.join(DIR, "speaker-notes.md")

# Parse the markdown into per-slide sections
with open(NOTES_PATH, "r") as f:
    content = f.read()

# Split by "## Slide N" headers
sections = re.split(r"## Slide (\d+)", content)
# sections[0] is preamble, then alternating: slide_num, section_text
slide_notes = {}
for i in range(1, len(sections), 2):
    slide_num = int(sections[i])
    text = sections[i + 1].strip()

    # Extract talking points and key stat as the condensed notes
    lines = []

    # Get the slide title from the header line
    title_match = re.match(r"\s*[—–-]\s*(.+)", text.split("\n")[0])
    if title_match:
        lines.append(title_match.group(1).strip())
        lines.append("")

    # Extract talking points
    tp_match = re.search(r"\*\*Talking points:\*\*\n(.*?)(?=\n\*\*|$)", text, re.DOTALL)
    if tp_match:
        points = tp_match.group(1).strip()
        # Clean up markdown
        points = re.sub(r"^\s*-\s*", "- ", points, flags=re.MULTILINE)
        lines.append("TALKING POINTS:")
        lines.append(points)
        lines.append("")

    # Extract key stat
    ks_match = re.search(r"\*\*Key stat.*?\*\*\n(.*?)(?=\n\*\*|$)", text, re.DOTALL)
    if ks_match:
        stat = ks_match.group(1).strip().strip('"')
        lines.append("KEY STORY:")
        lines.append(stat)
        lines.append("")

    # Extract transition cue
    tc_match = re.search(r"\*\*Transition cue:\*\*\n(.*?)(?=\n\*\*|$)", text, re.DOTALL)
    if tc_match:
        cue = tc_match.group(1).strip().strip('"')
        lines.append("TRANSITION:")
        lines.append(cue)

    slide_notes[slide_num] = "\n".join(lines)

# Inject into PPTX
prs = Presentation(PPTX_PATH)
for i, slide in enumerate(prs.slides):
    slide_num = i + 1
    if slide_num in slide_notes:
        notes_slide = slide.notes_slide
        tf = notes_slide.notes_text_frame
        tf.text = slide_notes[slide_num]

prs.save(PPTX_PATH)
print(f"Injected speaker notes into {len(slide_notes)} slides")
for k in sorted(slide_notes.keys()):
    preview = slide_notes[k][:80].replace("\n", " | ")
    print(f"  S{k}: {preview}...")
