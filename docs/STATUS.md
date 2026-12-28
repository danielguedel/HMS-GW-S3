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

Next steps:
1. Settle the open points of the specification (section 11), first the IRM size (IRM-02-5 too
   small), the pin table (relay on GPIO1) and the LED data level.
2. Register the Konnect MCP server for this repo (so far only set up for ECL9370-S3), then
   import the first design into the KiCad project `hardware/kicad/HMS-GW-S3` with its library.
3. Schematic, review, layout, fabrication data for rev A.

## Repository layout and manifest URL

Restructured 2026-12-28 after ECL9370-S3: firmware, dashboard, PWA and broker scripts in
`software/` (firmware specification now `software/Specification.md`), hardware in `hardware/`,
`docs/` only for project-wide documents, boot tests stay in `test/`, `testbench.yml` in the root.

The OTA manifest moves from `release/manifest.json` on `main` to a release asset
(`https://github.com/danielguedel/HMS-GW-S3/releases/latest/download/manifest.json`). Gateways
up to v0.8.0 poll the old URL and do not follow redirects; v0.8.1 follows them and has the new
default. The URL is stored in each gateway's `config.json`. Transition:
1. Release v0.8.1 (the workflow also updates `release/manifest.json` once more): done 2026-12-28, Build 412.
2. Update the test board and the productive gateway to v0.8.1.
3. Only then set the manifest URL on both to the new one (System config); v0.8.0 answers the new
   URL with "HTTP error 302".
4. Remove `release/` and the step "Commit legacy manifest" from `release.yml`.
