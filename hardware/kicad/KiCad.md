# HMS-GW-S3 – KiCad

Status: 2026-12-29. How to work in KiCad: rules for schematic and layout of the gateway PCB.
Concrete values (outline, layers, clearances, components, sheet list, placement) are not here but
in the [hardware specification](../Specification.md). The rules follow
[ECL9370-S3](https://github.com/danielguedel/ECL9370-S3) (`controller/hardware/kicad/KiCad.md`).

## 1. Project and Library

- KiCad 10. Project `HMS-GW-S3` in this folder.
- KiCad files are changed only through the Konnect MCP tools, never as text.
- Project library in `lib/`: symbols (`HMS-GW-S3.kicad_sym`), footprints (`HMS-GW-S3.pretty/`),
  3D models (`HMS-GW-S3.3dshapes/`). Included relatively via `${KIPRJMOD}`, no absolute paths.
- Footprints only from the manufacturer drawing or STEP model; never guess a pinout. A new or
  compared footprint stays **unverified** in the specification until the user releases it.

## 2. Schematic

- Hierarchical sheets, one per function block. Hierarchical labels only at sheet boundaries,
  local labels inside a sheet, no global labels. On the overview sheet, connect the sheet pins
  of blocks that belong together directly.
- Every sheet carries a comment block at the top: purpose, assumptions, open points.
- Net names: upper case, descriptive, no spaces, e.g. `+3V3`, `+5V`, `GND`, `UART0_TXD`,
  `RELAY_EN`. Suffix `_N` = active low.
- Reference designators: R, C, D (diodes/TVS), K (relays), Q, U, F, J (connectors), TP (test
  points), FB (ferrite), X (terminals).
- Every part has the fields `Footprint`, `MPN`, `Manufacturer`, `Value`, and `LCSC` where JLCPCB
  assembles it. No part without a footprint. Unpopulated parts are marked `DNP`.
- Every supply has exactly one `PWR_FLAG`. Decoupling: 100 nF per supply pin, bulk capacitor per
  sheet or area.
- Text in English.
- Compliance and warning symbols use the symbol font **Mooretronics** (private submodule,
  `hardware/datasheets/Mooretronics/`; install it on every machine with KiCad). Each letter is a
  symbol, digits and punctuation are missing: only for single symbols, never as the default font.
  All other text stays in the KiCad font. Which symbols: specification, section 8. Konnect's
  schematic text tool cannot set a font, so these texts are placed in the KiCad GUI.
- ERC without errors. Warnings only with a comment in the schematic.

**Drawing**
- Connect parts directly to the IC or connector with wires (pull-ups, reset RC, ESD, CC
  resistors); labels only where a wire would get confusing.
- Decoupling capacitors directly above their IC, assigned by supply pin.
- Supplies at the top, ground at the bottom; ground always with the ground symbol, not a label.
- Signals at the top, test points at the bottom, all test points with the same symbol and
  orientation.
- Mark function groups with a frame and a title, in particular the mains area and the SELV area.

## 3. Layout

**Placement**
- Place block by block: one block per IC, passive parts with the signal pad on the line of the
  IC pin (straight track), the other pad via a via to the plane.
- Input and output side of a block separated; order on the supply path as in the schematic.
- Component spacing by part type (SMD, QFN, THT), based on the assembler's minimums.
- ESP32-S3 module at the board edge with the antenna keep-out from the data sheet: no copper,
  no parts, no tracks under and in front of the antenna, on any layer.

**Routing**
- 45° corners. Tracks leave pads and vias straight; no bend inside the copper.
- Route symmetrically; differential pairs mirror-symmetric.
- Vias next to pads: copper ring 0.35 mm from every pad (vias are filled with solder mask), 0.15 mm from the
  component outline on the silkscreen, otherwise behind it; texts and courtyard do not count
  (specification section 8, checked by the rule file). Holes of vias at most 0.5 mm.

**Mains and low voltage**
- Mains area and low voltage spatially separated with a continuous isolation zone. No track and
  no copper pour in the isolation zone, on any layer.
- Slots (outline on `Edge.Cuts`) where the distance is tight.
- Clearances via net classes and custom rules (`HMS-GW-S3.kicad_dru`), not checked by hand.

**USB**
- D+/D− as a differential pair (net names ending in P/N), own net class, over a continuous
  reference plane without layer change. ESD protection symmetrically at the connector.

**Power supply and relay**
- Switching loop of the buck (input capacitor, switch, inductor) small and tight.
- Freewheeling diode directly at the relay coil, short coil loop.

**Mechanics and service**
- Connectors at the edge mechanically supported; large pads for connectors with high mating
  force.
- Buttons accessible with the enclosure open.
- Test points for all supplies and important signals (`+5V`, `+3V3`, `GND`, UART0 TX/RX,
  relay driver).
- Reference texts: 1.0 mm high, stroke 0.15 mm, on a 0.1 mm grid, outside the courtyard, centred on the part and
  as close as allowed (0.05 mm to the own courtyard, 0.25 mm to others, 0.15 mm to pads, outlines, vias and
  other texts). Lying parts below (0°), otherwise above; upright parts left (90°), otherwise right; then a short
  side, right before left. Large parts such as the relay on the short side of pin 1, 0°. If centred is not possible,
  flush with a corner; left out if there is no space (specification section 8). Placed after the tracks of a
  group; target positions as temporary texts on User.Comments.
- Silkscreen: terminal labels, version, date, mounting direction, symbols (font Mooretronics, see 2).

## 4. Checks and Output

- Import the manufacturer's design rules, DRC without errors. Exceptions only with a comment.
- Check the 3D view against the enclosure (STEP export).
- Output: Gerber, drill files, BOM (CSV), placement data (CPL), schematic PDF, assembly drawing,
  STEP.
- Fabrication data per ordered revision in `fabrication/rev-A/`, `rev-B/`, … Only these folders
  are committed (`.gitignore`).
- Before ordering: print 1:1 and hold it against the real counterparts (terminals, enclosure).
