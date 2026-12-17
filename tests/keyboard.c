#include "tam-pane/platform/input.h"
#include "tam-pane/input.h"
#include <linux/input-event-codes.h>
#include <tam.h>
#include <unistd.h>
#include "tam-pane/server.h"
#include "tam-pane/cursor.h"
#include "tam-pane/native_scene.h"

/* The test driver signals each action in the private runtime directory. */
static bool input(void *data) {
    struct tp_server *server = data;
    uint32_t now = (uint32_t)tam_monotonic_ms();
    static unsigned step;
    static const struct { const char *name; int x, y; } clicks[] = {
        {"go", 40, 25}, {"terminal", 180, 118},
        {"tag2", 1022, 25}, {"tag1", 990, 25}
    };
    if (access(clicks[step].name, F_OK) == 0) {
        unsigned i = step++;
        tp_cursor_warp(server->cursor, NULL, clicks[i].x, clicks[i].y);
        tp_native_pointer_motion(server, now);
        tp_native_pointer_frame(server);
        tp_native_pointer_button(server, now, BTN_LEFT, true);
        tp_native_pointer_frame(server);
        tp_native_pointer_button(server, now + 1, BTN_LEFT, false);
        tp_native_pointer_frame(server);
    }
    return step < sizeof(clicks)/sizeof(clicks[0]);
}

/* Advertising capabilities alone leaves the parent without keyboard focus. */
void __wrap_tp_input_update_caps(struct tp_server *server) {
    static struct tp_hw_keyboard keyboard;
    static bool scheduled;
    if (!scheduled && server->kb_group) {
        scheduled = true;
        tp_hw_keyboard_init(&keyboard, NULL, "trial");
        tp_keyboard_add(server, &keyboard.base);
        tam_loop_timer(server->event_loop, 50, input, server);
    }
    tp_native_input_caps(server, 1u | 2u);
}
