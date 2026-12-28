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
X1 230 V ── EMI filter ── fuse ── IRM ── +5V ──┬── LDO ── +3V3 ── ESP32-S3-WROOM-1U ── WiFi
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
| X1 | 1 L, 2 L, 3 N, 4 PE | mains input 230 V AC; L doubled | 2200325 / 2200332 | [FIXED] |
| X2 | 1 COM, 2 COM, 3 NC, 4 NO | potential-free changeover contact of K1; COM doubled | 2200325 / 2202344 | [FIXED] |
| X4 | 1 +3V3, 2 GND, 3 IO1, 4 IO2, 5 IO3 | external IOs with supply | 2278351 / 1773604 | [FIXED] |
| USB-C | – | console and flashing (5.3); designator X1 on the USB sheet collides with X1A/X1B, renumbering **[OPEN]** | Würth 629722000214 | [FIXED] |

- **[FIXED]** Load on the relay contact as in ECL9370-S3: 230 V AC loads (pumps, actuators) up to
  8 A, protected by the installation's line protection (user, 2026-12-29). X2 therefore belongs to
  the mains area: reinforced insulation between X2/contact side and SELV, and X2 treated as a
  separate mains potential (it may carry another phase) towards L/N of X1 (6).
- **[OPEN]** Rated voltage and current of the Phoenix headers and plugs, from their data sheets.
- **[OPEN]** Labels on the X4 plug say `GPIO0`, `GPIO2`, `GPIO3`; the nets are IO1–IO3 on
  GPIO4, GPIO2, GPIO3. Labels to be aligned with the pin table (5.2).

## 5. Function Groups

### 5.1 Power Supply

- **[FIXED]** Mains input with EMI filter: Y capacitors 2 × 2.2 nF / 2 kV from L and N to PE,
  ferrites 110 Ω / 5.4 A in L and N, X capacitor 330 nF / 305 V behind the ferrites, fuse F1 in L
  before the IRM. A third ferrite connects the shield net `SHLD` to PE.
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
- **[FIXED]** Mean Well IRM module, 5 V output with 10 µF and 100 nF.
- Space in the enclosure (drawing ME 22,5 UT/FE, 2908838, in [`datasheets/ME-22-5/`](datasheets/ME-22-5/)):
  the PCB stands in a 2 mm guide slot; component side 15.7 ±0.32 mm to the housing wall (worst
  case 15.38 mm), solder side 1.9 mm (solder joints and flat SMD parts only). The component height
  limits the module, not the board area.
- **[FIXED]** Module **Mean Well IRM-03-5** (3 W, 5 V, 0.6 A, 37 × 24 × 15 mm; user, 2026-12-29):
  the strongest candidate that fits the height. Not a drop-in for the IRM-02: larger footprint and other pin
  positions, needs its own footprint. The design uses the IRM-02-5 (0.4 A), which is below the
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
- **[FIXED]** USB VBUS can supply +5V via diode D2 for flashing without mains.
- Power budget from the data sheets (worst case: everything at its peak at the same time; the
  LDO passes the 3.3 V current through, so it counts 1:1 at 5 V):

| Consumer | Rail | Current from 5 V | Source |
|---|---|---|---|
| ESP32-S3-WROOM-1U, WiFi transmitting (802.11b, 20.5 dBm, 100 % duty) | 3.3 V | 355 mA peak | WROOM-1 data sheet, table 6-4 |
| CPU load in addition (240 MHz, both cores, PSRAM) | 3.3 V | up to about 50 mA (margin; the TX value is measured with the CPU idle) | ESP32-S3 data sheet, table 5-9 |
| CP2102N (only with USB connected) | 3.3 V | about 10 mA | CP2102N data sheet, table 3.2 |
| SPX1117 ground current, power LED | 3.3 V | about 10 mA | estimate |
| Relay K1 (5 V coil, 113 Ω) | 5 V | 44 mA | HF118F data sheet |
| Status LED FZ2812-1204 (3 × 12 mA at full white) | 5 V | up to 37 mA (firmware default brightness 80/255: about 12 mA) | FZ2812 data sheet |
| **Total** | | **about 0.46–0.51 A peak** | |

