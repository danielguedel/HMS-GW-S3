// pandoc template (Typst) for the specification and the user manual -
// docs/build/build-pdf.sh. The metadata doc-kind (Specification, User Manual)
// names the document on the cover and in the page head.
//
// Same build and layout as the specifications of pve-, netbird- and
// paperless-provisioning (taken over from paperless-provisioning). Colours
// from the HMS-GW-S3 user manual and dashboard: dark ink (#16161f) for
// headings, table heads and rules, cyan (#0a89a6) as the accent, pink
// (#b3186f) only in the bar at the bottom of the cover.
// Fonts: Montserrat (headings), Inter (text), in docs/build/fonts (OFL).
// DejaVu Sans Mono (code) is built into Typst and works with --ignore-system-fonts.
// Images are optional: without cover-image or header-logo the places stay empty.
// GitHub alerts (> [!TIP], > [!WARNING]) become callout boxes (docs/build/alerts.lua).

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

#let doc-title = [$title$]
#let doc-subtitle = [$subtitle$]
#let doc-short = "$short-title$"
#let doc-kind = "$doc-kind$"
#let doc-version = "$version$"
#let doc-date = "$date$"
#let doc-status = "$status$"
#let doc-author = "$author$"
#let doc-repo = "$repo$"
#let cover-image = "$cover-image$"
#let cover-caption = "$cover-caption$"
#let header-logo = "$header-logo$"

// Polyfill as in pandoc's default template.
#let horizontalRule = line(length: 100%, stroke: 0.5pt + hairline)
#let divider = if "divider" in std { divider } else { horizontalRule }

#set document(title: doc-title, author: doc-author)
#set text(font: body-font, size: 9.5pt, fill: ink, lang: "en")
#set par(justify: false, leading: 0.62em, spacing: 0.95em)
#show raw: set text(font: mono-font, size: 8.2pt)
#show link: it => underline(stroke: 0.5pt + ink-muted, offset: 2pt, it)

