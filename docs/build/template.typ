// pandoc template (Typst) for the documents in docs/ - docs/build/build-pdf.sh.
// From the skill docs-pdf (github.com/danielguedel/claude-skills): the same in
// every repo. Project-specific: colours and fonts in docs/build/brand.typ,
// documents, language and images in docs/build/config.sh.
//
// Layout: dark ink for the cover head, headings, table heads and rules, the
// brand colour sparingly as the accent, brand-2 only at the end of the bar at
// the bottom of the cover. The metadata doc-kind (Specification, User Manual,
// ...) names the document on the cover and in the page head; doc-lang (de,
// en) chooses the language of the fixed texts. Images are optional: without
// cover-image or header-logo the places stay empty. GitHub alerts
// (> [!TIP], > [!WARNING]) become callout boxes (docs/build/alerts.lua).

#import "brand.typ": *

#let doc-title = [$title$]
#let doc-subtitle = [$subtitle$]
#let doc-short = "$short-title$"
#let doc-kind = "$doc-kind$"
#let doc-lang = "$doc-lang$"
#let doc-version = "$version$"
#let doc-date = "$date$"
#let doc-status = "$status$"
#let doc-author = "$author$"
#let doc-repo = "$repo$"
#let cover-image = "$cover-image$"
#let cover-caption = "$cover-caption$"
#let header-logo = "$header-logo$"

// fixed texts
#let t = if doc-lang == "de" {
  (document: "Dokument", date: "Stand", status: "Status", author: "Autor", contents: "Inhalt",
   version: (v, d) => [Version #v vom #d])
} else {
  (document: "Document", date: "Date", status: "Status", author: "Author", contents: "Contents",
   version: (v, d) => [Version #v of #d])
}

// Polyfill as in pandoc's default template.
#let horizontalRule = line(length: 100%, stroke: 0.5pt + hairline)
#let divider = if "divider" in std { divider } else { horizontalRule }

#set document(title: doc-title, author: doc-author)
#set text(font: body-font, size: 9.5pt, fill: ink, lang: doc-lang)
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
        (t.document, [#doc-short — #doc-kind]),
        (t.date, (t.version)(doc-version, doc-date)),
        (t.status, [#doc-status]),
        (t.author, [#doc-author]),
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
  #text(font: head-font, weight: 700, size: 20pt)[#t.contents]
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
