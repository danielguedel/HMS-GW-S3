# HMS-GW-S3

**ESP32-S3 Gateway for Hoymiles HMS-800W-2T Solar Inverter**

[![ESP-IDF](https://img.shields.io/badge/ESP--IDF%205.5-Arduino%203.3-orange)](https://docs.espressif.com/projects/esp-idf)
[![Framework](https://img.shields.io/badge/Framework-Arduino%20%2B%20FreeRTOS-blue)](https://docs.espressif.com/projects/esp-idf)
[![License](https://img.shields.io/badge/License-Apache%202.0-green)](LICENSE)

Reads live data from the Hoymiles HMS-800W-2T solar inverter, visualises it on a web dashboard, forwards it via MQTT to Home Assistant, and is fully configurable through a web GUI — running on the **ESP32-S3-DEVKITC-1-N8R8**.

Based on [dtuGateway](https://github.com/ohAnd/dtuGateway) by ohAnd (Apache 2.0).

---

## Features

| Feature | Details |
|---|---|
| ⚡ Solar data | PV1/PV2 power, voltage, current · Grid feed-in · Daily & total energy · Temperature |
| 🌐 Web dashboard | Live data, GPIO controls, config tabs — responsive "Neon Flow" dark-glow SPA at `http://<ip>`, English/German UI toggle (preference saved on the device) |
| 📡 MQTT | Full publish/subscribe · TLS (`mqtts://`, port 8883) · Home Assistant auto-discovery · OpenDTU-compatible mode |
| 🔌 REST API | JSON endpoints: `/api/data.json`, `/api/info.json`, `/api/gpio`, `/api/dtu`, `/api/config`, `/api/log`, `/api/ota/*` |
| 🌈 NeoPixel LED | Onboard WS2812B (GPIO38) — 11 states via colour & animation |
| 🔀 Relay + 3 IO | Switchable via Web GUI, REST API and MQTT · IO1/IO2 (GPIO5/6) intended for future I2C |
| 🔧 Web config | All settings in browser — WiFi (DHCP or static IP), DTU, MQTT, GPIO, System |
| 🔒 Web GUI protection | Optional username/password (HTTP Basic Auth, covers every route) and a configurable port (default 80) |
| 💾 Config backup/restore | Download `config.json` from the System tab (WiFi/MQTT/web passwords stripped), restore it later in one upload — restoring re-applies everything except those passwords, which must be re-entered |
| 🔄 OTA updates | Firmware/filesystem via web file upload, or by URL (downloads + flashes directly from the gateway) |
| 🆕 Internet update check | Polls a JSON manifest for newer versions (semver comparison wins over build number) — one-click install from the web GUI, plus a GitHub Actions workflow to publish releases |
| 📱 PWA remote app | Progressive Web App (`software/app/`) — view + control (power limit, relay, IO) over MQTT/WebSocket (port 9001), works from outside the local network via a cloud MQTT broker |
| ☁️ Cloud MQTT setup | `software/deploy/getting-started.sh` — one-command setup of Eclipse Mosquitto on Docker (TLS + Let's Encrypt) for remote access; `software/deploy/uninstall.sh` to remove it |
| 🖥️ Serial console | Structured log output `[HH:MM:SS.mmm] [LVL] [MODULE]` + 21 commands at 115200 baud |
| 📜 Persistent log file | INFO-and-above events retained on LittleFS across reboots, independent of the Serial log level, rotating at 16 KB (32 KB total) — download via the System tab, `GET /api/log`, or the serial `log` command |
| 🧵 FreeRTOS | 8 independent tasks on Core 1 — Core 0 reserved for WiFi stack |
| 🗄️ DataStore | Central in-memory data store — no direct task-to-task dependencies |

---

## Hardware

**Board:** ESP32-S3-DEVKITC-1-N8R8 (Espressif) — 8 MB Flash, 8 MB PSRAM

### GPIO Default Pinout

| GPIO | Function | Direction | Configurable |
|---|---|---|---|
| 38 | NeoPixel LED (onboard WS2812B) | Output | ✅ |
| 4 | Relay output | Output (ext. driver required) | ✅ |
| 0 | BOOT button (internal, not user-configurable) | Input (factory reset: hold > 5 s) | — |
| 5 | IO1 — generic, intended for I2C SDA | Output (default) | ✅ |
| 6 | IO2 — generic, intended for I2C SCL | Output (default) | ✅ |
| 7 | IO3 — generic, ADC1_CH6 | Output (default) | ✅ |
| 43/44 | Serial TX/RX | Console 115200 baud | — |

> All GPIO assignments (except Serial TX/RX and BOOT) are configurable via the web GUI and saved to `config.json`. IO1–IO3 are generic, fully reconfigurable GPIOs that default to `OUTPUT` — the "suited for" hint is purely informational (`altFunction` field) and does not restrict usage. IO1/IO2 (GPIO5/GPIO6) are earmarked for future I2C sensor support (temperature, humidity etc.; the ESP32-S3 routes I2C to any GPIO), but until that's implemented they behave like any other IO.

> The defaults follow the pin table of the own PCB (`hardware/Specification.md` 5.2; until v0.8.1: relay GPIO1, IO1–IO3 GPIO2/3/4). They apply only to a new or factory-reset device; an existing gateway keeps its pins from `config.json`. After a factory reset on a board wired for the old defaults, set the pins again in the web GUI.

---

## Quick Start

### 1. Get the firmware

The firmware is built with ESP-IDF 5.5 and the Arduino core 3.3 (as an IDF component) in GitHub Actions. Every [release](https://github.com/danielguedel/HMS-GW-S3/releases) carries:

| File | Content |
|---|---|
| `merged.bin` | Complete flash image (bootloader, partition table, firmware, filesystem) for the first flash |
| `firmware.bin` | Application only, for the firmware OTA |
| `littlefs.bin` | Filesystem with the dashboard, for the filesystem OTA |
| `build-info.json` | Version, build number, commit, ESP-IDF version, image offsets |

Builds of other commits are available as the `firmware-<build>` artifact of the [Build workflow](https://github.com/danielguedel/HMS-GW-S3/actions/workflows/build.yml). To build locally, use the same container as CI (`espressif/idf:v5.5.5`) and run `idf.py build` followed by `idf.py merge-bin -o merged.bin`.

### 2. First-time flash

> ⚠️ **ESP32-S3: Bootloader is at address `0x0` — not `0x1000` like classic ESP32.**

```bash
esptool.py --chip esp32s3 --baud 921600 write_flash 0x0 merged.bin
```

Serial console: 115200 baud on UART0 (the USB-UART port of the DevKitC).

> ⚠️ **Flashing over USB erases `/config.json`.** `merged.bin` contains a fresh filesystem image, and esptool bypasses the app's own backup/restore logic that protects `config.json` during a filesystem OTA (`/updatefs` or the Internet Update flow). After a USB flash of an already-configured device, re-enter WiFi/DTU/MQTT settings via the captive portal. Updates of a configured device go through the OTA paths instead.

### 3. Updates

Use the **Internet Update** tile in the web GUI (see [Internet Update Check](#internet-update-check-manifest-based-ota)), or upload `firmware.bin` to `/update` and `littlefs.bin` to `/updatefs`. Both keep the configuration.

### 4. Initial setup

1. Connect to Wi-Fi: **`HMS-GW-S3`** (no password)
2. Captive portal opens automatically → configure your Wi-Fi SSID/password and DTU IP address
3. Device connects and data starts flowing within ~35 seconds (NTP sync + DTU handshake)

### 5. Access

| URL | Description |
|---|---|
| `http://<device-ip>` | Dashboard ("Neon Flow" dark-glow design) |
| `http://<ip>/api/data.json` | Live inverter data (JSON) |
| `http://<ip>/api/info.json` | System info (JSON) |
| `http://<ip>/api/gpio` | GPIO state (GET/POST JSON) |
| `http://<ip>/api/dtu` | DTU status / control commands (GET/POST JSON) |
| `http://<ip>/update` | OTA firmware upload |
| `http://<ip>/updatefs` | OTA filesystem upload |
| `http://<ip>/api/ota/check` | Internet update check status (GET) / trigger manual check (POST) |
| `http://<ip>/api/ota/url` | Internet update: flash firmware/filesystem from a URL (POST) |
| `http://<ip>/api/config/backup` | Download `config.json`, passwords stripped (GET) |
| `http://<ip>/api/config/restore` | Upload a config backup to restore (POST) |
| `http://<ip>/api/config/lang` | Persist the dashboard display language only, no restart (POST) |

> Port defaults to 80 and can be changed in the Config tab (`webPort`) — if changed, every URL above moves to `http://<ip>:<port>`. If username/password protection is enabled (`webAuthEnabled`), the browser will prompt for credentials on the next request.

---

## LED States (GPIO38, WS2812B)

| State | Colour | Animation | Meaning |
|---|---|---|---|
| Boot | White | 3× flash | Starting up |
| WiFi connecting | Blue | 1 Hz blink | Connecting to WiFi |
| AP mode | Blue | Triple blink + pause | Needs configuration |
| DTU offline | Orange | Double blink | WiFi ok, inverter unreachable |
| No MQTT | Cyan | 4 s pulse | WiFi + DTU ok, MQTT disconnected |
| Operational | Green | 5 s heartbeat | Everything working |
| Standby | Green (dim) | 10 s slow pulse | No PV output (night) |
| Data received | Orange | 80 ms flash | New measurement arrived |
| OTA update | Magenta | 5 Hz fast blink | Firmware update in progress |
| Error | Red | 4 Hz blink | Critical error |
| Factory reset | Red | Steady | Config erased, rebooting |

---

## Serial Console

**115200 baud, 8N1** — connect via USB or 3.3 V UART adapter on GPIO43/44.

```
[00:00:01.906] [INF] [WIFI  ] Connected — IP: 10.1.1.145  RSSI: -42 dBm
[00:00:05.840] [INF] [DTU   ] NTP time: 1781430913
[00:00:06.923] [INF] [DTU   ] TCP connected — sent AppInfo immediately (24 bytes)
[00:00:31.295] [INF] [DATA  ] PV1: 26.6V/1.33A/353W  PV2: 27.7V/1.07A/296W
[00:00:31.295] [INF] [DATA  ] Grid: 241.9V/2.53A/610W  Temp: 45.2°C
[00:00:31.306] [INF] [DATA  ] Energy today: 1.591kWh  Total: 129.164kWh
```

### Commands

| Command | Description |
|---|---|
| `help` | List all commands |
| `version` | Firmware version and build info |
| `status` | System status (WiFi, DTU, MQTT, heap, uptime) |
| `wifi` | WiFi detail (IP, RSSI, MAC, SSID) |
| `dtu` | DTU status and last PV data |
| `mqtt` | MQTT status and config |
| `gpio` | GPIO states |
| `config` | Current configuration |
| `relay on\|off` | Set relay |
| `io1 on\|off` | Set IO1 |
| `io2 on\|off` | Set IO2 |
| `io3 on\|off` | Set IO3 |
| `loglevel error\|warn\|info\|debug` | Set log level |
| `log [prev]` | Dump the persistent log file (or the rotated-out previous one) |
| `tasks` | FreeRTOS task list |
| `heap` | Heap usage |
| `uptime` | Uptime (seconds + d/h/m/s) |
| `otainfo` | OTA partition info (running/next, boot state) |
| `ledtest` | Cycle through all LED states |
| `restart` | Reboot gateway |
| `reset` | Factory reset (clears config.json) |

---

## MQTT Topics

All topics under `<mqttTopic>/` (default: `hmsgws3_XXXXXX`).

### Publish

| Topic | Value | Trigger |
|---|---|---|
| `timestamp` | int (Unix time of the measurement) | Every DTU update |
| `grid/P`, `grid/U`, `grid/I` | float | Every DTU update |
| `grid/dailyEnergy`, `grid/totalEnergy` | float kWh | Every DTU update — **always retained**, regardless of the `mqttRetain` setting |
| `pv0/P`, `pv0/U`, `pv0/I` | float | Every DTU update |
| `pv0/dailyEnergy`, `pv0/totalEnergy` | float | Every DTU update — **always retained** |
| `pv1/P`, `pv1/U`, `pv1/I` | float | Every DTU update |
| `pv1/dailyEnergy`, `pv1/totalEnergy` | float | Every DTU update — **always retained** |
| `inverter/Temp` | float °C | Every DTU update |
| `inverter/PowerLimit` | int % | Every DTU update |
| `inverter/PowerLimitTarget` | int % | Every DTU update — last requested value, may briefly differ from `PowerLimit` until the DTU confirms it |
| `inverter/warningsActive` | int | Every DTU update |
| `relay/state`, `io1/state` … `io3/state` | 0 or 1 | On change |
| `system/uptime`, `system/rssi`, `system/heap` | int | Every 60 s |
| `system/status` | `online` / `offline` | Connect / LWT — retained |
| `system/fw`, `system/build`, `system/mac` | string / int / string | Once per connect — retained |

With **OpenDTU mode** (`mqttOpenDtu`) the inverter data use the OpenDTU layout instead of the topics above (`timestamp`, `grid/*`, `pv0/*`, `pv1/*` and `inverter/*` are then not sent); relay/IO, `system/*` and the control topics stay the same:

| Topic | Content |
|---|---|
| `0/power`, `0/voltage`, `0/current`, `0/yieldday`, `0/yieldtotal`, `0/temperatur` | Grid (AC) and inverter temperature; yield always retained |
| `1/…`, `2/…` (`power`, `voltage`, `current`, `yieldday`, `yieldtotal`) | PV1, PV2; yield always retained |
| `status/limit_relative` | Confirmed power limit [%] |
| `dtu/rssi` | WiFi RSSI of the DTU |

### Subscribe (control)

| Topic | Value | Action |
|---|---|---|
| `inverter/PowerLimitSet/set` | 2–100 | Set power limit (auto-resets after timeout if configured) |
| `inverter/RebootDtu/set` | 1 | Reboot DTU |
| `inverter/RebootGw/set` | 1 | Reboot gateway |
| `inverter/On/set` | 0 or 1 | Inverter on/off |
| `relay/set` | 0 or 1 | Switch relay |
| `io1/set` … `io3/set` | 0 or 1 | Set GPIO output |

### TLS (encrypted connection)

Enable `mqttTls` in the Config tab. The gateway then connects via `mqtts://host:port` (default port switches to 8883 automatically when TLS is toggled on in the web UI). To verify the broker certificate, place the root CA's PEM file on the device's LittleFS filesystem as `/mqtt_ca.pem` (e.g. upload it with `POST /updatefs` as part of a custom filesystem image). Without this file the connection still works but the broker certificate is not verified.

### Home Assistant Auto-Discovery

Enable `mqttHaDiscovery` in config. Entities are published automatically 5 seconds after MQTT connect, one per 500 ms. All sensors and switches appear under the `HMS-800W-2T` device in HA.

### Power Limit Timeout

If `powerLimitTimeout > 0` (seconds), any power limit set via MQTT or web GUI will automatically reset to `powerLimitDefault` (100%) after the timeout — protecting against permanent throttling if the controller loses connection.

---

## Internet Update Check (Manifest-Based OTA)

Configure a manifest URL (`otaManifestUrl` in System config — defaults to `https://github.com/danielguedel/HMS-GW-S3/releases/latest/download/manifest.json`, the manifest of the newest release; the check follows GitHub's redirect) and the gateway will:

- Check it automatically once after each WiFi connect, and on demand via `POST /api/ota/check`
- Compare the manifest's `version` field (semver `X.Y.Z`) against the running firmware version — a higher semver always means "update available", regardless of build number. Build number is used as a tiebreaker only when both semver strings are identical (e.g. a local debug flash with the same version label)
- Show the result in the web GUI's "Internet Update" tile, with a one-click **Install** button
- Download and flash firmware and/or filesystem directly from the URLs in the manifest (`POST /api/ota/url`) — no local file needed

```
manifest.json (release asset)
{
  "version": "0.2.0",
  "buildNumber": 281,
  "url":    "https://github.com/<owner>/<repo>/releases/download/<tag>/firmware.bin",
  "fs_url": "https://github.com/<owner>/<repo>/releases/download/<tag>/littlefs.bin",
  "md5":    "<md5 of firmware.bin>",
  "fs_md5": "<md5 of littlefs.bin>",
  "notes": "..."
}
```

> Note: the external manifest uses `fs_url`/`fs_md5` (snake_case); the internal `/api/ota/check` and `/api/ota/url` endpoints use `fsUrl`/`fsMd5` (camelCase) — two distinct JSON schemas for two different purposes.
>
> `md5`/`fs_md5` are optional but recommended: if present, the gateway calls `Update.setMD5()` before flashing, so a corrupted download (right byte count, wrong content) is rejected with a clear error instead of silently producing an unbootable image that the ESP32 bootloader rejects on its own — falling back to the previous firmware without any visible error.

Releases do not rebuild anything. Every push runs `.github/workflows/build.yml`; the build number is the GitHub run number plus 400, and the semver comes from `software/version.txt`. `.github/workflows/release.yml` (manually triggered, optional `run_id` and `notes` inputs) takes an existing successful build of `main` — by default the newest — checks its MD5 sums, and publishes it as GitHub Release `build-<N>` with `manifest.json` as an asset, which makes it discoverable by every deployed gateway. Gateways up to v0.8.0 polled `release/manifest.json` on `main`, which no longer exists, and cannot follow the redirect of the new URL; update them once by uploading `firmware.bin` and `littlefs.bin` of a release (`/update`, `/updatefs`), then set the new manifest URL in the System config.

---

## PWA Remote Access App

A standalone Progressive Web App lives in the `software/app/` directory. It connects to the MQTT broker over **WebSocket (port 9001)** — not to the gateway directly — so it works from any network as long as the broker is reachable.

**Features:**
- Live dashboard (grid power, PV1/PV2 power, daily/total energy, inverter temperature, power limit, relay/IO state) with the same "Neon Flow" look as the local dashboard
- Full control: set power limit, toggle relay/IO — same optimistic-update behavior as the local dashboard (updates on send, re-confirmed once the device echoes the new state back)
- Installable as a home screen app on Android and iOS (PWA, `manifest.json` + service worker)
- No server required — open `software/app/index.html` locally or host it statically anywhere

**Setup:** configure the broker host, port (9001), username and password in the app settings. For remote access from outside the local network, deploy a cloud MQTT broker first (see below).

---

## Cloud MQTT Broker Setup

`software/deploy/getting-started.sh` automates the setup of **Eclipse Mosquitto on Docker** (TLS + password auth via Let's Encrypt) on a Debian/Ubuntu VPS. This makes the MQTT broker reachable from the internet, which the PWA and any remote MQTT client need.

```bash
# Interactive (prompts for domain)
curl -fsSL https://github.com/danielguedel/HMS-GW-S3/releases/latest/download/getting-started.sh | sudo bash

# Non-interactive
MQTT_DOMAIN=mqtt.example.com sudo bash getting-started.sh
```

Required environment variables: `MQTT_DOMAIN` (the domain pointing at your VPS, used for the TLS certificate). Optional: `MQTT_USER` (default `hmsgw`), `MQTT_PASSWORD` (randomly generated if omitted), `INSTALL_DIR` (default `/opt/hms-gw-mqtt`).

To remove the broker installation completely:

```bash
sudo bash deploy/uninstall.sh
```

After setup, configure the gateway's MQTT settings to use the broker's domain, port 8883, and enable TLS (`mqttTls = true`) in the Config tab.

---

## Architecture

### DataStore Pattern

All tasks communicate exclusively through a central in-memory DataStore — no direct task-to-task dependencies:

```
taskDTU    ──► DataStore ◄── taskMQTT
taskWiFi   ──►           ◄── taskWebServer
taskGPIO   ──►           ◄── taskSerial
taskSysMonitor ──►       ◄── taskLED
```

### FreeRTOS Task Overview

| Task | Core | Priority | Stack | Function |
|---|---|---|---|---|
| taskWiFi | 1 | 5 | 6144 | WiFi connection, AP mode, NTP sync |
| taskDTU | 1 | 4 | 8192 | DTU TCP/Protobuf, data polling |
| taskGPIO | 1 | 4 | 4096 | Relay, IO1–IO3, factory reset |
| taskMQTT | 1 | 3 | 6144 | MQTT publish/subscribe, HA discovery |
| taskWebServer | 1 | 3 | 8192 | HTTP server, REST API, OTA, captive portal |
| taskLED | 1 | 2 | 6144 | NeoPixel state machine |
| taskSerial | 1 | 2 | 4096 | Serial console commands |
| taskSysMonitor | 1 | 1 | 3072 | Heap monitor, uptime |

> **Core 0** is reserved exclusively for the ESP32-S3 WiFi stack (lwIP). All user tasks run on **Core 1**.

### DTU Protocol

The Hoymiles HMS-800W-2T communicates over raw TCP (port 10081) using a 10-byte header + Protocol Buffers payload:

```
Byte 0–1:  0x48 0x4D          (magic)
Byte 2–3:  [cmd0] [cmd1]      (command)
Byte 4–5:  0x00 0x01
Byte 6–7:  CRC16-MODBUS       (over payload only)
Byte 8–9:  total length       (10 + payload bytes)
Byte 10+:  Protobuf payload
```

Poll sequence per cycle: `AppInfo (0xa3 0x01)` → `RealDataNew (0xa3 0x11)` → `GetConfig (0xa3 0x09)`

The DTU syncs with Hoymiles cloud every 5 minutes (~30 s window). During this time new connections are rejected with TCP RST. The gateway automatically pauses and retries after the configurable `dtuCloudPause` delay.

---

## Project Structure

```
HMS-GW-S3/
├── docs/
│   ├── HMS-GW-S3_Specification_v1.md  # Main document: functions, operation, error behaviour
│   ├── HMS-GW-S3_UserManual_v1.md     # User manual of the web dashboard
│   ├── *.pdf                     # Both as PDF (bash docs/build/build-pdf.sh)
│   ├── build/                    # PDF build: script, Typst template, filters, fonts
│   ├── img/                      # Logo for the PDFs
│   └── STATUS.md                 # Current state and next steps
├── hardware/
│   ├── Specification.md          # Hardware specification (own PCB)
│   ├── datasheets/               # Private submodule (third-party data sheets), empty for others
│   └── kicad/                    # KiCad.md (working rules), KiCad project, lib/
├── software/
│   ├── Specification.md          # Firmware architecture specification
│   ├── code_review.md            # Code review findings history
│   ├── CMakeLists.txt            # ESP-IDF project
│   ├── sdkconfig.defaults        # Chip, flash, PSRAM, watchdog, log settings
│   ├── dependencies.lock         # Resolved component versions
│   ├── version.txt               # Semver of the firmware
│   ├── custom_partitions.csv
│   ├── main/
│   │   ├── CMakeLists.txt        # IDF component: sources from src/ + include/, LittleFS image from data/
│   │   └── idf_component.yml     # Arduino core, libraries (component manager)
│   ├── src/
│   │   ├── main.cpp              # FreeRTOS setup, task launch, DataStore init
│   │   ├── appConfig.cpp         # JSON config (LittleFS load/save)
│   │   ├── dataStore.cpp         # Central in-memory DataStore
│   │   ├── logger.cpp            # Structured serial logger [HH:MM:SS.mmm]
│   │   ├── taskWiFi.cpp          # WiFi + NTP
│   │   ├── taskDTU.cpp           # Hoymiles TCP/Protobuf communication
│   │   ├── taskMQTT.cpp          # MQTT (esp-mqtt, non-blocking, TLS)
│   │   ├── taskWebServer.cpp     # Async HTTP server, REST API, OTA, captive portal
│   │   ├── taskNeoPixel.cpp      # WS2812B LED state machine
│   │   ├── taskGPIO.cpp          # Relay & GPIO, debounce, factory reset
│   │   ├── taskSerial.cpp        # Serial console commands
│   │   └── taskSysMonitor.cpp    # Heap monitor, uptime
│   ├── include/
│   │   ├── config.h              # Pin defaults, stack sizes, task priorities
│   │   ├── appConfig.h           # AppConfig struct
│   │   ├── dataStore.h           # DataStore struct + API
│   │   ├── systemState.h         # EventGroup bits, LED state enum
│   │   ├── logger.h              # LOG_I/W/E/D macros
│   │   └── proto/                # Hoymiles Protobuf definitions
│   ├── data/www/
│   │   └── index.html            # Web dashboard SPA (LittleFS)
│   ├── tools/
│   │   └── collect_artifacts.py  # Packs the build output into the CI artifact
│   ├── app/                      # PWA remote access app (MQTT/WebSocket)
│   └── deploy/
│       ├── getting-started.sh    # Cloud MQTT broker setup (Mosquitto on Docker + Let's Encrypt)
│       └── uninstall.sh          # Remove the broker installation
├── test/
│   ├── README.md                 # What the tests check and how they run
│   ├── test_boot.py              # Boot tests run by the esp32-testbench
│   └── testbench.yml             # Slot settings for the esp32-testbench
└── .github/workflows/
    ├── build.yml                 # Builds every push with ESP-IDF, uploads the firmware-<build> artifact
    ├── release.yml               # Manual: publishes an existing build with its manifest
    └── pages.yml                 # Auto-deploys software/app/ to GitHub Pages on push
```

---

## Compatibility

Requires a Hoymiles **HMS-xxxW-2T** inverter with **integrated Wi-Fi DTU** (built into the inverter body). External DTU sticks (DTU-Lite, DTU-Pro) are **not supported**.

Tested with: HMS-800W-2T firmware 01.00.xx

---

## Based On

- [dtuGateway](https://github.com/ohAnd/dtuGateway) by ohAnd — Apache 2.0
- Hoymiles Protobuf protocol from dtuGateway community research

## License

Apache License 2.0 — see [LICENSE](LICENSE)