// ---------------------------------------------------------------- Cover
#page(margin: 0pt, header: none, footer: none)[
  // dark head
  #block(width: 100%, height: 104mm, fill: ink, inset: (x: 22mm, top: 20mm, bottom: 14mm))[
    #set text(fill: white)
    // logo for a dark background (if any), next to it the author
    #grid(columns: (auto, 1fr), gutter: 7pt, align: horizon,
      if header-logo != "" { image(header-logo, height: 16pt) } else { box(height: 16pt) },
      align(right, text(font: head-font, weight: 700, size: 10pt, fill: rgb("#c8c8c8"), doc-author)),
    )
    #v(1fr)
    #text(font: head-font, weight: 700, size: 10pt, fill: brand, tracking: 1.5pt)[#upper(doc-kind)]
    #v(-1pt)
    #text(font: head-font, weight: 700, size: 34pt, doc-short)
    #v(0pt)
    #line(length: 22mm, stroke: 2.5pt + brand)
    #v(4pt)
    #block(width: 88%, text(size: 11pt, fill: rgb("#c8c8c8"), doc-subtitle))
  ]
  // cover image on a white band (made for a light background), if any
  #block(width: 100%, height: 120mm, fill: white)[
    #if cover-image != "" {
      align(center + horizon, image(cover-image, width: 130mm))
    }
  ]
  // document table
  #block(width: 100%, inset: (x: 22mm, top: 12mm))[
    #set text(size: 9pt)
    #grid(columns: (1fr, 1fr), column-gutter: 14mm, row-gutter: 0pt,
      ..(
        ([Document], [#doc-short — #doc-kind]),
        ([Date], [Version #doc-version of #doc-date]),
        ([Status], [#doc-status]),
        ([Author], [#doc-author]),
      ).map(((k, v)) => block(width: 100%, inset: (y: 5pt), stroke: (bottom: 0.5pt + hairline),
        grid(columns: (24mm, 1fr), text(fill: ink-muted, k), text(weight: 600, v))))
    )
    #v(5mm)
    #text(size: 8pt, fill: ink-muted)[#if cover-caption != "" [#cover-caption · ]#link("https://" + doc-repo)[#doc-repo]]
  ]
  #place(bottom, block(width: 100%, height: 6mm, fill: gradient.linear(brand, brand-2)))
]

// ---------------------------------------------------------------- Pages
#set page(
  paper: "a4",
  margin: (top: 24mm, bottom: 22mm, x: 20mm),
  header: context {
    set text(size: 7.5pt, fill: ink-muted)
    // chapter valid on this page (also if it starts here)
    let page = here().page()
    let chapters = query(heading.where(level: 1)).filter(h => h.location().page() <= page)
    grid(columns: (1fr, auto),
      [#doc-short · #doc-kind],
      if chapters.len() > 0 { chapters.last().body } else { [] })
    v(-3pt)
    line(length: 100%, stroke: 0.5pt + hairline)
  },
  footer: context {
    set text(size: 7.5pt, fill: ink-muted)
    line(length: 100%, stroke: 0.5pt + hairline)
    v(-3pt)
    grid(columns: (1fr, auto),
      [Version #doc-version · #doc-date],
      text(weight: 600, fill: ink)[#counter(page).display() / #counter(page).final().first()])
  },
)
#counter(page).update(1)

// ---------------------------------------------------------------- Headings
#show heading: set text(font: head-font, fill: ink)
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  v(2mm)
  block(width: 100%, below: 7mm)[
    #text(weight: 700, size: 20pt, it.body)
    #v(-2mm)
    #line(length: 100%, stroke: 2pt + brand)
  ]
}
#show heading.where(level: 2): it => block(above: 7mm, below: 3.2mm, sticky: true,
  text(weight: 700, size: 12.5pt, it.body))
#show heading.where(level: 3): it => block(above: 5mm, below: 2.5mm, sticky: true,
  text(font: body-font, weight: 600, size: 10pt, fill: ink-soft, it.body))

// ---------------------------------------------------------------- Tables
// pandoc wraps tables in figures - these may break across pages.
#show figure.where(kind: table): set block(breakable: true)
#show figure.where(kind: table): set align(left)
#show figure: set block(above: 3mm, below: 4mm)
#set table(
  inset: (x: 6pt, y: 4.2pt),
  stroke: (x, y) => (bottom: 0.5pt + hairline),
  fill: (x, y) => if y == 0 { ink } else if calc.even(y) { surface-1 } else { none },
)
#show table: set text(size: 8.3pt)
#show table: set align(left)
#show table.cell.where(y: 0): set text(fill: white, weight: 600)
#show table.cell.where(x: 0): set text(weight: 600)
#show table: it => block(width: 100%, it)

// ---------------------------------------------------------------- Code
#show raw.where(block: false): it => box(fill: surface-1, inset: (x: 2.5pt), outset: (y: 2pt), radius: 2pt, it)
#show raw.where(block: true): it => block(width: 100%, fill: surface-1, inset: (x: 9pt, y: 7pt),
  radius: 3pt, stroke: (left: 2.5pt + brand), breakable: false, it)

// ---------------------------------------------------------------- Callouts
// note, tip, important: cyan; warning, caution: pink (as in the user manual)
#let callout(kind, label, body) = {
  let c = if kind in ("warning", "caution") { brand-2 } else { brand }
  block(width: 100%, fill: c.lighten(90%), inset: (x: 10pt, y: 7pt), radius: 3pt,
    stroke: (left: 3pt + c), breakable: false, above: 3mm, below: 4mm)[
    #text(font: head-font, weight: 700, size: 7.5pt, fill: c, tracking: 0.6pt, upper(label))
    #v(-1mm)
    #body
  ]
}

// ---------------------------------------------------------------- Lists, images
#set list(indent: 2pt, body-indent: 6pt, marker: text(fill: ink-muted)[•])
#set enum(indent: 2pt, body-indent: 6pt)
#show image: set align(center)

// ---------------------------------------------------------------- Contents
#page(header: none)[
  #text(font: head-font, weight: 700, size: 20pt)[Contents]
  #v(-2mm)
  #line(length: 100%, stroke: 2pt + brand)
  #v(4mm)
  #show outline.entry.where(level: 1): it => {
    v(3pt)
    text(weight: 600, it)
  }
  #outline(title: none, depth: 2, indent: 1.2em)
]

$body$
