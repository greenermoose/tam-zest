#include <linux/input-event-codes.h>
#include <tam.h>
#include "tam-pane/server.h"
#include "tam-pane/cursor.h"
#include "tam-pane/native_scene.h"

/* Exercise the Go button on the headless parent's nested surface. */
static bool click_go(void *data) {
    static bool menu_open;
    struct tp_server *server = data;
    uint32_t now = (uint32_t)tam_monotonic_ms();
    tp_cursor_warp(server->cursor, NULL, menu_open ? 180 : 40, menu_open ? 118 : 25);
    tp_native_pointer_motion(server, now);
    tp_native_pointer_frame(server);
    tp_native_pointer_button(server, now, BTN_LEFT, true);
    tp_native_pointer_frame(server);
    tp_native_pointer_button(server, now + 1, BTN_LEFT, false);
    tp_native_pointer_frame(server);
    if (!menu_open) {
        menu_open = true;
        tam_loop_timer(server->event_loop, 1300, click_go, server);
    }
    return false;
}

/* A headless parent has no physical keyboard. Advertise both Wayland
 * pointer and keyboard so the nested client receives dispatched keys. */
void __wrap_tp_input_update_caps(struct tp_server *server) {
    static bool scheduled;
    tp_native_input_caps(server, 1u | 2u);
    if (!scheduled) {
        scheduled = true;
        tam_loop_timer(server->event_loop, 3300, click_go, server);
    }
}
