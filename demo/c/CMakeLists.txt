cmake_minimum_required(VERSION 3.16)
project(ws_ble_c_demo LANGUAGES C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(WS_SDK_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../../libs/c")

if(APPLE)
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/macos")
  set(WS_SDK_LIB "${WS_LIB_DIR}/libws_ble_sdk.dylib")
elseif(WIN32)
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/windows")
  set(WS_SDK_LIB "${WS_LIB_DIR}/ws_ble_sdk.lib")
else()
  set(WS_LIB_DIR "${WS_SDK_ROOT}/lib/linux")
  set(WS_SDK_LIB "${WS_LIB_DIR}/libws_ble_sdk.so")
endif()

add_executable(ws_ble_c_demo main.c)
target_include_directories(ws_ble_c_demo PRIVATE "${WS_SDK_ROOT}/include")
target_link_libraries(ws_ble_c_demo PRIVATE "${WS_SDK_LIB}")

if(APPLE)
  set_target_properties(ws_ble_c_demo PROPERTIES
    BUILD_RPATH "${WS_LIB_DIR}"
    INSTALL_RPATH "@executable_path"
  )
elseif(UNIX)
  set_target_properties(ws_ble_c_demo PROPERTIES
    BUILD_RPATH "${WS_LIB_DIR}"
    INSTALL_RPATH "$ORIGIN"
  )
elseif(WIN32)
  add_custom_command(TARGET ws_ble_c_demo POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      "${WS_LIB_DIR}/ws_ble_sdk.dll"
      "$<TARGET_FILE_DIR:ws_ble_c_demo>/ws_ble_sdk.dll"
  )
endif()
