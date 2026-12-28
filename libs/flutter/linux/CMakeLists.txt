cmake_minimum_required(VERSION 3.10)
set(PROJECT_NAME "ws_ble_sdk")
project(${PROJECT_NAME} LANGUAGES CXX)

# Bundles prebuilt closed-source Linux C SDK shared library into bundle/lib/.
set(WS_PREBUILT_SO "${CMAKE_CURRENT_SOURCE_DIR}/libs/libws_ble_sdk.so")
if(EXISTS "${WS_PREBUILT_SO}")
  set(ws_ble_sdk_bundled_libraries
    "${WS_PREBUILT_SO}"
    PARENT_SCOPE
  )
else()
  message(WARNING "[ws_ble_sdk] Prebuilt ${WS_PREBUILT_SO} not found. Build packages/c on Linux or download from GitHub Releases.")
  set(ws_ble_sdk_bundled_libraries "" PARENT_SCOPE)
endif()
