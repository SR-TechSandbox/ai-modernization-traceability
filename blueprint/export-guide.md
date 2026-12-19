# Export Guide: Executive Brief to Word (`.docx`) & PDF

This guide converts [executive-brief.md](executive-brief.md) into a crisp **3–4 page** shareable Word (`.docx`) or PDF document using **Pandoc** with rendered **Mermaid** diagrams.

> **Why pre-render Mermaid diagrams?** Pandoc does not natively execute Mermaid JavaScript blocks. Rendering diagrams to high-resolution SVG/PNG first ensures identical, sharp visuals across Word, LibreOffice, and PDF viewers.

---

## 1. Prerequisites

### Option A — Local Install

| Tool | Windows (`winget` / `npm`) | macOS (`brew` / `npm`) | Purpose |
|---|---|---|---|
| **Pandoc** | `winget install JohnMacFarlane.Pandoc` | `brew install pandoc` | Markdown → `.docx` / PDF conversion |
| **Mermaid CLI (`mmdc`)** | `npm install -g @mermaid-js/mermaid-cli` | `npm install -g @mermaid-js/mermaid-cli` | Renders `mermaid` blocks to SVG/PNG |
| **PDF Engine (Typst)** | `winget install Typst.Typst` | `brew install typst` | Fast, clean PDF layout (no TeX bloat) |
| **PDF Engine (Alt: WeasyPrint)** | `pip install weasyprint` | `brew install weasyprint` | HTML/CSS-styled PDF alternative |

### Option B — Zero-Install Docker Workflow

If Pandoc or `mmdc` cannot be installed locally, run both in disposable containers:

```powershell
# Render Mermaid diagrams via minlag/mermaid-cli
docker run --rm -v "${PWD}:/data" minlag/mermaid-cli `
  -i /data/blueprint/executive-brief.md `
  -o /data/blueprint/dist/executive-brief-rendered.md `
  -e png -s 2 -b white

# Convert rendered Markdown to DOCX via pandoc/extra
docker run --rm -v "${PWD}:/data" pandoc/extra `
  /data/blueprint/dist/executive-brief-rendered.md `
  -o /data/blueprint/dist/executive-brief.docx `
  --lua-filter=/data/blueprint/pagebreak.lua
```

---

## 2. Step-by-Step Local Export

Create a scratch output folder (do not commit generated binaries unless required):

```powershell
New-Item -ItemType Directory -Force -Path blueprint/dist | Out-Null
```

### Step 1: Render Embedded Mermaid Blocks to PNG/SVG

`mmdc` automatically extracts every fenced ```` ```mermaid ```` block, renders it, and writes a sibling Markdown file pointing to the generated images:

```powershell
mmdc -i blueprint/executive-brief.md `
     -o blueprint/dist/executive-brief-rendered.md `
     -e png -s 2 -b white --width 1600
```

> **Tip:** Use `-e png -s 2` for maximum compatibility with Microsoft Word. Use `-e svg` when exporting directly to PDF via Typst or WeasyPrint for crisp vector scaling.

### Step 2: Handle Explicit `\newpage` Breaks for Word (`.docx`)

Save this tiny Lua filter as `blueprint/dist/pagebreak.lua` so Pandoc translates `\newpage` markers into true OpenXML page breaks:

```lua
function RawBlock(el)
  if el.format:match("tex") and el.text:match("\\newpage") then
    return pandoc.RawBlock("openxml",
      '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')
  end
end
```

*(For PDF via LaTeX/Typst, Pandoc handles `\newpage` directly — no Lua filter needed for LaTeX; for Typst replace `\newpage` with ```` ```{=typst}\n#pagebreak()\n``` ```` if needed.)*

### Step 3: Export to Word (`.docx`)

```powershell
pandoc blueprint/dist/executive-brief-rendered.md `
  -o blueprint/dist/executive-brief.docx `
  --from markdown+raw_tex+pipe_tables+fenced_code_blocks `
  --lua-filter blueprint/dist/pagebreak.lua `
  --metadata title="Traceability Framework for AI-Assisted Mainframe Modernization" `
  --metadata subtitle="Executive & EA Brief — Locked Design Baseline v1.0"
```

**Corporate Styling Tip:** Pass `--reference-doc=path/to/company-template.docx` to inherit your organization's fonts, brand colours, table borders, and headers/footers automatically.

### Step 4: Export to PDF (via Typst)

```powershell
pandoc blueprint/dist/executive-brief-rendered.md `
  -o blueprint/dist/executive-brief.pdf `
  --pdf-engine=typst `
  -V papersize=a4 `
  -V margin-top=14mm -V margin-bottom=14mm -V margin-left=15mm -V margin-right=15mm `
  -V fontsize=9.5pt
```

*(If using XeLaTeX instead of Typst, replace `--pdf-engine=typst` with `--pdf-engine=xelatex -V geometry:margin=14mm`.)*

---

## 3. Pre-Export Quality Checklist

- [ ] **Exact page count:** Opens as **4 balanced pages** (no orphan headings or trailing 2-line page 5).
- [ ] **Diagram legibility:** All 4 Mermaid diagrams render crisply without clipped labels or overlapping arrows.
- [ ] **Table wrapping:** Page 1 principles table, Page 2 provenance table, Page 3 ledger table, Page 4 effort and 5-row CTO/EA matrix all fit page width cleanly.
- [ ] **Word count discipline:** Keep `blueprint/executive-brief.md` around ~1,400–1,800 words; push deep technical reference detail into `docs/01`–`09` (Pass 2).
- [ ] **Repository hygiene:** Add `blueprint/dist/` to `.gitignore` if you keep exports local rather than versioning binary artifacts.
