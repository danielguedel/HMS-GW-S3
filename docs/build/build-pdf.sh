#!/bin/bash
# Builds the PDFs of the documents in docs/ from their Markdown sources.
# From the skill docs-pdf (github.com/danielguedel/claude-skills): the same in
# every repo; the project-specific settings are in docs/build/config.sh
# (documents, language, images) and docs/build/brand.typ (colours, fonts).
#
# Per document:
#   pandoc (template docs/build/template.typ) -> Typst source
#   Chrome (headless) renders the Mermaid diagrams -> SVG
#   Typst -> PDF next to the source (.md -> .pdf)
# Names: docs/<Project>_<DocumentType>_v<Edition>.md; the cover shows the
# edition from the file name and the date of the last commit of the source.
#
# Run after every change of a document:  bash docs/build/build-pdf.sh
# Only some documents:                   bash docs/build/build-pdf.sh <part of the file name>
# The PDFs must not be open meanwhile (Windows locks them).
#
# Requirements (Windows, Git Bash):
#   pandoc   winget install JohnMacFarlane.Pandoc
#   typst    winget install Typst.Typst
#   Chrome   only for Mermaid; internet for mermaid.js (CDN, fixed version)
# Fonts are in the repo (docs/build/fonts, OFL), no system fonts.
set -euo pipefail
cd "$(dirname "$0")/../.."

BUILD=docs/build
COVER_CAPTION=""
# shellcheck source=/dev/null
. "$BUILD/config.sh"

PANDOC=${PANDOC:-$(command -v pandoc || echo "$LOCALAPPDATA/Pandoc/pandoc.exe")}
TYPST=${TYPST:-$(command -v typst || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/Typst.Typst_*/typst-*/typst.exe 2>/dev/null | head -n1)}
CHROME=${CHROME:-"/c/Program Files/Google/Chrome/Application/chrome.exe"}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

win() { cygpath -w "$1" 2>/dev/null || echo "$1"; }
url() { echo "file:///$(win "$1" | tr '\\' '/')"; }

FILTER=${1:-}

# doc SOURCE KIND SUBTITLE STATUS (called from documents() in config.sh)
doc() {
	local src=$1 kind=$2 subtitle=$3 status=$4
	case "$src" in *"$FILTER"*) ;; *) return 0 ;; esac
	local out=${src%.md}.pdf
	local tmp="$WORK/$(basename "$src" .md)"
	mkdir -p "$tmp"

	local edition=${src##*_v}; edition=${edition%.md}
	local date
	date=$(git log -1 --format=%cs -- "$src" 2>/dev/null || true)
	[ -n "$date" ] || date=$(date +%F)

	cp "$BUILD/brand.typ" "$tmp/"
	local img_meta=()
	if [ -n "${COVER_SRC:-}" ] && [ -f "$COVER_SRC" ]; then
		local cover="cover.${COVER_SRC##*.}"
		cp "$COVER_SRC" "$tmp/$cover"
		img_meta+=(--metadata cover-image="$cover" --metadata cover-caption="$COVER_CAPTION")
	fi
	if [ -n "${HEADER_LOGO_SRC:-}" ] && [ -f "$HEADER_LOGO_SRC" ]; then
		local logo="header-logo.${HEADER_LOGO_SRC##*.}"
		cp "$HEADER_LOGO_SRC" "$tmp/$logo"
		img_meta+=(--metadata header-logo="$logo")
	fi

	# 1. Markdown -> Typst (the first # heading becomes the title, ## the chapters)
	SPEC_WORKDIR="$(win "$tmp")" "$PANDOC" "$src" --from gfm --to typst \
		--shift-heading-level-by=-1 \
		--template "$BUILD/template.typ" \
		--lua-filter "$BUILD/mermaid.lua" \
		--lua-filter "$BUILD/alerts.lua" \
		--metadata short-title="$SHORT_TITLE" \
		--metadata doc-kind="$kind" \
		--metadata doc-lang="$DOC_LANG" \
		--metadata subtitle="$subtitle" \
		--metadata version="$edition" \
		--metadata date="$date" \
		--metadata status="$status" \
		--metadata author="$AUTHOR" \
		--metadata repo="$REPO" \
		"${img_meta[@]}" \
		--output "$tmp/doc.typ"

	# 2. Mermaid -> SVG (Chrome renders, --dump-dom returns the <svg>)
	sed -e "s|__FONT__|$MERMAID_FONT|" -e "s|__ACCENT__|$MERMAID_ACCENT|" "$BUILD/mermaid.html" > "$tmp/mermaid.html"
	for mmd in "$tmp"/mermaid-*.mmd; do
		[ -e "$mmd" ] || continue
		"$CHROME" --headless=new --disable-gpu --allow-file-access-from-files \
			--virtual-time-budget=15000 --user-data-dir="$(win "$tmp/chrome")" \
			--dump-dom "$(url "$tmp/mermaid.html")?src=$(basename "$mmd")" 2>/dev/null \
			| tr -d '\n' | sed -n 's/.*SVG-BEGIN\(.*\)SVG-END.*/\1/p' > "${mmd%.mmd}.svg"
		[ -s "${mmd%.mmd}.svg" ] || { echo "ERROR: Mermaid diagram $(basename "$mmd") of $src not rendered"; exit 1; }
	done

	# 3. Typst -> PDF (first into a temporary file: if the PDF is open,
	#    Windows locks it)
	"$TYPST" compile --root "$(win "$tmp")" --font-path "$BUILD/fonts" --ignore-system-fonts \
		"$(win "$tmp/doc.typ")" "$(win "$tmp/doc.pdf")"
	cp "$tmp/doc.pdf" "$out" || { echo "ERROR: $out is locked (open?) - close it and run again"; exit 1; }
	ls -la "$out"
}

documents
