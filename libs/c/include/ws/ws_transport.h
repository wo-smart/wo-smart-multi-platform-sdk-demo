#ifndef WS_TRANSPORT_PUBLIC_H
#define WS_TRANSPORT_PUBLIC_H

#include "ws/generated/ws_transport_contract.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Built-in in-memory simulation transport */
ws_transport_t *ws_transport_simulation_create(void);
void ws_transport_simulation_destroy(ws_transport_t *transport);
int ws_transport_simulation_add_device(
    ws_transport_t *transport,
    const char *endpoint_id,
    const char *name,
    const char *mac,
    ws_vendor_t vendor,
    ws_device_type_t device_type
);
int ws_transport_simulation_drop_connection(ws_transport_t *transport, const char *endpoint_id);

/* Built-in macOS CoreBluetooth transport (returns NULL on non-Apple platforms) */
ws_transport_t *ws_transport_macos_create(void);
void ws_transport_macos_destroy(ws_transport_t *transport);

/* Built-in Linux BlueZ D-Bus transport (returns NULL on non-Linux or when built without libdbus) */
ws_transport_t *ws_transport_linux_bluez_create(void);
void ws_transport_linux_bluez_destroy(ws_transport_t *transport);

/* Built-in Windows WinRT BLE transport (returns NULL on non-Windows platforms) */
ws_transport_t *ws_transport_windows_winrt_create(void);
void ws_transport_windows_winrt_destroy(ws_transport_t *transport);

/* Platform default transport factory (macOS CoreBluetooth / Linux BlueZ / Windows WinRT) */
ws_transport_t *ws_transport_platform_default_create(void);
void ws_transport_platform_default_destroy(ws_transport_t *transport);

#ifdef __cplusplus
}
#endif

#endif /* WS_TRANSPORT_PUBLIC_H */