- The WiFi peaks last only milliseconds; the average is far lower. The IRM-03-5 covers the worst
  case with about 20–30 % reserve; the IRM-02-5 does not. Espressif recommends a supply of at least
  500 mA for the module.

- **[PROPOSED]** Voltage supervisor on CHIP_PU (TLV803, threshold about 2.9 V) in addition to the
  RC, as in ECL9370-S3; Espressif recommends it for slow or unstable supplies.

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

- **[FIXED]** USB-C (Würth 629722000214), CC1/CC2 with 5.1 kΩ to GND, shield to `SHLD`.
- **[FIXED]** USB-UART bridge **CP2102N-A02-GQFN28** on UART0, supplied from +3V3 (10 µF,
  100 nF), RST via 1 kΩ to +3V3; VBUS sense through
  22 kΩ / 47.5 kΩ with 1 µF.
- **[FIXED]** Auto-download circuit with two NPN transistors and 22 kΩ base resistors on DTR/RTS
  to CHIP_PU and GPIO0, as on the DevKitC-1.
- **[FIXED]** Three bidirectional TVS diodes on VBUS, D+ and D−; ferrite 600 Ω / 1 A in VBUS.

### 5.4 Relay

- **[FIXED]** Relay **HF118F/005-1ZS1** (5 V coil, one changeover contact), N-channel MOSFET low
  side, 10 kΩ gate pull-down (relay off without firmware), freewheeling diode 1N4148 at the coil.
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
  **[OPEN]** Capacitor value (tens of pF, within the 400 pF budget of an I²C line together with
  the cable), TVS type (3.3 V working voltage, low capacitance), whether IO3 gets the same
  circuit, series resistor, current limit for +3V3 on X4.
- Background: the filter of the first design (2 × 100 nF per line) is about 500 times the 400 pF
  allowed per I²C line, so I²C would not work even at 100 kHz.
- **[OPEN]** Pull-ups 4.7 kΩ to +3V3 that can be connected by a solder jumper, so that IO1/IO2
  stay usable as plain IOs; I²C only over short cables (below about 1 m), longer ones need a bus
  buffer (e.g. P82B715).

### 5.6 Status LED, Buttons

- **[FIXED]** Addressable RGB LED **FZ2812-1204** on +5V with 100 nF, data from GPIO38.
- **[FIXED]** Data level: the LED runs on 5 V, the ESP32 drives 3.3 V; with V_IH = 0.7 · VDD
  the input needs 3.5 V. Level shifter **SN74AHCT1G125** (SOT-23-5) on +5V with 100 nF and 33 Ω
  in the data line, as in ECL9370-S3 (user, 2026-12-29). Not chosen: the LED on
  3.3 V, since its operation there is not assured and its up to 37 mA would load the 3.3 V
  regulator (5.1).
- **[FIXED]** Power LED (Würth 155124RV73200, red/green) switched by an N-MOSFET from CHIP_PU,
  1 kΩ per colour.
- **[FIXED]** RESET button on CHIP_PU and BOOT button on GPIO0, each with 100 nF.
- **[OPEN]** Designators of the LED and button sheet are not annotated yet.

## 6. Safety

- **[PROPOSED]** Mains and low voltage spatially separated with a continuous isolation zone
  (reinforced insulation), values as in ECL9370-S3: pollution degree 2, overvoltage category III,
  6.0 mm clearance and creepage between mains and SELV, 3.0 mm between different mains
  potentials, 6.0 mm from mains copper to the enclosure. Values from IEC 60664-1 **[unverified]**.
- **[OPEN]** The design requires a minimum track gap of 0.4 mm; the isolation distances above
  are to be checked against the existing layout.
- **[PROPOSED]** Implementation in KiCad with net classes and a rule file `HMS-GW-S3.kicad_dru`,
  slots on `Edge.Cuts` where the distance is tight.
- Y capacitors to PE: PE must be connected (X1.4); leakage current of 2 × 2.2 nF to be checked
  **[OPEN]**.

## 7. Mechanics

- **[FIXED]** Enclosure **Phoenix Contact ME** (modular electronics housing): lower part 2908838,
  upper part 2907761.
