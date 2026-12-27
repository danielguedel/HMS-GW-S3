cmake_minimum_required(VERSION 3.16)

# Semver lives in version.txt; the build number is injected by CI (see main/CMakeLists.txt).
file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/version.txt" PROJECT_VER LIMIT_COUNT 1)

include($ENV{IDF_PATH}/tools/cmake/project.cmake)

# Same USB setup as the former PlatformIO build: USB in HW-CDC/JTAG mode, but the
# Arduino Serial object stays on UART0 (GPIO43/44). Applied to every component,
# the Arduino core included, so all of them agree on what Serial is.
idf_build_set_property(COMPILE_OPTIONS "-DARDUINO_USB_MODE=1" APPEND)
idf_build_set_property(COMPILE_OPTIONS "-DARDUINO_USB_CDC_ON_BOOT=0" APPEND)

# Build only main and what it depends on, not every component the Arduino core
# could pull in.
idf_build_set_property(MINIMAL_BUILD ON)

project(HMS-GW-S3)

# FastLED 3.10.10 includes esp_psram.h but does not list esp_psram in its
# REQUIRES; add the missing dependency on its target.
if(TARGET idf::fastled__fastled)
    idf_component_get_property(fastled_lib fastled__fastled COMPONENT_LIB)
    target_link_libraries(${fastled_lib} PRIVATE idf::esp_psram)
endif()
