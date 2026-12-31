# Status

## Migration from PlatformIO to ESP-IDF (done 2026-12-28)

**Goal:** build the firmware only in GitHub Actions with Espressif's own tools (ESP-IDF,
esptool), no PlatformIO, so that the
[esp32-testbench](https://github.com/danielguedel/esp32-testbench) can flash and test prebuilt
images. [esp32s3-idf-test](https://github.com/danielguedel/esp32s3-idf-test) is the trial run
and the template for build setup and artifact layout (`merged.bin`, `flasher_args.json`,
`build-info.json`).

### Decisions

- **ESP-IDF with Arduino as a component**, not a port to pure ESP-IDF. Nearly all of the code
  uses Arduino APIs (WiFi, HTTPClient, Update, LittleFS, DNSServer, ESPAsyncWebServer,
  FastLED); a pure IDF port would rewrite networking, web and OTA without regression tests. It
  can follow module by module once the testbench covers the firmware.
- **Versions:** ESP-IDF v5.5.5 (container `espressif/idf:v5.5.5`), arduino-esp32 3.3.13
  (requires IDF >=5.3,<6.2). This is a jump from arduino-esp32 2.0.17 / IDF 4.4.
- **Build number = GitHub run number + 400.** It continues the series of the PlatformIO builds
  (last release: Build 375) and always increases. `include/buildnumber.txt` and
  `version_inc.py` are no longer used by the IDF build.
- **Version** comes from `version.txt`, the build date is the UTC build day.
- **One build workflow** (`build.yml`, every push and manual runs). A release does not rebuild:
  `release.yml` publishes the artifact of an existing build, so the released binary is the one
  that was tested, and firmware, manifest and tag cannot disagree on the build number.
- The partition table stays exactly as deployed (`custom_partitions.csv`); OTA cannot change it.

### Compatibility checks done

- App size: v0.7.2 is 1.16 MB, the app slots are 1.94 MB (`0x1F0000`).
- LittleFS: an Internet update runs on the *old* firmware, which writes the new filesystem image
  and remounts it to restore `/config.json`. The LittleFS library in arduino-esp32 2.0.17 already
  has the disk version 2.1 API (`lfs_fs_gc`, `lfs_fs_mkconsistent`), and name length (64) and
  block size (4096) match the new image generator (littlefs-python via `joltwallet/littlefs`).
  Still to be confirmed on hardware.
- Deployed bootloaders have app rollback enabled, like the new build; the Arduino core marks the
  booted image valid.
- MQTT: the client config is switched to the nested IDF 5 layout.

### Steps

1. Plan and branch: done.
2. IDF build skeleton (`CMakeLists.txt`, `main/`, `sdkconfig.defaults`, `version.txt`,
   `.github/workflows/build.yml`, `tools/collect_artifacts.py`), CI build green, size checked:
   done. App 1.27 MB, 36 % of the app slot free.
3. Flash `merged.bin` on the test board (never the productive gateway), smoke test over the serial
   console and the web UI: done on the testbench. Boots, AP and captive portal without config,
   WiFi, MQTT, web UI and the manifest check with config.
4. HMS-GW-S3 slot on the testbench and boot tests (`testbench.yml`, `test/`): done, 3 tests. The
   slot is committed to esp32-testbench and shares the board
   `/dev/dut-hms-gw-s3-8c5fdbb089a2f0119e2623b5d9065118` with the `esp32s3-idf-test` slot.
5. OTA test on the test board, done 2026-12-27: flashed v0.7.2 (Build 375: release
   `firmware.bin` and `littlefs.bin`, bootloader and partition table from the PlatformIO build),
   configured it through the web UI, then ran the Internet update from the dashboard against a
   manifest on the Pi pointing to v0.8.0 (Build 407). Firmware and filesystem were downloaded
   with MD5 check, `/config.json` was backed up, the new LittleFS image (disk v2.1) mounted by the
   old firmware and the config restored; the old bootloader started `app1` and the IDF firmware
   marked it valid. Configuration identical before and after (serial `config`).
   DTU test on 2026-12-28 with the same board on v0.8.0 (Build 407): PV, grid and inverter
   values plausible, MQTT and dashboard checked by the user, 18.7 h uptime including a night
   with the DTU unreachable, 174 KB heap free.
   **Not yet tested:** MQTT over TLS.
6. `release.yml` publishes an existing build; first release v0.8.0. Done 2026-12-28: merged to `main`,
   released as v0.8.0 (Build 408). Test board and productive gateway updated over the Internet
   update from the GitHub manifest, configuration kept.
7. Remove PlatformIO (`platformio.ini`, `version_inc.py`, `include/buildnumber.txt`, the IDF 4
   code path in `taskMQTT.cpp`), update CLAUDE.md, README and the specification: done 2026-12-28.

The migration is complete; PlatformIO is no longer part of the repository.

### Findings on the way

- FastLED 3.10.10 lacks `esp_psram` in its component requirements; added from the top-level
  `CMakeLists.txt`.
- The LED task overflowed its 3072-byte stack on IDF 5 (FastLED's RMT driver setup); now 6144.
  Caught by the testbench on the first boot after flashing.
- Pre-existing, not caused by the migration: log lines before `configLoad()` are dropped (log
  level still 0), so the "HMS-GW-S3 starting" banner and the LittleFS line never appear; and the
  logger drops lines it cannot get its mutex for within 50 ms, which happens during the boot
  ("All tasks started" is often missing).
- Pre-existing in v0.7.2: a crash (`InstrFetchProhibited`, PC `0x9`, i.e. a call through a stale
  pointer) right after "Max failures reached - cooling down" while the DTU was unreachable. The
  IDF build ran through the same failure cycles for minutes without it. No ELF of Build 375 exists
  to decode the backtrace (`0x420150f2 0x420151df`); release builds now ship the ELF in the
  artifact.
- Internal heap with WiFi, MQTT and web server up: v0.7.2 215 KB free (largest block 188 KB),
  IDF build 194 KB free (largest block 139 KB). Enough, but less headroom.
- Harmless: `ssl_client ... (-76)` errors when an HTTPS server closes without TLS close_notify
  (seen with both versions against the test server).

## PCB (KiCad)

Started 2026-12-28. Own PCB instead of the DevKitC-1: ESP32-S3 module, Mean Well IRM mains
supply on the board, Phoenix Contact enclosure (all three decided by the user). Structure and
working rules after ECL9370-S3: `hardware/Specification.md` (governing; takes over the user's
first design, schematic revision 0 of 2026-10-29: Phoenix ME housing, IRM, LDO, WROOM-1U,
CP2102N, relay HF118F, filtered IOs, 2-layer PCB), `hardware/kicad/KiCad.md`,
`hardware/datasheets/`.

Decided 2026-12-29 (details in `hardware/Specification.md`): power supply IRM-03-5 (the
enclosure leaves 15.7 mm component height), fuse T 1 A UMT-H 3403.0274.11, LED level shifter
SN74AHCT1G125, module WROOM-1U-N16R8, pin table (relay GPIO4, IO1–IO3 GPIO5–7; firmware defaults
changed in b478259, not released yet), installation in a distribution box with the SMA socket at
the front top, IO protection with a small capacitor and TVS diode, X2 rating checked. Data sheets
in the private submodule `hardware/datasheets/`.

Decided 2026-12-29: the schematic is redrawn in KiCad from `hardware/Specification.md`, no Altium
import. The first design in `hardware/altium/` (untracked, local only) stays as a reference, for
example for the part numbers of the passives.

Done 2026-12-29: Konnect MCP server registered for this repo (local Claude configuration), KiCad
project `hardware/kicad/HMS-GW-S3` with the sheets of the specification, project
footprint library with the fuse UMT-H and the CP2102N taken over from ECL9370-S3.

Next steps:
1. **Resume here:** the schematic is complete and confirmed by the user (2026-12-29), ERC without
   findings; all parts are placed on the PCB. Rules confirmed 2026-12-30 (specification sections 6 and
   8): rule file `HMS-GW-S3.kicad_dru`, net classes, stack-up and the project footprint of U1 with a
   smaller pad 3 are in the project and on the PCB. Still to be done, in this order:
   a) The placement is not final (user, 2026-12-30): it is optimised group by group together with the
      tracks; X1, X2 and X4 are fixed and belong to no group. Footprints stay as they are for now.
      Relay driver done 2026-12-31: K1, D2 and Q3 stay in place, R9 and R10 moved next to Q3, tracks and GND
      vias after the new via rule (specification section 8: 0.5/0.3 mm, copper ring 0.35 mm from the pad,
      0.15 mm from the silkscreen outline). The GND vias wait for the plane on L2.
      Vias are filled with solder mask against moisture (user, 2026-12-31). To be decided with the mains input:
      vias of the class Mains, since a 0.8 mm hole cannot be filled (at most 0.5 mm).
      Relay contacts: copper areas 3.5 mm wide with 45° corners from X2 to K1, COM on F.Cu, NC on B.Cu, NO on
      both. **Not finished:** the filled areas are only 2.55 mm (COM, near FB1) and 2.34 mm (NC, near C3)
      wide, because they keep 3 mm to C1, FB1 and C3. Moving these parts (b) should solve it; refill and measure
      again. To be done in the KiCad GUI: group K1, D2, Q3, R9, R10 with tracks and vias.
      Reference texts of the group placed 2026-12-31, stroke 0.15 mm on all 94 parts; the texts of the other
      groups follow with their tracks. The details of the text rule are still [PROPOSED].
      Konnect cannot move or delete vias; that is done in the GUI.
   b) Next: mains input and U1. Draft made 2026-12-30 in a copy, DRC there without new errors, shown to
      the user, **not confirmed and not yet on the PCB**. Mains copper keeps x >= 136.0 mm beside the relay.
      - Positions (rotation unchanged): F1 141.55/71.7, C1 139.55/86.2, C2 148.45/86.2, FB1 137/91.75,
        FB2 151/91.75, R19 140.8/93.32, R20 147.2/93.32, C3 137/101.7, U1 136/110.5.
      - Tracks 2.0 mm (vias 1.6/0.8). L: B.Cu 134.3/57.9, 138.9/57.9, via 142.9/61.9, F.Cu to 142.9/64.8.
        L_FUSED: F.Cu 141.55/78.575, 139.5/78.575, 137/81.075, 137/90.175. L_FILT: F.Cu 138.9/93.32,
        137/93.32, 137/109.5, 136/110.5.
      - N: B.Cu 134.3/62.9, 136.8/62.9, 144.3/70.4, 144.3/75.7, via 151/82.4, F.Cu to 151/90.175.
        N_FILT: F.Cu 149.1/93.32, 151/93.32, 151/100.7, 152/101.7, B.Cu 152/102.5, 138.92/115.58, 136/115.58.
      - PE: B.Cu 134.3/67.9, 139.3/72.9, 139.3/80.3, 144/85, via 144/86.2; F.Cu area 141.2 to 146.8 /
        83.5 to 88.9 (corners 0.5 mm, solid) over the PE pads of C1 and C2. Node R19 to R20: 0.5 mm, y 93.32.
      - L is on B.Cu because F.Cu leaves only about 0.25 mm between SW1 and the N pin. It passes the pads
        of SW1 at about 2.7 mm sideways on the other side of the board (not checked by the DRC); keep
        the inner planes out of the whole mains area, also near SW1.
      - Afterwards: C4 and C5 follow the +5V pin of U1 (4 mm down) with the supply group.
   c) Open: SW1 is 5.4 mm from the free pin 3 of X1, which the net classes count as mains (swapped
      relay plug); the button positions are fixed by the front. Courtyards of X1 and X2 overlap by
      0.9 mm; solder mask bridge messages at JP1 to JP3.
   The circuit follows the Altium schematic; later decisions in the specification take precedence.
   Still to be placed by the user in the KiCad GUI: the symbols `e`, `R`, `W`, `C` in the font
   Mooretronics on the top level sheet (`hardware/kicad/KiCad.md` section 2).
   Decided 2026-12-29: 4 layers instead of 2; no protective earth: mains side diverts to PE (X1.4),
   SELV side to FE through the FE contact to the DIN rail, GND coupled to FE by a capacitor (drawn on
   the Power sheet). The board outline is in the PCB; compare it with the Phoenix PCB drawing
   (web code 0512).
   Placement complete 2026-12-29 (not routed). X1 and X2 reassigned (specification section 4).
   Spacing between courtyards as in ECL9370-S3: SMD 0.25 mm, QFN, ESP32 module and THT 1.0 mm; pads
   of connected parts on one line where possible; every pin of X4 leads straight to its first pad. To
   do in the layout: route EN and +5V around U1, not under it.
   Wanted by the user: a short press of BOOT switches the relay (firmware, not started).
