#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifdef _WIN32
#include <windows.h>
static void sleep_ms(int ms) { Sleep((DWORD)ms); }
#else
#include <unistd.h>
static void sleep_ms(int ms) { usleep((useconds_t)ms * 1000U); }
#endif

#include "ws/ws_sdk.h"

static char g_first_endpoint[WS_MAX_ID_LEN] = {0};
static char g_first_name[WS_MAX_NAME_LEN] = {0};
static char g_first_mac[24] = {0};
static ws_vendor_t g_first_vendor = WS_VENDOR_JW;
static ws_device_type_t g_first_type = WS_DEVICE_TYPE_WATCH;
static int g_found_count = 0;

static void on_state(void *ctx, ws_transport_state_t state) {
    (void)ctx;
    printf("[adapter] state=%d\n", (int)state);
}

static void on_scan(void *ctx, const ws_scan_device_t *dev) {
    const char *filter = (const char *)ctx;
    if (!dev) return;
    if (filter && filter[0] &&
        strstr(dev->name, filter) == NULL &&
        strstr(dev->mac, filter) == NULL &&
        strstr(dev->endpoint_id, filter) == NULL) {
        return;
    }
    if (g_found_count < 20) {
        printf("[scan] #%d name=%s mac=%s rssi=%d vendor=%d id=%s\n",
               g_found_count + 1, dev->name, dev->mac, dev->rssi, (int)dev->vendor, dev->endpoint_id);
    }
    if (g_found_count == 0) {
        snprintf(g_first_endpoint, sizeof(g_first_endpoint), "%s", dev->endpoint_id);
        snprintf(g_first_name, sizeof(g_first_name), "%s", dev->name);
        snprintf(g_first_mac, sizeof(g_first_mac), "%s", dev->mac);
        g_first_vendor = dev->vendor;
        g_first_type = dev->device_type;
    }
    g_found_count++;
}

static bool on_health_commit(void *ctx, const ws_health_bundle_t *bundle) {
    (void)ctx;
    printf("[sync] commit callback: steps=%zu hr=%zu spo2=%zu sleeps=%zu sleep_points=%zu\n",
           bundle->step_count, bundle->heart_rate_count, bundle->spo2_count,
           bundle->sleep_count, bundle->sleep_point_count);
    return true;
}

int main(int argc, char **argv) {
    bool sim_mode = false;
    const char *filter = NULL;
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--sim") == 0) {
            sim_mode = true;
        } else if (strcmp(argv[i], "--filter") == 0 && i + 1 < argc) {
            filter = argv[++i];
        }
    }

    printf("WS BLE C SDK Demo (version=%s, mode=%s)\n",
           ws_sdk_version(), sim_mode ? "simulation" : "native-ble");

    ws_client_t *client = ws_client_create();
    if (!client) {
        fprintf(stderr, "ws_client_create failed\n");
        return 1;
    }

    ws_client_config_t cfg = ws_client_config_default();
    cfg.enable_simulation = sim_mode;
    ws_client_set_callbacks(client, on_state, on_scan, NULL, (void *)filter);

    ws_transport_t *sim_transport = NULL;
    if (sim_mode) {
        sim_transport = ws_transport_simulation_create();
        ws_transport_simulation_add_device(
            sim_transport,
            "SIM-JW-001",
            "WS-SimWatch",
            "AA:BB:CC:DD:EE:01",
            WS_VENDOR_JW,
            WS_DEVICE_TYPE_WATCH
        );
    }

    int rc = ws_client_init(client, &cfg, sim_transport);
    if (rc != WS_ERR_OK) {
        fprintf(stderr, "ws_client_init failed: %d\n", rc);
        if (sim_transport) ws_transport_simulation_destroy(sim_transport);
        ws_client_destroy(client);
        return 1;
    }

    printf("Scanning for %d seconds...\n", sim_mode ? 1 : 5);
    ws_client_start_scan(client, false);
    for (int i = 0; i < (sim_mode ? 5 : 25); ++i) {
        sleep_ms(200);
        if (g_found_count > 0 && (sim_mode || (filter && filter[0]))) break;
    }
    ws_client_stop_scan(client);

    if (g_found_count == 0) {
        printf("No matching WS wearable device discovered.\n");
        ws_client_dispose(client);
        ws_client_destroy(client);
        return 0;
    }

    printf("Connecting to %s (%s)...\n", g_first_name, g_first_endpoint);
    ws_session_t *session = ws_client_open_session(client, g_first_endpoint);
    ws_connect_options_t opt = ws_connect_options_default();
    snprintf(opt.user_id, sizeof(opt.user_id), "demo_user");
    opt.has_vendor = true;
    opt.vendor = g_first_vendor;
    opt.has_device_type = true;
    opt.device_type = g_first_type;
    snprintf(opt.name_hint, sizeof(opt.name_hint), "%s", g_first_name);
    snprintf(opt.mac_hint, sizeof(opt.mac_hint), "%s", g_first_mac);

    rc = ws_session_connect(session, &opt);
    if (rc != WS_ERR_OK) {
        fprintf(stderr, "ws_session_connect failed: %d\n", rc);
        ws_client_close_session(client, session);
        ws_client_dispose(client);
        ws_client_destroy(client);
        return 1;
    }

    ws_device_info_t info;
    memset(&info, 0, sizeof(info));
    if (ws_session_read_device_info(session, &info) == WS_ERR_OK) {
        printf("[device] name=%s mac=%s fw=%s hw=%s\n",
               info.name, info.mac, info.firmware_version, info.hardware_version);
    }

    ws_battery_info_t bat;
    memset(&bat, 0, sizeof(bat));
    if (ws_session_read_battery(session, &bat) == WS_ERR_OK) {
        printf("[battery] %d%% charging=%d\n", bat.percentage, (int)bat.charging_state);
    }

    if (ws_settings_sync_time(session, (int64_t)time(NULL)) == WS_ERR_OK) {
        printf("[time] synced\n");
    }

    ws_health_bundle_t summary;
    memset(&summary, 0, sizeof(summary));
    if (ws_data_sync_health_data(session, on_health_commit, NULL, &summary) == WS_ERR_OK) {
        printf("[sync] done: total_steps=%u last_hr=%u\n", summary.total_steps, summary.last_hr);
    }

    ws_session_disconnect(session);
    ws_client_close_session(client, session);
    ws_client_dispose(client);
    ws_client_destroy(client);
    printf("Done.\n");
    return 0;
}
