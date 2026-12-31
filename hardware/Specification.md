# HMS-GW-S3 – Hardware Specification

Status: 2026-12-28. Hardware of the HMS-GW-S3 gateway: its own PCB with the ESP32-S3 module,
an on-board mains power supply and a Phoenix Contact enclosure. What the gateway can do: [`docs/HMS-GW-S3_Specification_v1.md`](../docs/HMS-GW-S3_Specification_v1.md). How to work in KiCad:
[`kicad/KiCad.md`](kicad/KiCad.md). Firmware: [`software/Specification.md`](../software/Specification.md).

Markers: **[FIXED]** decided by the user, **[PROPOSED]** proposed by Claude, not yet confirmed,
**[OPEN]** to be clarified. Nothing is marked fixed that the user has not confirmed.
Values marked [FIXED] without a date come from the user's first design (schematic revision 0,
2026-10-29), which this specification takes over. Working rules and safety values follow the
controller of [ECL9370-S3](https://github.com/danielguedel/ECL9370-S3).

## 1. Purpose and Scope

This document holds all hardware decisions of the gateway: functions, components, values,
mechanics, safety and the PCB parameters for KiCad (section 8). It is the governing source for
the hardware. The firmware is described only as far as it puts requirements on the hardware.

## 2. System Overview

The gateway reads the Hoymiles HMS-800W-2T over WiFi (DTU protocol), serves the web dashboard
and publishes to MQTT. The hardware adds a relay output with a changeover contact, three
external IOs and a status LED. The PCB replaces the ESP32-S3-DevKitC-1 used so far.

```
X1 230 V ── fuse ── EMI filter ── IRM ── +5V ──┬── LDO ── +3V3 ── ESP32-S3-WROOM-1U ── WiFi
                                               ├── relay K1 ── X2 (COM, NC, NO)    │
                                               └── WS2812-type LED                 ├── X4 (3V3, GND, 3 IOs)
                         USB-C ──── CP2102N ── UART0, auto-download ──────────────┘
```

## 3. Fixed Constraints

- **[FIXED]** Own PCB with the ESP32-S3 module, not a carrier for the DevKit (user 2026-12-28).
- **[FIXED]** Own mains power supply on the PCB with a Mean Well IRM module (user 2026-12-28).
- **[FIXED]** Phoenix Contact enclosure (user 2026-12-28), series ME (7).
- **[FIXED]** The existing firmware (ESP-IDF build, GitHub Actions) runs on the PCB. Pin defaults
  may change; they are configurable in the web GUI and stored in `config.json`, the defaults in
  `include/config.h` follow the pin table (5.2).

## 4. Interfaces

All terminals are Phoenix Contact, pluggable (header on the PCB, plug on the wire).

| Terminal | Pins | Function | PCB header / plug | Status |
|---|---|---|---|---|
| X1 | 1 L, 2 N, 3 free, 4 PE | mains input 230 V AC | 2200325 / 2200332 | [FIXED] |
| X2 | 1 free, 2 NC, 3 COM, 4 NO | potential-free changeover contact of K1 | 2200325 / 2202344 | [FIXED] |
| X4 | 1 +3V3, 2 GND, 3 IO1, 4 IO2, 5 IO3 | external IOs with supply | 2278351 / 1773604 | [FIXED] |
| USB-C | – | console and flashing (5.3); designator X1 on the USB sheet collides with X1A/X1B, renumbering **[OPEN]** | HRO TYPE-C-31-M-12 (5.3) | [FIXED] |

- **[FIXED]** Load on the relay contact as in ECL9370-S3: 230 V AC loads (pumps, actuators) up to
  8 A, protected by the installation's line protection (user, 2026-12-29). X2 therefore belongs to
  the mains area: reinforced insulation between X2/contact side and SELV, and X2 treated as a
  separate mains potential (it may carry another phase) towards L/N of X1 (6).
- **[FIXED]** Swapped plugs (user, 2026-12-29): X1 and X2 use the same header, so a plug in the wrong
  header must not short L, N or PE. With the mains plug in X2, L meets the free pin 1, COM (pin 3)
  the free pin of the mains plug, N and PE lie on NC and NO, which the relay never joins. With the
  relay plug in X1 nothing is joined, since the PCB does not connect the pins of X1.
  Keep this when changing either assignment. **[PROPOSED]** Coding profiles on both plugs as well.
- **[FIXED]** X1.3 stays free, so that RESET at the front keeps 6 mm to the mains (5.6).
- Footprints of the headers after the drilling plans of the Phoenix drawings (project library),
  **unverified** until released by the user. The solder pins of the 2200325 are in the order
  **3-1-2-4**, not 1-2-3-4. Its pads are 2.0 mm wide along the row, which
  leaves exactly the 3.0 mm required between mains nets (6). The board edge has a cut-out under both
  header types; its contour is in the footprints on `Dwgs.User`.
- **[OPEN]** Rated voltage and current of the Phoenix headers and plugs, from their data sheets;
  COM of X2 has a single terminal for the 8 A.
- **[OPEN]** Labels on the X4 plug say `GPIO0`, `GPIO2`, `GPIO3`; the nets are IO1–IO3 on
  GPIO4, GPIO2, GPIO3. Labels to be aligned with the pin table (5.2).

## 5. Function Groups

### 5.1 Power Supply

- **[FIXED]** Mains input with EMI filter: Y capacitors 2 × 2.2 nF from L and N to PE,
  ferrites 110 Ω / 5.4 A in L and N, X capacitor 330 nF / 305 V behind the ferrites, fuse F1 in L
  directly behind X1, in front of the filter, so that it also protects the capacitors (user,
  2026-12-29; in the first design it sat behind the X capacitor). A third ferrite connects the shield net `SHLD` to the functional earth `FE` (6). Otherwise the circuit is as in
  the first design (user, 2026-12-29).
- **[FIXED]** The Y capacitors stay, they divert burst (EN 61000-4-4) to PE; only approved types in a
  robust package (user, 2026-12-29). Selected: PSA FK20X222K502EFQ, 2.2 nF, X1/Y2 to IEC 60384-14
  (TUV, UL, CQC), 5 kV impulse, SMD 2220, 3.3 mm between the pads (3.0 mm required, 6). It replaces
  the 1206GC222KAT1A of the first design (no Y approval).
- **[FIXED]** Discharge resistors across the 330 nF: R19 and R20, 2 × 470 kΩ in series, 1206,
  200 V each (user, 2026-12-29), since X1 is pluggable. Time constant about 0.34 s with C3 at +10 %;
  from the 373 V peak (264 V AC) to 60 V in about 0.6 s. Two in series because of the voltage (187 V
  peak each); loss about 0.06 W at 230 V.
- F1 now also carries the charging pulse of the 330 nF, which the inrush calculation below does
  not include; covered by the measurement (10).
- **[FIXED]** Fuse F1 as in ECL9370-S3: SMD fuse, time-lag, 277 V AC, breaking capacity 1500 A
  (Schurter UMT-H series), soldered in, no holder (user, 2026-12-29). It only blows when the
  power supply module fails, which is a repair anyway; the high breaking capacity is needed on
  the house mains. **[FIXED]** Rating **T 1 A, Schurter UMT-H 3403.0274.11** (user, 2026-12-29), the
  same part as in ECL9370-S3 (melting integral 3.6 A²s at 10 × I_N). Sizing for the IRM-03-5 (data sheet in
  [`datasheets/IRM-03/`](datasheets/IRM-03/)): input current 40 mA typ. at 230 V, inrush 20 A typ.
  cold at 230 V. Limiting resistance ≈ 325 V / 20 A ≈ 16 Ω; input capacitor back-calculated from
  the hold-up time (40 ms, 3 W / 0.68, drop 325 → 100–150 V) ≈ 4 µF, calculated with 6.8 µF;
  τ ≈ 110 µs; I²t = I_p² · τ / 2 ≈ 0.022 A²s typ., 0.026 A²s worst case (253 V, switched on at
  the peak, I_p ≈ 22 A). That is below 1 % of the melting integral; the guide value for time-lag
  fuses at about 100 000 pulses is ≤ 22 %. Same uncertainties as in ECL9370-S3 (capacitance only
  back-calculated, warm start); measure on the prototype (Verification). The first design uses a Schurter OMT
  3403.0116.11 (T 1 A, 250 V AC, breaking capacity only 50–100 A, data sheet in
  [`datasheets/OMT/`](datasheets/OMT/)); it is replaced by the UMT-H type above.
- **[FIXED]** Mean Well IRM module, 5 V output with 10 µF and 100 nF, plus the bulk capacitor C27,
  470 µF / 25 V, 8 × 12 mm, the same part as in ECL9370-S3 (user, 2026-12-29). The data sheet of the
  IRM-03 gives no maximum capacitive load: measure the start-up on the prototype (10).
- Space in the enclosure (drawing ME 22,5 UT/FE, 2908838, in [`datasheets/ME-22-5/`](datasheets/ME-22-5/)):
  the PCB stands in a 2 mm guide slot; component side 15.7 ±0.32 mm to the housing wall (worst
  case 15.38 mm), solder side 1.9 mm (solder joints and flat SMD parts only). The component height
  limits the module, not the board area.
- **[FIXED]** Module **Mean Well IRM-03-5** (3 W, 5 V, 0.6 A, 37 × 24 × 15 mm; user, 2026-12-29):
  the strongest candidate that fits the height. Not a drop-in for the IRM-02: larger footprint and other pin
  positions; footprint from the KiCad library (`Converter_ACDC_MeanWell_IRM-03-xx_THT`), copied to the
  project library with pad 3 reduced to 2.3 × 2.0 mm (3.08 mm between L and N instead of 2.93 mm), pin
  positions and body compared with the data sheet drawing, **unverified** until released by the user. The design uses the IRM-02-5 (0.4 A), which is below the
  power budget below.

| Module | Output | Size (L × W × H) | Result |
|---|---|---|---|
| Mean Well IRM-02-5 (design) | 2 W, 0.4 A | 33.7 × 22.2 × 15 ±0.5 mm | fits the height (tight), too weak |
| Mean Well IRM-03-5 | 3 W, 0.6 A | 37 × 24 × 15 mm | fits the height (tight), about 20–30 % reserve |
| RECOM RAC05-05SK | 5 W, 1 A | 25.4 × 25.4 × 16.5 mm | too high, excluded |
| Mean Well IRM-05-5 / IRM-10-5 | 5 / 10 W | 45.7 × 25.4 × 21.5 mm | too high, excluded |

- **[OPEN]** Height: with the module at its maximum (15.5 mm) and the enclosure at its minimum
  (15.38 mm) the module touches the wall; the same applies to the IRM-02 of the design. Check in
  KiCad with the STEP models of enclosure and module (orientation of the PCB in the slot, module
  seated on the board).
- **[OPEN]** Bulk capacitor on +5V for the WiFi transmit peaks (for example 220–470 µF, within
  the module's maximum capacitive load).
- **[FIXED]** 3.3 V from a linear regulator **SPX1117M3-L-3.3** (SOT-223) on +5V, 10 µF and
  100 nF at input and output. At 0.5 A it dissipates about 0.85 W (1.7 V × 0.5 A); check the copper area for
  cooling **[OPEN]**.
- **[FIXED]** USB VBUS can supply +5V via a diode (D1 on the USB sheet, D2 in the first design)
  for flashing without mains. **[FIXED]** Schottky SS14 (user, 2026-12-29) instead of the first design's diode: the low drop
  leaves more headroom for the 3.3 V regulator.
- Power budget from the data sheets (worst case: everything at its peak at the same time; the
  LDO passes the 3.3 V current through, so it counts 1:1 at 5 V):

| Consumer | Rail | Current from 5 V | Source |
|---|---|---|---|
| ESP32-S3-WROOM-1U, WiFi transmitting (802.11b, 20.5 dBm, 100 % duty) | 3.3 V | 355 mA peak | WROOM-1 data sheet, table 6-4 |
| CPU load in addition (240 MHz, both cores, PSRAM) | 3.3 V | up to about 50 mA (margin; the TX value is measured with the CPU idle) | ESP32-S3 data sheet, table 5-9 |
| CP2102N (only with USB connected) | 3.3 V | about 10 mA | CP2102N data sheet, table 3.2 |
| SPX1117 ground current, power LED | 3.3 V | about 10 mA | estimate |
| Relay K1 (5 V coil, 113 Ω) | 5 V | 44 mA | HF118F data sheet |
| Status LED WS2812B-4020-V6 (3 × 12 mA at full white) | 5 V | about 36 mA (firmware default brightness 80/255: about 12 mA) | WS2812B-4020-V6 data sheet |
| **Total** | | **about 0.46–0.51 A peak** | |

- The WiFi peaks last only milliseconds; the average is far lower. The IRM-03-5 covers the worst
  case with about 20–30 % reserve; the IRM-02-5 does not. Espressif recommends a supply of at least
  500 mA for the module.

- **[FIXED]** Reset circuit as in ECL9370-S3 (user, 2026-12-29): voltage supervisor
  **TLV803SDBZR** (2.93 V, open drain, 100 nF) on CHIP_PU in addition to the RC of 10 kΩ and
  1 µF; Espressif recommends it for slow or unstable supplies. RESET button (5.6) and
  auto-download (5.3) act on the same line.

### 5.2 Processor

- **[FIXED]** Module **ESP32-S3-WROOM-1U-N16R8** (16 MB flash, 8 MB octal PSRAM, external
  antenna via u.FL), the same module as in ECL9370-S3 (user, 2026-12-29). The firmware runs
  unchanged: `custom_partitions.csv` and `sdkconfig.defaults` use 8 MB, the upper 8 MB stay free
  until a partition change (which OTA cannot deliver; only a USB flash).
- **[FIXED]** Antenna: the gateway sits in a distribution box, the antenna outside the box (user,
  2026-12-29). From the u.FL socket a pigtail to an SMA socket on the ME enclosure, from there an
  antenna cable to the antenna outside. **[FIXED]** SMA socket on the front of the enclosure, at the
  top (user, 2026-12-29). **[OPEN]** Cable length and antenna type (2.4 GHz, gain) depending on
  the box; candidates in the data sheets: TE 2487805-1 (antenna), TE CSI-SGFB-100-UFFR (pigtail).
- **[FIXED]** CHIP_PU with 10 kΩ to +3V3 and 1 µF to GND; decoupling 10 µF and 100 nF at 3V3.
- Rules for the GPIO assignment (Espressif hardware design guidelines, ECL9370-S3):
  - strapping pins (GPIO0, 3, 45, 46) not for drivers and not to external terminals;
  - GPIO35–37 are taken by the octal PSRAM on R8 modules;
  - relay drivers only on pins without a power-up glitch; **GPIO1/2 are not suitable**.
  - Main criterion for the IOs: IO1/IO2 as I²C (SDA/SCL) for sensor extensions. The ESP32-S3
    has no fixed I²C pins; the GPIO matrix routes SDA and SCL to any free GPIO, so the choice of
    pins does not restrict I²C.
- **[FIXED]** Pin table (user, 2026-12-29):

| Signal | First design | Firmware default up to v0.8.1 | PCB and firmware default |
|---|---|---|---|
| RELAY | GPIO1 | GPIO1 | **GPIO4**: no power-up glitch, no strapping function |
| IO1 (X4.3), I²C SDA | GPIO4 | GPIO2 | **GPIO5** |
| IO2 (X4.4), I²C SCL | GPIO2 | GPIO3 | **GPIO6** |
| IO3 (X4.5) | GPIO3 | GPIO4 | **GPIO7** (off the strapping pin GPIO3) |
| LED_DATA | GPIO38 | GPIO38 | GPIO38 |
| BOOT | GPIO0 | GPIO0 | GPIO0 |
| UART0 TX / RX | GPIO43 / 44 | GPIO43 / 44 | GPIO43 / 44 |

- GPIO4–7 are ADC1 channels (analogue inputs work with WiFi running) and lie side by side on one
  edge of the module: module pins 4–7, right after EN (WROOM-1 data sheet, figure 3-1).
- The firmware defaults in `software/include/config.h` follow this table. Only a new or
  factory-reset device takes them; existing devices keep their pins from `config.json`.

### 5.3 USB and Programming

- **[FIXED]** USB-C socket **HRO TYPE-C-31-M-12** (horizontal, SMD, LCSC C165948), CC1/CC2 with
  5.1 kΩ to GND, shield to `SHLD` (user, 2026-12-29: from JLCPCB, the horizontal socket ECL9370-S3
  had before 2026-11-03; replaces the Würth 629722000214 of the first design).
- **[FIXED]** Circuit behind the socket after ECL9370-S3, sheet `04_USB` (user, 2026-12-29); the
  values below follow it.
- **[FIXED]** USB-UART bridge **CP2102N-A02-GQFN28** on UART0, supplied from +3V3 (10 µF,
  100 nF), RST via 1 kΩ to +3V3; VBUS sense through
  22 kΩ / 47 kΩ with 1 µF.
- **[FIXED]** Auto-download circuit with two NPN transistors BC817-40 and 10 kΩ base resistors on DTR/RTS
  to CHIP_PU and GPIO0, as on the DevKitC-1.
- **[FIXED]** ESD protection ST USBLC6-2SC6 on D+, D− and VBUS (as in ECL9370-S3, instead of three
  single TVS diodes); ferrite 600 Ω / 1 A in VBUS, since VBUS can supply +5V here (5.1).

### 5.4 Relay

- **[FIXED]** Relay **HF118F/005-1ZS1** (5 V coil, one changeover contact). Driver as in
  ECL9370-S3 (user, 2026-12-29, replaces the N-MOSFET of the first design): NPN **BC817-40**,
  1 kΩ base resistor, 10 kΩ pull-down at the base (relay off without firmware), freewheeling
  diode **1N4148W** at the coil. ECL9370-S3 itself uses a make contact (HF32FV), here the
  changeover contact stays.
- Footprint `Relay_SPDT_Hongfa_HF118F-1Zx1` in the project library, drawn from the data sheet
  (bottom view mirrored) and compared with the Hongfa 3D model; COM = 11, NC = 12, NO = 14.
- Checked against the data sheet (HF118F, 2023 Rev. 2.00, [`datasheets/HF118F/`](datasheets/HF118F/)):
  type code 005 = 5 V coil, 1Z = changeover contact, S = plastic sealed, version 1 = 3.2 mm
  pinning, contact AgNi. VDE rating of the 1Z type **10 A 250 V AC at 85 °C**, enough for the
  8 A load (4); electrical endurance 10⁵ operations at 8 A 250 V AC (given for the make type).
  Coil–contact 5000 V AC, creepage above 8 mm, reinforced insulation to VDE 0700/0631. Coil 5 V,
  113 Ω ± 10 %: about 44 mA (220 mW), pick-up max. 3.5 V. Size 28.5 × 10.1 × 12.5 mm.
- Rated current of X2 checked: header MSTBO 2,5/4-G1PL (2200325) 16 A / 320 V (Phoenix data),
  plug PSPT 2,5/4-ST (2202344) 16 A / 300 V (distributor data, Phoenix data sheet to be added to
  the data sheets); COM is doubled. Enough for the 8 A load (4) (user, 2026-12-29: as in the data
  sheet).

### 5.5 External IOs (X4)

- **[FIXED]** Each IO with a ferrite 600 Ω / 1 A; +3V3 and GND to X4 filtered with ferrite and
  capacitors. The first design has 100 nF to GND on the MCU side and 100 nF to `SHLD` on the
  terminal side of each IO; on the IOs these are replaced by the protection below.
- **[FIXED]** Protection of the IOs, since they leave the enclosure: a small filter capacitor with
  a TVS diode (user, 2026-12-29); this replaces the 2 × 100 nF on IO1/IO2, so that I²C works.
- **[FIXED]** Circuit of IO1, IO2 and IO3 (user, 2026-12-29; TVS diode and series resistor after
  the sensor inputs of ECL9370-S3), from the terminal to the ESP32: TVS diode **TPD1E10B06DYAR**
  to GND (working voltage 5.5 V, typ. 12 pF), ferrite 600 Ω, 100 Ω in series, 47 pF C0G to GND.
- **[FIXED]** +3V3 on X4 through a resettable fuse with 100 mA hold and 250 mA trip current
  (**nSMD010**, 1206). Its resistance is 1.6 Ω when new and up to 15 Ω after it has tripped, so
  the supply on X4 is meant for sensors with a few 10 mA.
- Background: the filter of the first design (2 × 100 nF per line) is about 500 times the 400 pF
  allowed per I²C line, so I²C would not work even at 100 kHz.
- **[FIXED]** Pull-ups 4.7 kΩ to +3V3 (value as in ECL9370-S3), each connected by a solder jumper
  (JP1 SDA, JP2 SCL) that is open as delivered (user, 2026-12-29), so that IO1/IO2
  stay usable as plain IOs; I²C only over short cables (below about 1 m), longer ones need a bus
  buffer (e.g. P82B715).

### 5.6 Status LED, Buttons

- **[FIXED]** Addressable RGB LED **WS2812B-4020-V6** (Worldsemi, side view) on
  +5V with 100 nF, data from GPIO38 (user, 2026-12-29). It replaces the FZ2812-1204 of the first
  design, which JLCPCB does not list.
- **[OPEN]** The data sheet of the WS2812B-4020-V6 has no land pattern. The pads of the project
  footprint are derived from its package drawing; check them before ordering.
- **[FIXED]** Data level: the LED runs on 5 V, the ESP32 drives 3.3 V. The input needs
  V_IH = 0.55 · VDD = 2.75 V (data sheet; the FZ2812 needed 3.5 V), so the level shifter is now
  margin, no longer a must. Level shifter **SN74AHCT1G125** (SOT-23-5) on +5V with 100 nF and 33 Ω
  in the data line, as in ECL9370-S3 (user, 2026-12-29). Not chosen: the LED on
  3.3 V, since its operation there is not assured and its about 36 mA would load the 3.3 V
  regulator (5.1).
- **[FIXED]** Power LED (Würth 155124RV73200, red/green) switched by an N-MOSFET from CHIP_PU,
  1 kΩ per colour.
- **[FIXED]** RESET button on CHIP_PU, without its own capacitor as in ECL9370-S3 (the 1 µF of
  the RC is on the same line), and BOOT button on GPIO0 with 100 nF.
- **[FIXED]** Both buttons are HRO **K2-1114SA-A4SW-06** (right angle, SMD; user, 2026-12-29).
- **[FIXED]** Front from top to bottom (user, 2026-12-29): SMA socket, POWER, STATUS, BOOT, RESET.
  Heights from the middle of the enclosure: SMA +22.0 mm (centred in the width), POWER +15.5,
  STATUS +8.95, BOOT +2.35, RESET -5.4 mm. The four openings are 2 mm in diameter on one line,
  6.1 mm from the enclosure wall on the solder side.
- Limits of this layout: RESET has 6.07 mm to X1.1 (L); the front edge of the board ends at +18.1 mm;
  two buttons side by side need 7.75 mm.
- The buttons sit 2.8 mm behind the front edge, so their actuators end 0.2 mm (calculated) before the inside of
  the cover; they are pressed with a pin through the opening.
- **[OPEN]** Milling of the cover: rib and seat of the SMA nut, openings. A USB plug fits only with
  the front cover removed, since the SMA socket is in its way.

## 6. Safety

- **[FIXED]** (user, 2026-12-30, as working values) Mains and low voltage spatially separated with a continuous isolation zone
  (reinforced insulation), values as in ECL9370-S3: pollution degree 2, overvoltage category III,
  6.0 mm clearance and creepage between mains and SELV, 3.0 mm between different mains
  potentials, 6.0 mm from mains copper to the enclosure. Values from IEC 60664-1 **[unverified]**,
  to be checked before fabrication.
- **[OPEN]** The design requires a minimum track gap of 0.4 mm; the isolation distances above
  are to be checked against the existing layout.
- **[FIXED]** Implementation in KiCad with net classes (8) and the rule file `HMS-GW-S3.kicad_dru`
  (user, 2026-12-30), slots on `Edge.Cuts` where the distance is tight.
- **[PROPOSED]** Exceptions in the rule file: 0.5 mm across the ferrites FB1 and FB2 (same conductor),
  1.5 mm from the node between R19 and R20 to mains. The free pins X1.3 and X2.1 count as mains,
  because a swapped plug can put voltage on X1.3. The distance to the enclosure is not in the rule
  file yet.
- **[FIXED]** The design has no protective earth, only functional earth (user, 2026-12-29). The two
  sides divert separately (user, 2026-12-29):
  - Mains side: C1/C2 (Y2) to the net `PE` at X1.4. `PE` only serves interference suppression and
    belongs to the mains area: 6.0 mm to GND and `FE`, because it can carry mains voltage if a Y
    capacitor fails while X1.4 is not connected.
  - SELV side: net `FE` through the FE contact of the enclosure (X5) to the DIN rail, mandatory
    (user, 2026-12-29). Phoenix specifies this contact as functional earth only (data sheet
    107719_en_01, page 30).
  - `PE` and `FE` are never joined on the PCB, not even through a capacitor.
- **[FIXED]** SELV GND is coupled to `FE` through a capacitor (user, 2026-12-29). **[PROPOSED]** C28
  10 nF / 1 kV X7R 1206, with R21 1 MΩ in parallel against static charge and the open solder jumper JP3
  for a direct connection (to be tried on the prototype).
- Leakage current of C1 from L to `PE`: about 0.16 mA at 230 V; to be measured **[OPEN]**.
- **[PROPOSED]** Marking of X1.4 with the functional earth symbol, not the protective earth symbol.

## 7. Mechanics

- **[FIXED]** Enclosure **Phoenix Contact ME** (modular electronics housing): lower part 2908838,
  upper part 2907761.
- **[FIXED]** The FE contact of the lower part (fork, touches both sides of the PCB) connects the
  functional earth to the DIN rail (user, 2026-12-29). Contact area at the lower edge, centre 20 mm to the right of the
  middle seen from the component side (data sheet figure 17; STEP model of 2908838: 20.1 mm).
- **[PROPOSED]** Contact area on both sides, free of solder mask, joined by vias above the area;
  6.5 × 8 mm from 0.6 mm above the lower edge (figure 17: 2.5 × 6 mm from 1 mm). Footprint
  `FE_Contact_Phoenix_ME-22.5`, unverified.
- **[OPEN]** PCB outline and component-free areas from the Phoenix drawing for this housing
  (configurator, web code 0512);
  component height (IRM, relay, USB-C) against the upper part; access to USB-C and buttons;
  position of the SMA socket for the external antenna (5.2).

## 8. PCB (Parameters for KiCad)

| Parameter | Value | Status |
|---|---|---|
| Layers | 4 (user, 2026-12-29; first design: 2) | [FIXED] |
| Layer use | L1 parts and signals, L2 GND, L3 +3V3/+5V, L4 signals; no planes in the mains area, mains and SELV never overlap on different layers | [FIXED] (user, 2026-12-30) |
| Stack-up | JLCPCB standard for 4 layers (JLC04161H-7628): prepreg 0.21 mm, core 1.065 mm; prepreg thickness and εr (4.4 or 4.6) differ between sources, check when ordering | [FIXED] (user, 2026-12-30), values [OPEN] |
| Thickness | 1.6 mm (user, 2026-12-30; first design: 1.5 mm; Phoenix allows 1.4 to 1.8 mm) | [FIXED] |
| Copper | outer layers 35 µm, inner layers 17.5 µm (JLCPCB standard for 4 layers; user, 2026-12-30) | [FIXED] |
| Material | FR4, Tg ≥ 130 °C, CTI ≥ 175, UL94-V0, RoHS | [FIXED] |
| Surface | ENIG | [FIXED] |
| Vias | filled with solder mask and covered on both sides (JLCPCB "Plugged"), so that no moisture gets in; no epoxy filling (user, 2026-12-31). JLCPCB's conditions (read 2026-12-31): hole at most 0.5 mm, no solder mask opening on the via, at least 0.35 mm to other openings. The thermal vias in the pad of U3 cannot be filled this way | [FIXED] |
| Vias of the class Mains | the 0.8 mm hole is too large for filling, at most 0.5 mm | [OPEN] |
| Solder mask colour | white or another colour (user, 2026-12-31: not decided). JLCPCB needs a web of 0.13 mm for white and black, 0.10 mm for green, red, yellow, blue and purple (read 2026-12-31); the via rule below leaves 0.35 mm and fits all of them | [OPEN] |
| Solder mask expansion | 0, as in ECL9370-S3 (user, 2026-12-31) | [FIXED] |
| Silkscreen | both sides [FIXED]; colour follows the solder mask, black on white | [OPEN] |
| Minimum track / gap | 0.2 mm / 0.2 mm for signals (user, 2026-12-30; first design: 0.6 mm / 0.4 mm, stays for supplies) | [FIXED] |
| Quality | IPC-A-600 class 2, UL 796, electrically tested | [FIXED] |
| Outline | milled, from the ME housing drawing | [FIXED], drawing [OPEN] |
| Fiducials | 4 | [FIXED] |
| Component source | all parts from JLCPCB (user, 2026-12-29), numbers in 9 | [FIXED] |
| Manufacturer and assembly | JLCPCB as in ECL9370-S3 | [PROPOSED] |
| Passives | 0805 where possible | [PROPOSED] |
| Symbols in the schematic | symbol font Mooretronics, as in the first design, top level sheet: `e` ESD, `R` RoHS, `W` WEEE, `C` CE | [PROPOSED] |
| Symbols on the PCB | symbol font Mooretronics, as in the first design, silkscreen: `e` ESD, `W` WEEE; no CE mark | [PROPOSED] |

Net classes (signals and supplies **[FIXED]**, user, 2026-12-30; the other values **[PROPOSED]**):

| Class | Nets | Track | Clearance | Via / drill |
|---|---|---|---|---|
| Default | signals, GND (plane) | 0.2 mm | 0.2 mm | 0.5 / 0.3 mm |
| Power | +5V, +3V3, USB_VBUS | 0.6 mm | 0.4 mm; 0.2 mm between pads and at J1, U3, U5, U6 | 0.8 / 0.4 mm |
| USB | D+/D− before and after U5 | 0.3 mm, pair gap 0.2 mm | 0.2 mm | 0.5 / 0.3 mm |
| Mains | L, N, PE, relay contacts, free pins of X1 and X2 | 2.0 mm | rule file (6) | 1.6 / 0.8 mm |
| Mains_Discharge | node between R19 and R20 | 0.5 mm | rule file (6) | 0.8 / 0.4 mm |

- Vias next to pads, **[FIXED]** (user, 2026-12-31): the copper ring of the via keeps 0.35 mm to every solder
  mask opening, so to every pad (expansion 0), also on the same net and for all net classes, because the
  vias are filled with solder mask. JLCPCB does not say whether it measures from the hole or the ring; the
  ring is the safe reading. The ring keeps 0.15 mm to the component outline on the silkscreen; if the
  outline is in the way, the via goes behind it. Reference texts (moved at the end) and the courtyard do
  not count. Straight track from the centre of the pad; every GND pad has its own via. Checked by the rule
  file.
- Texts on the silkscreen, **[FIXED]** (user, 2026-12-31): 1.0 mm high, stroke 0.15 mm (JLCPCB's minimum, read
  2026-12-31), never smaller. Outside the courtyard, centred on the part, parallel to its edge and as close
  as allowed. If centred is not possible, flush with a corner of the outline. Without space the text is left
  out and shown only in the assembly drawing. Covered tracks do not count. Size and distances are checked by
  the rule file.
- Texts on the silkscreen, details, **[FIXED]** (user, 2026-12-31):
  - Distances: 0.05 mm to the courtyard of the own part, 0.25 mm to the courtyards of other parts (so that
    it is clear which part the text belongs to), 0.15 mm to pads, outlines, copper rings of vias and other
    texts.
  - Side: lying parts below (0°), otherwise above; upright parts left (90°), otherwise right; then a short
    side, right before left, below before above, the direction still follows the part. Large parts such as
    the relay: on the short side of pin 1, 0°. The corner comes only after all centred positions.
  - Grid 0.1 mm for the texts, rounded so that all distances are kept, at most 0.05 mm off the centre. The
    parts themselves stay where the straight tracks need them.
- USB: own field calculation without solder mask for the stack-up above (0.21 mm to the plane on L2): 90 to 92 Ω
  differential. With 0.2 mm tracks it would be 106 to 108 Ω.
- Relay contacts (8 A), **[FIXED]** (user, 2026-12-30): copper areas 3.5 mm wide with 45° corners, COM on
  L1, NC on L4, NO on both; 2.0 mm only at the NC pin of X2, between its neighbours. Estimate with
  the IPC-2221 formula: about 20 K at 8 A for 3.5 mm on one outer layer. The mains input is limited to 1 A by F1.

Schematic structure **[FIXED]** (sheets of the design):

| Sheet | Content |
|---|---|
| HMS-GW-S3 | top level: terminals X1, X2, X4, enclosure, fiducials, labels, revision notes |
| System | block connections |
| Power | EMI filter, fuse, IRM, LDO 3.3 V |
| Relay | K1 with driver |
| USB | USB-C, CP2102N, auto-download, ESD |
| ESP32-S3 | module, decoupling, CHIP_PU |
| LED | status LED, power LED, RESET and BOOT buttons |
| GPIO | filters for IO1–IO3, +3V3 and GND to X4 |

- **[PROPOSED]** Title block in KiCad with project name, revision and date only, no personal
  address and no copyright notice that conflicts with the repository licence (Apache 2.0).

Output **[PROPOSED]**: Gerber, drill files, BOM and CPL, schematic PDF, assembly drawing, STEP;
per ordered revision in `kicad/fabrication/rev-A/`, ….

## 9. Components

| Function | Component | Status |
|---|---|---|
| Enclosure | Phoenix ME, lower part 2908838, upper part 2907761 | [FIXED] |
| Terminals | Phoenix headers 2200325 (2 ×), 2278351; plugs 2200332, 2202344, 1773604 | [FIXED] |
| Power supply | Mean Well IRM-03-5 (5.1) | [FIXED] |
| X capacitor | 330 nF / 305 V | [FIXED] |
| Y capacitors | 2.2 nF, X1/Y2, SMD 2220 (2 ×) | [FIXED] |
| Ferrites mains | 110 Ω / 5.4 A (3 ×) | [FIXED] |
| Fuse | Schurter UMT-H 3403.0274.11, T 1 A (5.1) | [FIXED] |
| Discharge resistors | 2 × 470 kΩ, 1206 | [FIXED] |
| Bulk capacitor +5V | 470 µF / 25 V, 8 × 12 mm | [FIXED] |
| 3.3 V | SPX1117M3-L-3.3 | [FIXED] |
| MCU | ESP32-S3-WROOM-1U-N16R8 | [FIXED] |
| USB-C | HRO TYPE-C-31-M-12 | [FIXED] |
| USB-UART | Silicon Labs CP2102N-A02-GQFN28 | [FIXED] |
| Voltage supervisor | TI TLV803SDBZR | [FIXED] |
| USB supply diode | SS14 | [FIXED] |
| Relay driver | BC817-40, 1N4148W | [FIXED] |
| Relay | Hongfa HF118F/005-1ZS1 | [FIXED] |
| Status LED | Worldsemi WS2812B-4020-V6 | [FIXED] |
| LED level shifter | TI SN74AHCT1G125DBVR | [FIXED] |
| Power LED | Würth 155124RV73200 | [FIXED] |
| RESET and BOOT buttons | HRO K2-1114SA-A4SW-06 | [FIXED] |
| Ferrites signals | 600 Ω / 1 A | [FIXED] |
| IO protection | TI TPD1E10B06DYAR (3 ×) | [FIXED] |
| Fuse for +3V3 on X4 | TECHFUSE nSMD010 | [FIXED] |

JLCPCB availability (query of 2026-12-29; extended parts unless noted):

| Part | LCSC | Stock | Note |
|---|---|---|---|
| IRM-03-5 | C6969425 | 1706 | |
| TDK B32922C3334M189 (X2, 330 nF) | C341256 | 1412 | same capacitor as in the first design, other packing |
| PSA FK20X222K502EFQ (X1/Y2, 2.2 nF) | C3013447 | 3776 | two per board |
| Würth 74279221111 (mains ferrites) | C6848492 | 429 | three per board |
| CC1206KKX7RCBB103 (10 nF, 1 kV) | C107192 | 763419 | |
| 1206W4F1004T5E (1 MΩ) | C17927 | 2030467 | |
| 1206W4F4703T5E (470 kΩ) | C17997 | 113836 | two per board |
| KM477M025F12RR0VH2FP0 (470 µF) | C43839 | 123400 | |
| SPX1117M3-L-3-3/TR | C6862 | 65955 | |
| ESP32-S3-WROOM-1U-N16R8 | C3013946 | 17561 | |
| CP2102N-A02-GQFN28R | C964632 | 59329 | |
| HRO TYPE-C-31-M-12 | C165948 | 161992 | |
| USBLC6-2SC6 | C7519 | 31588 | |
| BC817-40 | C52801 | 307107 | |
| TLV803SDBZR | C132016 | 16709 | |
| SS14 (MDD) | C2480 | 2381331 | basic part |
| HF118F/005-1ZS1 | C5322223 | 667 | |
| 1N4148W | C81598 | 2527804 | basic part |
| IRLML6344TRPBF | C53550 | 40314 | |
| SN74AHCT1G125DBVR | C7484 | 9817 | |
| 155124RV73200 | C7164000 | 1954 | |
| Ferrite 742792651 | C2914338 | 24866 | six per board |
| TPD1E10B06DYAR | C3712135 | 18351 | three per board |
| nSMD010 | C70065 | 1134112 | |
| Phoenix 2278351 | C6077395 | 120 | |
| Phoenix 2200325 | C5485513 | 6 | two per board, enough for 3 boards **[OPEN]** |
| Fuse 3403.0274.11 | C6384960 | 0 | listed, not in stock; pre-order or solder by hand **[OPEN]** |
| WS2812B-4020-V6 | C52941387 | 26650 | replaces the FZ2812-1204 of the first design (not listed) |
| K2-1114SA-A4SW-06 | C136662 | 2719 | two per board; replaces the button 431256058716 of the first design (stock 0) |

Manufacturer part numbers of the passives, transistors, TVS diodes and buttons are taken from the
first design as a reference when the schematic is redrawn, and checked against the data sheets.

## 10. Verification [PROPOSED]

| Area | Test |
|---|---|
| Power supply | voltages and ripple, start-up with C27 (470 µF) cold and warm, voltage at X1 after unplugging (below 60 V within 2 s), mains dip, full load with relay, LED and WiFi transmitting; inrush current with shunt or current clamp (cold and warm, switched on at the peak several times), target I²t ≤ 0.79 A²s for F1 |
| Firmware | merged.bin from CI flashed via USB-C, boot tests of the esp32-testbench (`test/`) |
| Relay and IO | switching via web GUI and MQTT, relay off during power-up, reset and OTA |
| Safety | clearance and creepage in the layout and on the assembled board, FE contact to the DIN rail, isolation PE to GND/FE |
| Mechanics | STEP against the ME housing drawing, trial fit |
| WiFi | RSSI at the installation site with the chosen external antenna |

## 11. Open Points

1. Power supply module IRM-03-5: check the height with the STEP models in KiCad, release the footprint (5.1)
2. Cable length and antenna type for the antenna outside the distribution box (5.2)
3. IO protection (5.5): decided 2026-12-29; I²C with the intended cable to be measured on rev A
4. ME housing drawing: outline, keep-outs, heights (7)
5. Creepage and clearance in the layout (6)
6. Pads of the status LED and reach of the buttons to the front (5.6); X4 plug labels and USB-C designator (4)
7. Manufacturer and assembly (8)

## 12. Sources

- User's first design, schematic revision 0 (2026-10-29) and PCB fabrication specification
- ECL9370-S3, `controller/hardware/Specification.md` and `controller/hardware/kicad/KiCad.md`
- Data sheets, drawings and 3D models in [`datasheets/`](datasheets/), a private submodule
  (`HMS-GW-S3-datasheets`; third-party documents are not published), index in
  [`datasheets/README.md`](datasheets/README.md); file names `<Part>_<DocumentType>.<ext>`,
  subfolder `<Part>/` from two documents per part
