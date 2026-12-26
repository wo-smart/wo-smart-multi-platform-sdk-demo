cmake_minimum_required(VERSION 3.14)
set(PROJECT_NAME "ws_ble_sdk")
project(${PROJECT_NAME} LANGUAGES CXX)

# Bundles prebuilt closed-source Windows C SDK DLL alongside the Flutter runner executable.
set(WS_PREBUILT_DLL "${CMAKE_CURRENT_SOURCE_DIR}/libs/ws_ble_sdk.dll")
if(EXISTS "${WS_PREBUILT_DLL}")
  set(ws_ble_sdk_bundled_libraries
    "${WS_PREBUILT_DLL}"
    PARENT_SCOPE
  )
else()
  message(WARNING "[ws_ble_sdk] Prebuilt ${WS_PREBUILT_DLL} not found. Build packages/c on Windows or download from GitHub Releases.")
  set(ws_ble_sdk_bundled_libraries "" PARENT_SCOPE)
endif()