- **[OPEN]** PCB outline and component-free areas from the Phoenix drawing for this housing;
  component height (IRM, relay, USB-C) against the upper part; access to USB-C and buttons;
  position of the SMA socket for the external antenna (5.2).

## 8. PCB (Parameters for KiCad)

| Parameter | Value | Status |
|---|---|---|
| Layers | 2 | [FIXED] |
| Thickness | 1.5 mm ± 0.14 mm | [FIXED] |
| Copper | 35 µm | [FIXED] |
| Material | FR4, Tg ≥ 130 °C, CTI ≥ 175, UL94-V0, RoHS | [FIXED] |
| Surface | ENIG | [FIXED] |
| Solder mask | white, vias tented and filled | [FIXED] |
| Silkscreen | black, both sides | [FIXED] |
| Minimum track / gap | 0.6 mm / 0.4 mm | [FIXED] |
| Quality | IPC-A-600 class 2, UL 796, electrically tested | [FIXED] |
| Outline | milled, from the ME housing drawing | [FIXED], drawing [OPEN] |
| Fiducials | 4 | [FIXED] |
| Manufacturer and assembly | [OPEN]; **[PROPOSED]** JLCPCB as in ECL9370-S3 | [OPEN] |
| Passives | 0805 where possible | [PROPOSED] |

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
| Power supply | Mean Well IRM-02-5 → proposed IRM-05-5 (5.1) | [OPEN] |
| X capacitor | 330 nF / 305 V | [FIXED] |
| Y capacitors | 2.2 nF / 2 kV (2 ×) | [FIXED] |
| Ferrites mains | 110 Ω / 5.4 A (3 ×) | [FIXED] |
| Fuse | type and rating [OPEN] | [OPEN] |
| 3.3 V | SPX1117M3-L-3.3 | [FIXED] |
| MCU | ESP32-S3-WROOM-1U-N16R8 | [FIXED] |
| USB-C | Würth 629722000214 | [FIXED] |
| USB-UART | Silicon Labs CP2102N-A02-GQFN28 | [FIXED] |
| Relay | Hongfa HF118F/005-1ZS1 | [FIXED] |
| Status LED | FZ2812-1204 | [FIXED] |
| Power LED | Würth 155124RV73200 | [FIXED] |
| Ferrites signals | 600 Ω / 1 A | [FIXED] |

Manufacturer part numbers of the passives, transistors, TVS diodes and buttons are taken from the
design during the KiCad import and checked against the data sheets.

## 10. Verification [PROPOSED]

| Area | Test |
|---|---|
| Power supply | voltages and ripple, mains dip, full load with relay, LED and WiFi transmitting; inrush current with shunt or current clamp (cold and warm, switched on at the peak several times), target I²t ≤ 0.79 A²s for F1 |
| Firmware | merged.bin from CI flashed via USB-C, boot tests of the esp32-testbench (`test/`) |
| Relay and IO | switching via web GUI and MQTT, relay off during power-up, reset and OTA |
| Safety | clearance and creepage in the layout and on the assembled board, PE connection |
| Mechanics | STEP against the ME housing drawing, trial fit |
| WiFi | RSSI at the installation site with the chosen external antenna |

## 11. Open Points

1. Power supply module IRM-03-5: check the height with the STEP models in KiCad, own footprint, bulk capacitor (5.1)
2. Cable length and antenna type for the antenna outside the distribution box (5.2)
3. IO protection: capacitor value, TVS type, IO3, series resistor; I²C pull-ups (5.5)
4. ME housing drawing: outline, keep-outs, heights (7)
5. Creepage and clearance in the layout (6)
6. Annotation of the LED sheet (5.6); X4 plug labels and USB-C designator (4)
7. Manufacturer and assembly (8)

## 12. Sources

- User's first design, schematic revision 0 (2026-10-29) and PCB fabrication specification
- ECL9370-S3, `controller/hardware/Specification.md` and `controller/hardware/kicad/KiCad.md`
- Data sheets, drawings and 3D models in [`datasheets/`](datasheets/), a private submodule
  (`HMS-GW-S3-datasheets`; third-party documents are not published), index in
  [`datasheets/README.md`](datasheets/README.md); file names `<Part>_<DocumentType>.<ext>`,
  subfolder `<Part>/` from two documents per part
