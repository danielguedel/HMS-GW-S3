"""Boot checks on the esp32-testbench: the flashed build starts and reports itself.

The bench flashes merged.bin, which erases /config.json, so the gateway boots
with factory defaults and opens its access point."""
import re


def test_boots_with_defaults_into_ap_mode(firmware, console):
    console.reset()
    console.expect(r"LittleFS: total=\d+ B  used=\d+ B", timeout=15)
    console.expect(r"All tasks started", timeout=15)
    console.expect(r"Starting AP  -  SSID: HMS-GW-S3", timeout=30)


def test_version_command_matches_build_info(firmware, console):
    console.reset()
    console.expect(r"HMS-GW-S3 serial console", timeout=15)
    console.write("version\r")
    console.expect(
        rf"HMS-GW-S3  fw={re.escape(firmware.version)}  build={firmware.build_number}  date=\d{{4}}-\d{{2}}-\d{{2}}")


def test_runs_from_first_ota_slot(firmware, console):
    console.reset()
    console.expect(r"HMS-GW-S3 serial console", timeout=15)
    console.write("otainfo\r")
    console.expect(r"Running : app0 ")
