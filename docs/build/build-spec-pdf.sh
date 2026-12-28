#!/bin/bash
# Builds docs/HMS-GW-S3.pdf from the main document docs/HMS-GW-S3.md:
#   pandoc (template docs/build/template.typ) -> Typst source
#   Chrome (headless) renders the Mermaid diagrams -> SVG
#   Typst -> PDF
# Run after every change of the main document:  bash docs/build/build-spec-pdf.sh
# The PDF must not be open meanwhile (Windows locks it).
#
# Requirements (Windows, Git Bash):
#   pandoc   winget install JohnMacFarlane.Pandoc
#   typst    winget install Typst.Typst
#   Chrome   only for Mermaid; internet for mermaid.js (CDN, fixed version)
# Fonts are in the repo (docs/build/fonts, OFL), no system fonts.
#
# Images (optional): docs/img/cover.png (cover, made for a light background)
# and docs/img/header-logo-on-dark.png (head of the cover). Without them the
# places stay empty. The repo is public: only own images or ones with a
# licence that allows it.
set -euo pipefail
cd "$(dirname "$0")/../.."

BUILD=docs/build
SPEC=docs/HMS-GW-S3.md
OUT=${OUT:-docs/HMS-GW-S3.pdf}
COVER_SRC=docs/img/cover.png
HEADER_LOGO_SRC=docs/img/header-logo-on-dark.png
PANDOC=${PANDOC:-$(command -v pandoc || echo "$LOCALAPPDATA/Pandoc/pandoc.exe")}
TYPST=${TYPST:-$(command -v typst || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/Typst.Typst_*/typst-*/typst.exe 2>/dev/null | head -n1)}
CHROME=${CHROME:-"/c/Program Files/Google/Chrome/Application/chrome.exe"}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

win() { cygpath -w "$1" 2>/dev/null || echo "$1"; }
url() { echo "file:///$(win "$1" | tr '\\' '/')"; }

IMG_META=()
if [ -f "$COVER_SRC" ]; then
	cp "$COVER_SRC" "$TMP/cover.png"
	IMG_META+=(--metadata cover-image="cover.png")
fi
if [ -f "$HEADER_LOGO_SRC" ]; then
	cp "$HEADER_LOGO_SRC" "$TMP/header-logo.png"
	IMG_META+=(--metadata header-logo="header-logo.png")
fi

# 1. Markdown -> Typst (the first # heading becomes the title, ## the chapters)
SPEC_WORKDIR="$(win "$TMP")" "$PANDOC" "$SPEC" --from gfm --to typst \
	--shift-heading-level-by=-1 \
	--template "$BUILD/template.typ" \
	--lua-filter "$BUILD/mermaid.lua" \
	--metadata short-title="HMS-GW-S3" \
	--metadata subtitle="Gateway for Hoymiles HMS-xxxW-2T inverters: local dashboard, MQTT and remote app, on its own ESP32-S3 board" \
	--metadata version="1" \
	--metadata date="$(git log -1 --format=%cs -- "$SPEC" 2>/dev/null || date +%F)" \
	--metadata status="Firmware in operation, PCB in design" \
	--metadata author="Daniel Güdel" \
	--metadata repo="github.com/danielguedel/HMS-GW-S3" \
	"${IMG_META[@]}" \
	--output "$TMP/spec.typ"

# 2. Mermaid -> SVG (Chrome renders, --dump-dom returns the <svg>)
cp "$BUILD/mermaid.html" "$TMP/"
for mmd in "$TMP"/mermaid-*.mmd; do
	[ -e "$mmd" ] || continue
	"$CHROME" --headless=new --disable-gpu --allow-file-access-from-files \
		--virtual-time-budget=15000 --user-data-dir="$(win "$TMP/chrome")" \
		--dump-dom "$(url "$TMP/mermaid.html")?src=$(basename "$mmd")" 2>/dev/null \
		| tr -d '\n' | sed -n 's/.*SVG-BEGIN\(.*\)SVG-END.*/\1/p' > "${mmd%.mmd}.svg"
	[ -s "${mmd%.mmd}.svg" ] || { echo "ERROR: Mermaid diagram $(basename "$mmd") not rendered"; exit 1; }
done

# 3. Typst -> PDF (first into a temporary file: if the PDF is open,
#    Windows locks it)
"$TYPST" compile --root "$(win "$TMP")" --font-path "$BUILD/fonts" --ignore-system-fonts \
	"$(win "$TMP/spec.typ")" "$(win "$TMP/spec.pdf")"
cp "$TMP/spec.pdf" "$OUT" || { echo "ERROR: $OUT is locked (open?) - close it and run again"; exit 1; }
ls -la "$OUT"
