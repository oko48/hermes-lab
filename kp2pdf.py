#!/usr/bin/env python3
"""Render campaign markdown to a styled PDF with Cyrillic support."""
import re, sys
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_LEFT
from reportlab.platypus import (SimpleDocTemplate, Paragraph, Spacer, Table,
                                TableStyle, HRFlowable)
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

FONT_DIR = "/usr/share/fonts/truetype/dejavu/"
pdfmetrics.registerFont(TTFont("DVS", FONT_DIR + "DejaVuSans.ttf"))
pdfmetrics.registerFont(TTFont("DVSB", FONT_DIR + "DejaVuSans-Bold.ttf"))
pdfmetrics.registerFontFamily("DVS", normal="DVS", bold="DVSB", italic="DVS", boldItalic="DVSB")

NAVY = colors.HexColor("#0d1f3c")
TEAL = colors.HexColor("#0e7c74")
GREY = colors.HexColor("#5a6472")
LIGHT = colors.HexColor("#eef2f6")

def st(name, **kw):
    base = dict(fontName="DVS", fontSize=9.2, leading=13, textColor=colors.HexColor("#1a222e"), alignment=TA_LEFT)
    base.update(kw)
    return ParagraphStyle(name, **base)

S = {
    "h1": st("h1", fontName="DVSB", fontSize=19, leading=24, textColor=NAVY, spaceAfter=6),
    "h2": st("h2", fontName="DVSB", fontSize=13.5, leading=17, textColor=NAVY, spaceBefore=14, spaceAfter=5),
    "h3": st("h3", fontName="DVSB", fontSize=11, leading=14, textColor=TEAL, spaceBefore=10, spaceAfter=4),
    "p":  st("p", spaceAfter=5),
    "li": st("li", leftIndent=10, bulletIndent=2, spaceAfter=2.5),
    "small": st("small", fontSize=8, leading=10.5, textColor=GREY),
    "cell": st("cell", fontSize=7.6, leading=10),
    "cellb": st("cellb", fontName="DVSB", fontSize=7.6, leading=10, textColor=colors.white),
}

EMOJI_MAP = {"✅": "✔", "†": "†", "⚠️": "!", "🔴": "x", "🟡": "~", "🟢": "+", "⚪": "o", "→": "->", "≈": "~", "×": "x", "§": "par.", "—": "-", "–": "-", "“": '"', "”": '"', "‘": "'", "’": "'", "№": "N", "│": "|"}

def clean(t):
    for k, v in EMOJI_MAP.items():
        t = t.replace(k, v)
    t = t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    t = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", t)
    t = re.sub(r"`(.+?)`", r"<font face='DVSB'>\1</font>", t)
    t = re.sub(r"\[(.+?)\]\((https?://[^)\s]+)\)", r'<link href="\2" color="#0e7c74">\1</link>', t)
    t = t.replace("*", "•")
    return t

def make_table(rows):
    header = [Paragraph("<b>%s</b>" % clean(c), S["cellb"]) for c in rows[0]]
    body = [[Paragraph(clean(c), S["cell"]) for c in r] for r in rows[1:]]
    data = [header] + body
    ncols = len(rows[0])
    usable = A4[0] - 34 * mm
    tbl = Table(data, colWidths=[usable / ncols] * ncols, repeatRows=1, hAlign="LEFT")
    tbl.setStyle(TableStyle([
        ("FONTNAME", (0, 0), (-1, -1), "DVS"),
        ("BACKGROUND", (0, 0), (-1, 0), NAVY),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#b9c2cc")),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, LIGHT]),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
    ]))
    return tbl

def convert(md_path, out_path):
    lines = open(md_path, encoding="utf-8").read().splitlines()
    story, i, first_h1 = [], 0, True
    while i < len(lines):
        ln = lines[i].rstrip()
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\|[\s:|-]+\|$", lines[i + 1].strip()):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not re.match(r"^[\s:|-]+$", lines[i].strip().strip("|")):
                    w = max(1, len(rows) and len(rows[0]) or len(cells))
                    cells = (cells + [""] * w)[:w]
                    rows.append(cells)
                i += 1
            if rows:
                story.append(Spacer(1, 3)); story.append(make_table(rows)); story.append(Spacer(1, 5))
            continue
        if ln.startswith("### "): story.append(Paragraph(clean(ln[4:]), S["h3"]))
        elif ln.startswith("## "): story.append(Paragraph(clean(ln[3:]), S["h2"]))
        elif ln.startswith("# "):
            if not first_h1: story.append(HRFlowable(width="100%", color=NAVY, thickness=1.2, spaceBefore=8, spaceAfter=4))
            story.append(Paragraph(clean(ln[2:]), S["h1"])); first_h1 = False
        elif re.match(r"^\s*[-*] ", ln):
            indent = (len(ln) - len(ln.lstrip())) // 2
            story.append(Paragraph(clean(ln.lstrip()[2:]), S["li"], bulletText="•"))
            if indent: pass
        elif re.match(r"^\s*\d+\. ", ln):
            m = re.match(r"^\s*(\d+)\. (.*)$", ln)
            story.append(Paragraph(clean(m.group(2)), S["li"], bulletText=m.group(1) + "."))
        elif ln.strip() == "":
            story.append(Spacer(1, 2))
        else:
            story.append(Paragraph(clean(ln), S["p"]))
        i += 1

    def footer(canvas, doc):
        canvas.saveState()
        canvas.setFont("DVS", 7.5); canvas.setFillColor(GREY)
        canvas.drawString(17 * mm, 9 * mm, "Школа 21 Липецк — КП · Олег Коваленко, экс-директор кампуса · 29.11.2026")
        canvas.drawRightString(A4[0] - 17 * mm, 9 * mm, "стр. %d" % doc.page)
        canvas.restoreState()

    doc = SimpleDocTemplate(out_path, pagesize=A4, topMargin=16 * mm, bottomMargin=16 * mm,
                            leftMargin=17 * mm, rightMargin=17 * mm,
                            title="Школа 21 Липецк: медиаплан и варианты продвижения", author="Hermes + Claude Code")
    doc.build(story, onFirstPage=footer, onLaterPages=footer)
    print("PDF written:", out_path)

if __name__ == "__main__":
    convert(sys.argv[1], sys.argv[2])
