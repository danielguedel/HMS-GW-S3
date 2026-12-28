# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

ESP32-S3 firmware (Arduino + FreeRTOS) that gateways a Hoymiles HMS-800W-2T solar inverter: polls it over raw TCP/Protobuf, serves a local web dashboard, and forwards data via MQTT (with an optional remote PWA over MQTT/WebSocket). Based on [dtuGateway](https://github.com/ohAnd/dtuGateway).

## Commands

Builds run only in GitHub Actions with ESP-IDF 5.5 and arduino-esp32 3.3 as an IDF component (`.github/workflows/build.yml`, container `espressif/idf:v5.5.5`). Every push builds; the artifact `firmware-<build>` holds `merged.bin`, the single images at their offsets, `flasher_args.json`, `build-info.json`, the ELF and `dependencies.lock`.

```bash
# Watch the build of the current commit, download its artifact
gh run list --workflow build.yml --limit 3
gh run download <run-id> --pattern 'firmware-*'

# Optional local build (same container as CI; reports build 0 without BUILD_NUMBER)
idf.py build && idf.py merge-bin -o merged.bin

# Flash the complete image on a test board (bootloader at 0x0 on the S3)
esptool.py --chip esp32s3 write_flash 0x0 merged.bin
```

The testbench ([esp32-testbench](https://github.com/danielguedel/esp32-testbench), slot `HMS-GW-S3`, see `testbench.yml`) flashes a CI artifact and runs the boot tests in `test/` over the serial console. Beyond that, verify changes with the serial console commands (`status`, `dtu`, `mqtt`, `gpio`, `tasks`, `heap`, `otainfo`, `ledtest`, `loglevel debug`; 115200 baud) or the REST API (`/api/data.json`, `/api/info.json`) against real hardware. Never flash the productive gateway for tests.

**Version and build number:** semver lives in `version.txt`; the build number is `GITHUB_RUN_NUMBER + 400` (continues the former PlatformIO series, last one Build 375) and is set only by CI. A release does not rebuild: `.github/workflows/release.yml` (manual) promotes an existing successful Build run on `main` to a GitHub Release `build-<N>` and then rewrites `release/manifest.json`.

**Flashing `merged.bin` (or `spiffs.bin`) over USB erases `/config.json`** on an already-configured device — esptool writes the LittleFS partition directly, bypassing the app's own backup logic. Only the filesystem OTA (`/updatefs` endpoint or the Internet Update flow, both going through the running firmware) preserves the config. Dashboard changes in `data/www/` therefore reach a configured device through the filesystem OTA with the `littlefs.bin` of a build.

## Conventions

Git commit messages and any GitHub-facing text (PR descriptions, release notes) must be written in English, even though a lot of the pre-existing commit history is in German — don't follow that older convention for new work.

Converse with the user in German in this project (chat responses, clarifying questions, explanations) — this applies to the conversation itself, independent of the English-only rule above for commit messages/GitHub text. Prefer plain chat text over structured question/multi-choice UI widgets for clarifying questions; ask them conversationally instead.

The user works on this project from two different machines, each with its own Claude Code session — check `git fetch origin -q && git log --oneline <last-known>..origin/main` before nontrivial work, since substantial changes can land from the other session between turns. Claude's own memory for this project is deliberately backed by a separate git repo (symlinked into the session's memory directory) for the same reason, so memory written on one machine shows up on the other — it has its own auto-commit/auto-push mechanism, so don't try to manually `git commit`/`push` memory file edits.

## Architecture

**DataStore pattern**: all FreeRTOS tasks read/write a single central in-memory `DataStore` (`src/dataStore.cpp`, `include/dataStore.h`) — there are no direct task-to-task dependencies or queues between tasks. When tracing a data flow (e.g. "how does a new PV reading reach MQTT"), look at how the producing task writes to DataStore and how the consuming task polls it, not at any direct call between the two task files.

**8 FreeRTOS tasks, all pinned to Core 1** (Core 0 is reserved exclusively for the ESP32-S3 WiFi/lwIP stack — never schedule application work there): `taskWiFi` (WiFi/NTP), `taskDTU` (Hoymiles TCP/Protobuf polling), `taskGPIO` (relay/IO, factory reset), `taskMQTT` (publish/subscribe, HA discovery), `taskWebServer` (HTTP/REST/OTA/captive portal), `taskLED` (NeoPixel state machine), `taskSerial` (console), `taskSysMonitor` (heap/uptime). Priorities/stack sizes are in `include/config.h`.

**DTU protocol** (`src/taskDTU.cpp`, `include/proto/`): raw TCP to port 10081, 10-byte header (magic `0x48 0x4D`, command, CRC16-MODBUS over payload, total length) + Protobuf payload. Poll sequence per cycle: `AppInfo (0xa3 0x01)` → `RealDataNew (0xa3 0x11)` → `GetConfig (0xa3 0x09)`. The DTU disconnects for ~30s every 5 minutes to sync with the Hoymiles cloud (connections get TCP RST during this window) — `taskDTU` pauses and retries after `dtuCloudPause` rather than treating this as an error.

**Two separate front-ends that share a look but not code**: `data/www/index.html` is the local dashboard, served from the device's own LittleFS and talking to the gateway's REST API directly. `app/` is an independent standalone PWA (deployed separately via GitHub Pages, see `.github/workflows/pages.yml`) that never talks to the gateway directly — it connects to the MQTT broker over WebSocket (port 9001), so it needs the cloud MQTT broker setup (`deploy/getting-started.sh`, Mosquitto+TLS) to be reachable from outside the LAN. Changes to one do not affect the other, and dashboard changes to `data/www/` take effect on device only with a new filesystem image (filesystem OTA or a full flash).

**Config persistence** (`src/appConfig.cpp`, `include/appConfig.h`): a single `AppConfig` struct serialized to `config.json` on LittleFS. Backup/restore via `/api/config/backup` and `/api/config/restore` strips WiFi/MQTT/web passwords on export; restore re-applies everything else and requires re-entering those passwords.

**OTA / release flow**: `release/manifest.json` (semver `version` + `buildNumber`, firmware/filesystem URLs + MD5) is polled by deployed gateways for update checks; `.github/workflows/release.yml` (manual trigger) publishes an existing build of `main` as a GitHub Release and then updates that manifest; it does not rebuild. Semver comparison always wins over build number; build number is only a tiebreaker for identical semver strings.

**ESP32-S3 quirk**: bootloader lives at flash address `0x0`, not `0x1000` as on classic ESP32 — relevant for any manual `esptool.py write_flash` invocation.

**Hardware** (`hardware/`): own PCB for the gateway (ESP32-S3 module, Mean Well IRM mains supply, Phoenix Contact enclosure), designed in KiCad 10, structured after [ECL9370-S3](https://github.com/danielguedel/ECL9370-S3). `hardware/Specification.md` governs the hardware (markers [FIXED]/[PROPOSED]/[OPEN]; nothing is [FIXED] without the user's confirmation), `hardware/kicad/KiCad.md` holds the working rules, the KiCad project and its library (`lib/`) live in `hardware/kicad/`, data sheets in `hardware/datasheets/` as `<Part>_<DocumentType>.pdf`. KiCad files (`*.kicad_sch`, `*.kicad_pcb`, `*.kicad_pro`, `*.kicad_sym`, `*.kicad_mod`, lib tables) are changed only through the Konnect MCP tools, never as text. Firmware pin defaults in `include/config.h` follow the PCB's pin table once it is fixed.

Full protocol/config field-level detail lives in `docs/HMS-GW-S3_Specification_v2.md`; recent findings/fixes history is in `docs/code_review.md`.
