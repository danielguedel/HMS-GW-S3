# Settings of the PDF build (skill docs-pdf) - project-specific, read by
# docs/build/build-pdf.sh. Example: HMS-GW-S3.

SHORT_TITLE="HMS-GW-S3"                  # big title on the cover, page head
AUTHOR="Daniel Güdel"
REPO="github.com/danielguedel/HMS-GW-S3"  # link on the cover, without https://
DOC_LANG="en"                            # de or en: fixed texts, hyphenation

# Images, optional (no file: the place stays empty). Cover image for a light
# background (png, jpg, svg), logo for the dark cover head.
COVER_SRC="docs/img/cover.png"
COVER_CAPTION=""                         # e.g. "Logo: NetBird", shown next to the repo link
HEADER_LOGO_SRC="docs/img/header-logo-on-dark.svg"

# Mermaid diagrams: font (in docs/build/fonts) and accent colour as in brand.typ
MERMAID_FONT="Inter"
MERMAID_ACCENT="#0a89a6"

# The documents: one line each, document  kind  subtitle  status.
# Source docs/<Project>_<DocumentType>_v<Edition>.md, PDF next to it.
documents() {
	doc docs/HMS-GW-S3_Specification_v1.md "Specification" \
		"Gateway for Hoymiles HMS-xxxW-2T inverters: local dashboard, MQTT and remote app, on its own ESP32-S3 board" \
		"Firmware in operation, PCB in design"
	doc docs/HMS-GW-S3_UserManual_v1.md "User Manual" \
		"Web dashboard of the gateway for the Hoymiles HMS-800W-2T solar inverter" \
		"Firmware v0.8.1"
}