2. USB sheet: circuit after ECL9370-S3 sheet `04_USB` (user, 2026-12-29), but with the horizontal
   socket HRO TYPE-C-31-M-12 (C165948), which ECL9370-S3 had before 2026-11-03. All parts come
   from JLCPCB (user, 2026-12-29); numbers and gaps in `hardware/Specification.md` section 9.
3. Remaining open points of the specification (section 11): pads of the status LED,
   reach of the buttons, cable length and antenna type, height check of the IRM-03-5 with the STEP models.
4. Review, layout, fabrication data for rev A.

## Repository layout and manifest URL

Restructured 2026-12-28 after ECL9370-S3: firmware, dashboard, PWA and broker scripts in
`software/` (firmware specification now `software/Specification.md`), hardware in `hardware/`,
`docs/` only for project-wide documents (main document `docs/HMS-GW-S3_Specification_v1.md` since 2026-12-28), boot tests and `testbench.yml` in `test/` (esp32-testbench looks there first since 00d5991).

The OTA manifest is a release asset
(`https://github.com/danielguedel/HMS-GW-S3/releases/latest/download/manifest.json`) since v0.8.1;
v0.8.1 follows GitHub's redirect and has this URL as default. Switch done 2026-12-28: v0.8.1
(Build 412) released, test board and productive gateway updated and set to the new URL,
`release/` and the transition step in `release.yml` removed.
