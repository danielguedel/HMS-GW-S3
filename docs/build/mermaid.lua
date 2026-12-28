-- pandoc-Filter für die Spezifikation (docs/build/build-spec-pdf.sh):
-- ```mermaid-Blöcke werden als mermaid-N.mmd in das Arbeitsverzeichnis
-- (Umgebungsvariable SPEC_WORKDIR) geschrieben und durch ein Bild
-- mermaid-N.svg ersetzt. Das Build-Skript rendert die SVGs mit Chrome,
-- bevor Typst kompiliert.
local n = 0
local workdir = os.getenv("SPEC_WORKDIR") or "."

function CodeBlock(el)
  if el.classes[1] == "mermaid" then
    n = n + 1
    local name = "mermaid-" .. n
    -- Eine Zeile, die mit "+ " beginnt, liest Mermaid im SVG-Modus als
    -- Markdown-Aufzählung und verwirft sie (auch als Entity #43;) - deshalb
    -- ein schmales Leerzeichen (U+2009) nach dem "+": optisch fast gleich,
    -- keine Liste. Ein geschütztes Leerzeichen setzt Mermaid als "&nbsp;"-Text.
    local text = el.text:gsub("<br%s*/?>%+ ", "<br/>+\u{2009}")
    local f = assert(io.open(workdir .. "/" .. name .. ".mmd", "w"))
    f:write(text)
    f:close()
    return pandoc.Para({ pandoc.Image({}, name .. ".svg", "", { width = "100%" }) })
  end
end
