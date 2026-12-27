# Status

## Migration from PlatformIO to ESP-IDF (branch `idf-migration`)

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
   `.github/workflows/build.yml`, `tools/collect_artifacts.py`), CI build green, size checked.
3. Flash `merged.bin` on the test board (never the productive gateway), smoke test over the serial
   console and the web UI.
4. HMS-GW-S3 slot on the testbench and a boot banner test (`testbench.yml`, `test/`).
5. OTA test on the test board: install v0.7.2 (PlatformIO build), configure it, then do an
   Internet update to the IDF build. `/config.json` must survive. No release without this.
6. `release.yml` publishes an existing build; first release v0.8.0.
7. Remove PlatformIO (`platformio.ini`, `version_inc.py`, `include/buildnumber.txt`), update
   CLAUDE.md, README and the specification.

Until step 6 `main` keeps the old PlatformIO release path.

### Findings on the way

- FastLED 3.10.10 lacks `esp_psram` in its component requirements; added from the top-level
  `CMakeLists.txt`.
- The LED task overflowed its 3072-byte stack on IDF 5 (FastLED's RMT driver setup); now 6144.
  Caught by the testbench on the first boot after flashing.
- Pre-existing, not caused by the migration: log lines before `configLoad()` are dropped (log
  level still 0), so the "HMS-GW-S3 starting" banner and the LittleFS line never appear; and the
  logger drops lines it cannot get its mutex for within 50 ms, which happens during the boot
  ("All tasks started" is often missing).
