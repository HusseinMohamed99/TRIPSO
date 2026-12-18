#!/usr/bin/env python3
"""Extract the 45 duotone icons from the approved revamp preview HTML
into assets/icons/<name>.svg with literal colors (preview uses CSS
variables --ia/--ib/--ic/--id per icon class). Build-time compilation
happens via the vector_graphics_compiler transformer in pubspec.yaml.

Usage: python3 tool/extract_preview_icons.py [preview.html]
"""
import re
import sys
from pathlib import Path

preview = Path(sys.argv[1] if len(sys.argv) > 1 else
               Path.home() / "workspace/your_files/tripso-revamp-preview.html")
html = preview.read_text(encoding="utf-8")
out_dir = Path(__file__).resolve().parent.parent / "assets" / "icons"
out_dir.mkdir(parents=True, exist_ok=True)

symbols = re.findall(r'<symbol id="ic-([A-Za-z]+)"[^>]*>(.*?)</symbol>', html, re.S)
assert len(symbols) == 45, f"expected 45 icons, found {len(symbols)}"

# chevR inherits chevL palette in the preview CSS.
palettes = {}
for name, _ in symbols:
    m = re.search(r"\.ic-" + name + r"\{([^}]*)\}", html)
    vars_ = dict(re.findall(r"--(i[abcd]):([^;}]+)", m.group(1))) if m else {}
    palettes[name] = vars_
palettes.setdefault("chevR", palettes.get("chevL", {}))
if not palettes["chevR"]:
    palettes["chevR"] = palettes["chevL"]

for name, body in symbols:
    svg = body.strip()
    for var, color in palettes[name].items():
        svg = svg.replace(f"var(--{var})", color.strip())
    assert "var(--" not in svg, f"{name} still has CSS variables"
    # Normalize style="fill:#x" / style="stroke:#x" to plain attributes
    # so vector_graphics_compiler sees literal paint.
    def style_to_attrs(match):
        decls = match.group(1)
        attrs = []
        for decl in decls.split(";"):
            if ":" in decl:
                key, value = decl.split(":", 1)
                attrs.append(f'{key.strip()}="{value.strip()}"')
        return " ".join(attrs)
    svg = re.sub(r'style="([^"]*)"', style_to_attrs, svg)
    doc = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
           f"{svg}</svg>\n")
    file_name = re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower() + ".svg"
    (out_dir / file_name).write_text(doc, encoding="utf-8")
    print(file_name)
print(f"{len(symbols)} icons -> {out_dir}")
