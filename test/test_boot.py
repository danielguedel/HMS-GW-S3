"""Boot checks on the esp32-testbench: the flashed build starts and reports itself.

The bench flashes merged.bin, which erases /config.json, so the gateway boots
with factory defaults and opens its access point. Log lines before configLoad()
are dropped (the log level is still 0 then), so the tests wait for lines
printed after it."""
import re

# Console commands typed while the gateway is still bringing up WiFi can get
# lost, so wait for the boot to settle and retry a command once.
BOOTED = r"Connecting to '.*'\.\.\."


def command(console, text, pattern, timeout=5, attempts=2):
    for attempt in range(attempts):
        console.write(text + "\r")
        try:
            return console.expect(pattern, timeout=timeout)
        except AssertionError:
            if attempt == attempts - 1:
                raise


def test_boots_with_defaults_into_ap_mode(firmware, console):
    console.reset()
    # Without an SSID the STA attempt times out after 15 s, then the AP and the
    # captive portal start. (Not "All tasks started": the logger drops lines it
    # cannot get its mutex for within 50 ms, which happens during the boot.)
    console.expect(BOOTED, timeout=15)
    console.expect(r"Starting AP  -  SSID: HMS-GW-S3", timeout=30)
    console.expect(r"DNS captive portal started", timeout=10)


def test_version_command_matches_build_info(firmware, console):
    console.reset()
    console.expect(BOOTED, timeout=15)
    command(console, "version",
            rf"HMS-GW-S3  fw={re.escape(firmware.version)}  build={firmware.build_number}  date=\d{{4}}-\d{{2}}-\d{{2}}")


def test_runs_from_first_ota_slot(firmware, console):
    console.reset()
    console.expect(BOOTED, timeout=15)
    command(console, "otainfo", r"Running : app0 +addr=0x010000 .*state=VALID")
