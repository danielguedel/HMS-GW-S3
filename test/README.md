# Tests

Boot tests that the [esp32-testbench](https://github.com/danielguedel/esp32-testbench) runs on
the test board. What counts as proven for each function, and what is checked by hand, is in the
main document, [`docs/HMS-GW-S3_Specification_v1.md`](../docs/HMS-GW-S3_Specification_v1.md) section 8.

| File | Content |
|---|---|
| `testbench.yml` | Settings of the slot `HMS-GW-S3`: artifact pattern `firmware-*`, chip, console baud rate, test directory |
| `test_boot.py` | pytest tests over the serial console |

## Tests

| Test | Checks |
|---|---|
| `test_boots_with_defaults_into_ap_mode` | With factory defaults the gateway gives up on WiFi, opens the access point `HMS-GW-S3` and the captive portal |
| `test_version_command_matches_build_info` | Console `version` shows the semver and build number of the flashed artifact (`build-info.json`) |
| `test_runs_from_first_ota_slot` | Console `otainfo`: the firmware runs from `app0` and is marked valid |

## Running

The testbench downloads the artifact `firmware-<build>` of a GitHub Actions build, flashes its
`merged.bin` and runs the tests; it reads `testbench.yml` from this folder (or, for older
commits, from the repository root). The fixtures `firmware` (version and build number of the
artifact) and `console` (serial console with `expect`, `write`, `reset`) come from the
testbench. Flashing `merged.bin` erases `/config.json`, so every run starts from factory
defaults.

Only the test board is used; the productive gateway is never flashed for tests.
