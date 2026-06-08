#!/usr/bin/env python3
"""Parse transcription.md and inject into PPTX speaker notes."""

import re
from pptx import Presentation
import os

DIR = os.path.dirname(__file__)
PPTX_PATH = os.path.join(DIR, "Edge-AI-Financial-Services.pptx")
NOTES_PATH = os.path.join(DIR, "transcription.md")

with open(NOTES_PATH, "r") as f:
    content = f.read()

# Split by "## Slide N" headers
sections = re.split(r"## Slide (\d+)", content)
slide_notes = {}
for i in range(1, len(sections), 2):
    slide_num = int(sections[i])
    text = sections[i + 1].strip()

    # Remove the slide title line (e.g. "— Opening Hook")
    lines = text.split("\n")
    # Skip first line (title) and any stage directions in italics
    clean_lines = []
    started = False
    for line in lines:
        # Skip the title line
        if not started and line.startswith("*[Slide shows:"):
            started = True
            continue
        if not started and (line.startswith("---") or line.strip() == ""):
            continue
        if not started:
            started = True
        # Remove stage direction lines
        if line.startswith("*[") and line.endswith("]*"):
            continue
        clean_lines.append(line)

    slide_notes[slide_num] = "\n".join(clean_lines).strip()

# Inject into PPTX
prs = Presentation(PPTX_PATH)
for i, slide in enumerate(prs.slides):
    slide_num = i + 1
    if slide_num in slide_notes:
        notes_slide = slide.notes_slide
        tf = notes_slide.notes_text_frame
        tf.text = slide_notes[slide_num]

prs.save(PPTX_PATH)
print(f"Injected transcription into {len(slide_notes)} slides")
for k in sorted(slide_notes.keys()):
    preview = slide_notes[k][:100].replace("\n", " | ")
    print(f"  S{k}: {preview}...")
