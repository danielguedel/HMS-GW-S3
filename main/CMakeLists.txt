# The sources stay in src/ and include/ (shared with the PlatformIO build until
# that is removed); this component only points at them.
idf_component_register(SRC_DIRS "../src"
                       INCLUDE_DIRS "../include"
                       PRIV_REQUIRES app_update esp_event esp_netif esp_wifi mqtt)

# Version comes from version.txt (PROJECT_VER), the build date is the UTC day of
# the build. CI passes BUILD_NUMBER (GitHub run number plus offset, see
# .github/workflows/build.yml); local builds without it report build 0.
idf_build_get_property(fw_version PROJECT_VER)
string(TIMESTAMP fw_date "%Y-%m-%d" UTC)
if(DEFINED ENV{BUILD_NUMBER})
    set(build_number $ENV{BUILD_NUMBER})
else()
    set(build_number 0)
endif()
target_compile_definitions(${COMPONENT_LIB} PRIVATE
    FW_VERSION="${fw_version}"
    FW_DATE="${fw_date}"
    BUILD_NUMBER=${build_number}
    ARDUINOJSON_ENABLE_ARDUINO_STRING=1)

# Builds data/ (dashboard in www/, broker CA) into a LittleFS image for the
# "spiffs" partition (build/spiffs.bin). It is part of the merged image and is
# released as littlefs.bin for the filesystem OTA.
littlefs_create_partition_image(spiffs ../data FLASH_IN_PROJECT)
