# HMS-GW-S3

## 1. Purpose and Documents

This main document describes the complete gateway for the Hoymiles HMS-800W-2T inverter, made of
the gateway device (PCB with firmware), the remote app and the optional cloud MQTT broker.

The HMS-GW-S3 reads the live data of a Hoymiles HMS-xxxW-2T inverter with built-in WiFi DTU over
the local network, shows it on its own web dashboard and forwards it via MQTT, for example to
Home Assistant. It can set the inverter's power limit and switches a relay and three IOs. This
document defines what the gateway can do and under which conditions. How it is implemented is in
the documents of the parts.

| Document | Content |
|---|---|
| [`HMS-GW-S3_Specification_v1.md`](HMS-GW-S3_Specification_v1.md) | This document: functions, operation, error behaviour of the gateway |
| [`STATUS.md`](STATUS.md) | Current state, next steps |
| [`hardware/Specification.md`](../hardware/Specification.md) | Hardware: PCB, power supply, enclosure, terminals |
| [`hardware/kicad/KiCad.md`](../hardware/kicad/KiCad.md) | How to work in KiCad |
| [`software/Specification.md`](../software/Specification.md) | Firmware: tasks, DataStore, DTU protocol, MQTT, web, OTA, configuration |
| [`software/code_review.md`](../software/code_review.md) | Findings and fixes of the firmware, history |
| [`HMS-GW-S3_UserManual_v1.md`](HMS-GW-S3_UserManual_v1.md) | User manual of the web dashboard |

**Terms:** **Gateway** or HMS-GW-S3 is the whole system. **Device** is the PCB with the firmware in
its enclosure. **Dashboard** is the web page served by the device. **App** is the remote PWA,
which reaches the device only through the MQTT broker. **DTU** is the WiFi data transfer unit
built into the inverter. **Broker** is the MQTT server.

This document defines what the gateway can do; the documents of the parts define how. In case of
a contradiction in the implementation, the hardware specification comes before `KiCad.md`, and
both before the software specification.

**Markers**

| Marker | Meaning |
|---|---|
| **[FIXED]** | decided by the user, or implemented and in use |
| **[PROPOSED]** | proposal, not yet confirmed |
| **[OPEN]** | to be clarified, measured or checked in a data sheet |

## 2. Overview

```mermaid
flowchart LR
    subgraph Site["Installation"]
        INV["Hoymiles HMS-800W-2T<br/>with WiFi DTU"]
        LOAD["Load on the relay"]
        EXT["External IOs"]
    end
    MAINS["Mains 230 V"]
    subgraph Device["Device (ESP32-S3)"]
        MCU["ESP32-S3-WROOM-1U<br/>WiFi"]
        REL["Relay K1"]
        IO["IO1–IO3"]
        LED["Status LED"]
    end
    BROKER["MQTT broker<br/>(LAN or cloud)"]
    HA["Home Assistant"]
    APP["App (PWA)"]
    BROWSER["Browser"]

    MAINS --> Device
    MCU <-- "TCP 10081, Protobuf" --> INV
    MCU --> REL --> LOAD
    MCU <--> IO <--> EXT
    MCU <-- MQTT --> BROKER
    BROKER <--> HA
    BROKER <-- "MQTT over WebSocket" --> APP
    BROWSER <-- "HTTP, dashboard" --> MCU
```

The device works on its own in the local network. Broker, Home Assistant and app are optional.

## 3. Installation and Environment

- **[FIXED]** Inverter: Hoymiles HMS-xxxW-2T with integrated WiFi DTU, tested with the
  HMS-800W-2T (firmware 01.00.xx). External DTU sticks (DTU-Lite, DTU-Pro) are not supported.
- **[FIXED]** Device and DTU in the same WiFi network; the DTU answers on TCP port 10081.
- **[FIXED]** Mains supply 230 V AC directly on the device (hardware specification, 5.1).
- **[FIXED]** Load on the relay as in ECL9370-S3: 230 V AC loads such as pumps or actuators, up
  to 8 A, protected by the installation's line protection (user, 2026-12-29). The relay contact
  therefore belongs to the mains area (hardware specification, 4 and 6).
- **[FIXED]** The device sits in a distribution box; the WiFi antenna is mounted outside the box
  and connected by cable (user, 2026-12-29).
- **[OPEN]** Ambient temperature and WiFi reception at the installation site.

