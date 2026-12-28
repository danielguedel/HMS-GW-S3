// Colours and fonts of the PDFs (skill docs-pdf) - project-specific.
// Example: HMS-GW-S3 (colours of its user manual and dashboard).
// brand: the one accent; brand-2: end of the bar at the bottom of the cover
// (same as brand for a single-colour bar). Fonts must be in docs/build/fonts
// (the build uses --ignore-system-fonts); DejaVu Sans Mono is built into Typst.

#let ink = rgb("#16161f")
#let ink-soft = rgb("#333333")
#let ink-muted = rgb("#5b5b70")
#let surface-1 = rgb("#f4f5fa")
#let surface-2 = rgb("#e5e9f0")
#let hairline = rgb("#dcdce6")
#let brand = rgb("#0a89a6")
#let brand-2 = rgb("#b3186f")

#let head-font = ("Montserrat", "Inter")
#let body-font = ("Inter",)
#let mono-font = ("DejaVu Sans Mono",)
