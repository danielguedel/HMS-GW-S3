#!/bin/bash
# Builds the PDFs of the documents in docs/ from their Markdown sources:
#   docs/HMS-GW-S3_Specification_v1.md -> docs/HMS-GW-S3_Specification_v1.pdf (specification)
#   docs/HMS-GW-S3_UserManual_v1.md    -> docs/HMS-GW-S3_UserManual_v1.pdf    (user manual)
# Names: <Project>_<DocumentType>_v<Edition>; the cover shows the edition
# taken from the file name and the date of the last commit of the source.
# Steps per document:
#   pandoc (template docs/build/template.typ) -> Typst source
#   Chrome (headless) renders the Mermaid diagrams -> SVG
#   Typst -> PDF
# Run after every change of a document:  bash docs/build/build-pdf.sh
# Only one of them:                      bash docs/build/build-pdf.sh spec|manual
# The PDFs must not be open meanwhile (Windows locks them).
#
# Requirements (Windows, Git Bash):
#   pandoc   winget install JohnMacFarlane.Pandoc
#   typst    winget install Typst.Typst
#   Chrome   only for Mermaid; internet for mermaid.js (CDN, fixed version)
# Fonts are in the repo (docs/build/fonts, OFL), no system fonts.
#
# Images (optional): docs/img/cover.png (cover, made for a light background)
# and docs/img/header-logo-on-dark.svg (head of the cover, the logo of the
# dashboard). Without them the places stay empty. The repo is public: only
# own images or ones with a licence that allows it.
set -euo pipefail
cd "$(dirname "$0")/../.."

BUILD=docs/build
COVER_SRC=docs/img/cover.png
HEADER_LOGO_SRC=docs/img/header-logo-on-dark.svg
PANDOC=${PANDOC:-$(command -v pandoc || echo "$LOCALAPPDATA/Pandoc/pandoc.exe")}
TYPST=${TYPST:-$(command -v typst || ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/Typst.Typst_*/typst-*/typst.exe 2>/dev/null | head -n1)}
CHROME=${CHROME:-"/c/Program Files/Google/Chrome/Application/chrome.exe"}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

win() { cygpath -w "$1" 2>/dev/null || echo "$1"; }
url() { echo "file:///$(win "$1" | tr '\\' '/')"; }

# build_pdf SOURCE OUTPUT KIND SUBTITLE STATUS
build_pdf() {
	local src=$1 out=$2 kind=$3 subtitle=$4 status=$5
	local tmp="$WORK/$(basename "$out" .pdf)"
	mkdir -p "$tmp"

	local edition=${src##*_v}; edition=${edition%.md}
	local date
	date=$(git log -1 --format=%cs -- "$src" 2>/dev/null || true)
	[ -n "$date" ] || date=$(date +%F)

	local img_meta=()
	if [ -f "$COVER_SRC" ]; then
		cp "$COVER_SRC" "$tmp/cover.png"
		img_meta+=(--metadata cover-image="cover.png")
	fi
	if [ -f "$HEADER_LOGO_SRC" ]; then
		cp "$HEADER_LOGO_SRC" "$tmp/header-logo.svg"
		img_meta+=(--metadata header-logo="header-logo.svg")
	fi

	# 1. Markdown -> Typst (the first # heading becomes the title, ## the chapters)
	SPEC_WORKDIR="$(win "$tmp")" "$PANDOC" "$src" --from gfm --to typst \
		--shift-heading-level-by=-1 \
		--template "$BUILD/template.typ" \
		--lua-filter "$BUILD/mermaid.lua" \
		--lua-filter "$BUILD/alerts.lua" \
		--metadata short-title="HMS-GW-S3" \
		--metadata doc-kind="$kind" \
		--metadata subtitle="$subtitle" \
		--metadata version="$edition" \
		--metadata date="$date" \
		--metadata status="$status" \
		--metadata author="Daniel Güdel" \
		--metadata repo="github.com/danielguedel/HMS-GW-S3" \
		"${img_meta[@]}" \
		--output "$tmp/doc.typ"

	# 2. Mermaid -> SVG (Chrome renders, --dump-dom returns the <svg>)
	cp "$BUILD/mermaid.html" "$tmp/"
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

what=${1:-all}
if [ "$what" = all ] || [ "$what" = spec ]; then
	build_pdf docs/HMS-GW-S3_Specification_v1.md docs/HMS-GW-S3_Specification_v1.pdf "Specification" \
		"Gateway for Hoymiles HMS-xxxW-2T inverters: local dashboard, MQTT and remote app, on its own ESP32-S3 board" \
		"Firmware in operation, PCB in design"
fi
if [ "$what" = all ] || [ "$what" = manual ]; then
	build_pdf docs/HMS-GW-S3_UserManual_v1.md docs/HMS-GW-S3_UserManual_v1.pdf "User Manual" \
		"Web dashboard of the gateway for the Hoymiles HMS-800W-2T solar inverter" \
		"Firmware v0.8.1"
fi
