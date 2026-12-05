#!/usr/bin/env python3
"""Render a Markdown doc to PDF (python-markdown + WeasyPrint). Usage: tools/make_pdf.py DOC.md [...]"""
import sys, os, markdown
from weasyprint import HTML
CSS = """
@page { size: A4; margin: 16mm 14mm; @bottom-center { content: counter(page); font-size: 8pt; color: #888; } }
body { font-family: 'DejaVu Sans', sans-serif; font-size: 9.5pt; line-height: 1.4; color: #222; }
h1 { color: #b8461c; font-size: 20pt; border-bottom: 2px solid #b8461c; }
h2 { color: #8a3414; font-size: 14pt; margin-top: 18pt; border-bottom: 1px solid #ddd; }
h3 { font-size: 11pt; color: #333; }
table { border-collapse: collapse; width: 100%; margin: 6pt 0; font-size: 8.5pt; }
th, td { border: 1px solid #ccc; padding: 3pt 5pt; vertical-align: top; }
th { background: #f6e6dc; }
code { font-family: 'DejaVu Sans Mono', monospace; font-size: 8.3pt; background: #f4f4f4; padding: 0 2pt; }
pre { background: #f4f4f4; padding: 6pt; font-size: 7.8pt; white-space: pre-wrap; border-left: 3px solid #b8461c; }
pre code { background: none; padding: 0; }
img { max-width: 100%; border: 1px solid #ccc; margin: 4pt 0; }
"""
for md in sys.argv[1:]:
    base = os.path.dirname(os.path.abspath(md))
    html = markdown.markdown(open(md, encoding='utf-8').read(), extensions=['tables', 'fenced_code', 'sane_lists'])
    out = os.path.splitext(md)[0] + '.pdf'
    HTML(string=f"<html><head><meta charset='utf-8'><style>{CSS}</style></head><body>{html}</body></html>",
         base_url=base + '/').write_pdf(out)
    print(out, os.path.getsize(out))