## 4. Fixed Constraints [FIXED]

- The device runs without broker, app and internet; only the DTU in the local network is needed
  for the measurements.
- Own PCB with ESP32-S3 module, Mean Well IRM mains supply and Phoenix Contact enclosure
  (user 2026-12-28).
- Firmware built only in GitHub Actions with ESP-IDF and the Arduino core as a component;
  releases publish a tested build without rebuilding it.
- All application tasks on core 1, WiFi stack on core 0.
- Without firmware the relay is off.

## 5. Functions

Status [FIXED] marks functions that are implemented and in use (v0.8.1).

### 5.1 Inverter Data

| Function | Behaviour | Status |
|---|---|---|
| Live data | Per string (PV1, PV2): power, voltage, current, daily and total energy; grid: power, voltage, current, energy; inverter temperature | [FIXED] |
| Polling | Raw TCP to the DTU, Protobuf; sequence AppInfo → RealDataNew → GetConfig per cycle, interval configurable | [FIXED] |
| DTU cloud sync | The DTU drops connections for about 30 s every 5 minutes; the gateway pauses and retries instead of reporting an error | [FIXED] |
| Night | No PV output: standby state, last daily and total energy stay visible | [FIXED] |

### 5.2 Control

| Function | Behaviour | Status |
|---|---|---|
| Power limit | Set 2–100 % via dashboard, REST and MQTT; shown as pending until the DTU confirms it | [FIXED] |
| Limit timeout | Optional: a set limit falls back to the default after a configurable time | [FIXED] |
| Inverter on/off, DTU reboot | Via MQTT and REST | [FIXED] |
| Relay | Changeover contact, switched via dashboard, REST and MQTT | [FIXED] |
| IO1–IO3 | Generic in- or outputs on the terminal X4, switched or read via dashboard, REST and MQTT; IO1/IO2 suited for I²C later | [FIXED] |

### 5.3 Dashboard and Configuration

| Function | Behaviour | Status |
|---|---|---|
| Dashboard | Live data, relay and IO, power limit; English and German | [FIXED] |
| First setup | Without WiFi configuration the device opens the access point `HMS-GW-S3` with a captive portal | [FIXED] |
| Configuration | WiFi (DHCP or static), DTU, MQTT, GPIO, system; stored in `config.json` | [FIXED] |
| Access protection | Optional user name and password for all pages and APIs; web port configurable | [FIXED] |
| Backup and restore | Configuration without passwords as a file; restore re-applies everything except the passwords | [FIXED] |
| REST API | JSON endpoints for data, configuration, GPIO, DTU, log and update | [FIXED] |

### 5.4 MQTT and Remote Access

