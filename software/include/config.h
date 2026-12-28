#pragma once

// --- Firmware Version ---------------------------------------------------------
#ifndef FW_VERSION
  #define FW_VERSION "0.0.0"   // CMake sets the real one from version.txt
#endif
#ifndef FW_DATE
  #define FW_DATE __DATE__
#endif
#ifndef BUILD_NUMBER
  #define BUILD_NUMBER 0
#endif

// --- GPIO Pin Defaults (configurable via the web GUI, persisted in config.json) -
// Follow the pin table of the PCB (hardware/Specification.md 5.2). Only a new or
// factory-reset device takes them; existing devices keep the pins in config.json.
// Relay: no power-up glitch, no strapping function (GPIO1/2 glitch at power-up)
#ifndef RELAY_PIN
  #define RELAY_PIN        4    // GPIO4
#endif
// IO1-IO3 (generic IO pins, freely configurable via the web GUI). The ESP32-S3 has no
// fixed I2C pins: the GPIO matrix routes SDA/SCL to any GPIO; IO1/IO2 are meant for it.
#ifndef IO1_PIN
  #define IO1_PIN          5    // GPIO5  -  X4.3, intended for I2C SDA (ADC1_CH4)
#endif
#ifndef IO2_PIN
  #define IO2_PIN          6    // GPIO6  -  X4.4, intended for I2C SCL (ADC1_CH5)
#endif
#ifndef IO3_PIN
  #define IO3_PIN          7    // GPIO7  -  X4.5, ADC1_CH6
#endif

// LED (WS2812B onboard)
#ifndef LED_PIN
  #define LED_PIN         38    // GPIO38
#endif
#define NEOPIXEL_PIN      LED_PIN   // backward compatibility

// Boot / Factory Reset
#ifndef BOOT_PIN                    // arduino-esp32 defines it already (GPIO0 on the S3)
  #define BOOT_PIN         0        // BOOT button (GPIO0, internal  -  not part of the IO array)
#endif

// --- NeoPixel / LED -----------------------------------------------------------
#define LED_COUNT               1
#define LED_BRIGHTNESS_DEFAULT  80   // 0–255
#define NEOPIXEL_COUNT          LED_COUNT
#define NEOPIXEL_BRIGHTNESS_DEF LED_BRIGHTNESS_DEFAULT

// --- Serial Console -----------------------------------------------------------
#define SERIAL_BAUD        115200

// --- DTU Defaults -------------------------------------------------------------
#define DTU_DEFAULT_PORT        10081
#define DTU_MIN_INTERVAL        1
#define DTU_DEFAULT_INTERVAL    31
#define DTU_CONNECT_TIMEOUT_MS  5000
#define DTU_RESPONSE_TIMEOUT_MS 5000
#define DTU_REBOOT_AFTER_FAILS  3
#define DTU_DEFAULT_CLOUD_PAUSE 30

// --- Power Limit --------------------------------------------------------------
#define POWER_LIMIT_DEFAULT     100  // fallback value [%]
#define POWER_LIMIT_TIMEOUT     0    // timeout [s], 0 = disabled

// --- Web Server ---------------------------------------------------------------
#define WEB_DEFAULT_PORT   80
#define AP_DEFAULT_SSID    "HMS-GW-S3"
#define AP_IP              "192.168.4.1"
#define MDNS_NAME          "hmsgws3"

// --- MQTT Defaults ------------------------------------------------------------
#define MQTT_DEFAULT_PORT  1883
#define MQTT_TLS_PORT      8883
#define MQTT_RECONNECT_MS  5000
#define MQTT_KEEPALIVE_S   60
#define MQTT_DEFAULT_TOPIC "hmsgws3"

// --- BOOT Button Gestures -------------------------------------------------------
#define AP_MODE_HOLD_MS        3000    // hold the BOOT button this long to request AP mode
#define FACTORY_RESET_HOLD_MS  10000   // hold the BOOT button this long for a factory reset

// --- FreeRTOS Task Priorities -------------------------------------------------
#define TASK_PRIO_WIFI         5
#define TASK_PRIO_DTU          4
#define TASK_PRIO_GPIO         4
#define TASK_PRIO_MQTT         3
#define TASK_PRIO_WEBSERVER    3
#define TASK_PRIO_LED          2
#define TASK_PRIO_NEOPIXEL     TASK_PRIO_LED   // backward compatibility
#define TASK_PRIO_SERIAL       2
#define TASK_PRIO_SYSMONITOR   1

// --- FreeRTOS Stack Sizes (Bytes) ---------------------------------------------
#define STACK_WIFI          6144
#define STACK_DTU           8192
#define STACK_MQTT          6144
#define STACK_WEBSERVER     8192
#define STACK_GPIO          4096
#define STACK_LED           6144    // FastLED 3.10 on IDF 5 (RMT driver init) overflows 3072
#define STACK_NEOPIXEL      STACK_LED           // backward compatibility
#define STACK_SERIAL        4096
#define STACK_SYSMONITOR    3072

// --- FreeRTOS Core Assignment -------------------------------------------------
// Core 0: exclusively the WiFi stack (lwIP)
// Core 1: all user tasks
#define CORE_WIFI          1
#define CORE_DTU           1
#define CORE_MQTT          1
#define CORE_WEBSERVER     1
#define CORE_GPIO          1
#define CORE_LED           1
#define CORE_NEOPIXEL      CORE_LED             // backward compatibility
#define CORE_SERIAL        1
#define CORE_SYSMONITOR    1

// --- Log Levels ---------------------------------------------------------------
#define LOG_LEVEL_ERROR    0
#define LOG_LEVEL_WARN     1
#define LOG_LEVEL_INFO     2
#define LOG_LEVEL_DEBUG    3
#define LOG_LEVEL_DEFAULT  LOG_LEVEL_INFO

// --- Config File --------------------------------------------------------------
#define CONFIG_FILE        "/config.json"