| Function | Behaviour | Status |
|---|---|---|
| Publish | Live data, power limit, relay and IO state, system values; daily/total energy and relay/IO state retained | [FIXED] |
| Subscribe | Power limit, inverter on/off, DTU and gateway reboot, relay, IO | [FIXED] |
| TLS | `mqtts://` with CA certificate from the filesystem | [FIXED], not yet tested on the device |
| Home Assistant | Auto-discovery of all sensors and switches | [FIXED] |
| OpenDTU mode | Topics compatible with OpenDTU instead of the own scheme | [FIXED] |
| App | PWA on GitHub Pages, reads and controls via the broker over WebSocket, also outside the LAN | [FIXED] |
| Cloud broker | Mosquitto on Docker with TLS (Let's Encrypt), set up by one script | [FIXED] |

### 5.5 Updates and Maintenance

| Function | Behaviour | Status |
|---|---|---|
| Internet update | The device checks the manifest of the newest GitHub release and installs firmware and filesystem with MD5 check on request | [FIXED] |
| Manual update | Upload of firmware and filesystem image in the dashboard | [FIXED] |
| Configuration kept | A filesystem update keeps `config.json` | [FIXED] |
| Rollback | A new firmware that does not start correctly falls back to the previous one | [FIXED] |
| Log | Serial console with commands, persistent log file in the filesystem, readable in the dashboard | [FIXED] |
| Factory reset | BOOT button held longer than 5 s, or in the dashboard | [FIXED] |
| Status LED | 11 states (boot, WiFi, AP, DTU offline, no MQTT, operating, standby, data, update, error, factory reset) | [FIXED] |

### 5.6 Not Planned

- Several inverters per gateway
- External DTU sticks (DTU-Lite, DTU-Pro)
- Direct access from the internet to the device; remote access only through the broker

## 6. Operation

- **[FIXED]** Setup through the captive portal of the access point `HMS-GW-S3`, then everything
  in the dashboard of the device.
- **[FIXED]** Everyday use in the dashboard, in Home Assistant or in the app.
- **[FIXED]** Service: USB-C on the device (console, first flash), BOOT and RESET buttons inside
  the enclosure.

## 7. Safety and Error Behaviour

- **[FIXED]** Mains and low voltage are separated on the PCB with reinforced insulation; values
  in the hardware specification, section 6.
- **[FIXED]** Without firmware, during start and reset the relay is off.

| Error | Behaviour | Status |
|---|---|---|
| DTU not reachable | Retries, LED "DTU offline", after a configurable number of failures a new connection with a pause | [FIXED] |
| DTU cloud sync | Pause, no error | [FIXED] |
| WiFi lost | Reconnect, LED "WiFi connecting"; without configuration access point | [FIXED] |
| Broker not reachable | Reconnect, LED "no MQTT", measurement and dashboard keep running | [FIXED] |
| Power limit not confirmed | Stays shown as pending; the optional timeout falls back to the default | [FIXED] |
| Faulty firmware update | Rollback to the previous firmware | [FIXED] |
| Firmware hangs | Watchdog restart; the reset reason is not logged yet | [FIXED], logging [OPEN] |
| Supply too weak at WiFi peaks | Brownout reset; avoided by the IRM-03-5 (0.6 A against about 0.5 A peak); to be measured on the prototype | [FIXED], measurement [OPEN] (hardware 5.1, 10) |

## 8. Verification

How a function counts as proven. Tests run only on the test board, a DevKitC-1 on the
[esp32-testbench](https://github.com/danielguedel/esp32-testbench); the productive gateway is
never flashed for tests, it only receives released builds through the Internet update.

| Area | Proof | Kind | Result |
|---|---|---|---|
| Boot, access point and captive portal with factory defaults | Boot tests in [`test/`](../test/) | Automatic, testbench flashes a CI artifact | Passed on v0.8.x |
| Version and build number | Boot test: console `version` matches `build-info.json` | Automatic | Passed on v0.8.x |
| Firmware runs from the first OTA slot and is marked valid | Boot test: console `otainfo` | Automatic | Passed on v0.8.x |
| Live data, DTU cloud sync, night (5.1) | Test board on the real inverter, values compared with the inverter, run over a night | Manual | Done 2026-12-28 (v0.8.0), 18.7 h |
| Dashboard, MQTT publish (5.3, 5.4) | Test board, dashboard and broker checked | Manual | Done 2026-12-28 (v0.8.0) |
| Internet update with configuration kept (5.5) | Old firmware updates itself from a manifest, configuration compared before and after | Manual | Done 2026-12-27 (v0.7.2 → v0.8.0); release manifest 2026-12-28 (v0.8.0 → v0.8.1, both gateways) |
| Power limit, relay, IO, Home Assistant, OpenDTU mode, app, backup, factory reset | In use on the productive gateway since earlier versions | — | [OPEN] no test of its own on the ESP-IDF build |
| MQTT over TLS (5.4) | Test board against the cloud broker | Manual | [OPEN] |
| Rollback (5.5) | Faulty image flashed on purpose | Manual | [OPEN] |
| PCB: first power-up, supply under WiFi load, relay, IO filters, insulation, temperature of the IRM | Test plan, still to be written in the hardware specification | Manual, per board revision | [OPEN] (rev A) |

New boot-level checks go into [`test/`](../test/); a function that needs the inverter, a broker or
the hardware is checked by hand and recorded with date and version in [`STATUS.md`](STATUS.md).

## 9. Open Points

1. Installation site: ambient temperature, WiFi reception (3)
2. MQTT over TLS on the device (5.4)
3. Known firmware findings: crash after "Max failures reached" seen once on v0.7.2, log lines lost
   during boot ([`STATUS.md`](STATUS.md))

Open points of the implementation: [hardware](../hardware/Specification.md) section 11,
[software](../software/Specification.md).

## 10. Sources

- [dtuGateway](https://github.com/ohAnd/dtuGateway) by ohAnd (Apache 2.0), on which the firmware
  is based
- Hoymiles HMS-800W-2T, DTU protocol as described in the software specification
