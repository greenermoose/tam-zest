/* The trial has one parent window. Send interactive grabs to its Wayland
 * host, leaving the regular dock controls and the desktop to tam-pane. */
#include <linux/input-event-codes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <tam_wire_protocol.h>
#include "nested_internal.h"

/* WSLg can stall during the first registry exchange on an immediate
 * relaunch. Retry once with a new connection, before creating a window.
 * Never restart an existing desktop or retry a fast configuration error. */
struct tp_hw_backend *__real_tp_nested_backend_create(tam_loop_t *, struct tp_hw_event_loop *);

struct tp_hw_backend *__wrap_tp_nested_backend_create(tam_loop_t *loop,
                                                       struct tp_hw_event_loop *output) {
    const char *display = getenv("WAYLAND_DISPLAY");
    bool wslg = display && !strcmp(display, "/mnt/wslg/runtime-dir/wayland-0");
    int64_t start = tp_nested_now_msec();
    struct tp_hw_backend *backend = __real_tp_nested_backend_create(loop, output);
    if (!backend && wslg && tp_nested_now_msec() - start >= TP_NESTED_PUMP_TIMEOUT_MS) {
        fputs("WSLg did not respond in time. Retrying once.\n", stderr);
        backend = __real_tp_nested_backend_create(loop, output);
    }
    return backend;
}

void __real_tp_nested_seat_event(struct tp_nested_backend *, struct tam_wire_closure *);

static bool start_drag(struct tp_nested_seat *seat, uint32_t serial, double x, double y) {
    if (!seat->active_pointer)
        return false;
    struct tp_nested_output *out = seat->active_pointer->output;
    int w = out->requested_width > 0 ? out->requested_width : out->wlr.width;
    int h = out->requested_height > 0 ? out->requested_height : out->wlr.height;
    if (!out->xdg_toplevel_id || x < 0 || y < 0 || x >= w || y >= h)
        return false;

    /* xdg_toplevel.resize_edge values combine at corners. */
    unsigned edge = (y < 6 ? 1 : y >= h - 6 ? 2 : 0) |
                    (x < 6 ? 4 : x >= w - 6 ? 8 : 0);
    if (!edge && (y >= 32 || x < 96 || x >= w - 360 ||
                  (x >= w / 2 - 110 && x < w / 2 + 110)))
        return false;
    union tam_wire_arg args[] = {{.o = seat->wl_seat_id}, {.u = serial}, {.u = edge}};
    /* xdg-shell move (5) and resize (6) require the parent press serial. */
    return tp_nested_wire_send(seat->backend, out->xdg_toplevel_id,
                               edge ? 6 : 5, args, edge ? 3 : 2) == 0;
}

void __wrap_tp_nested_seat_event(struct tp_nested_backend *backend,
                                 struct tam_wire_closure *event) {
    static struct tp_nested_seat *focus;
    static double x, y;
    static bool grabbed;
    if (event->object && event->object->iface == &tam_wire_pointer_interface) {
        struct tp_nested_seat *seat = event->object->data;
        if (seat && seat->backend == backend) {
            switch (event->opcode) {
            case 0: /* enter */
                focus = seat;
                grabbed = false;
                x = tam_wire_fixed_to_double(event->args[2].f);
                y = tam_wire_fixed_to_double(event->args[3].f);
                break;
            case 1: /* leave */
                if (focus == seat)
                    focus = NULL;
                break;
            case 2: /* motion */
                if (focus == seat) {
                    x = tam_wire_fixed_to_double(event->args[1].f);
                    y = tam_wire_fixed_to_double(event->args[2].f);
                }
                break;
            case 3: /* button */
                if (seat == focus && event->args[2].u == BTN_LEFT) {
                    if (event->args[3].u) {
                        grabbed = start_drag(seat, event->args[0].u, x, y);
                        if (grabbed)
                            return;
                    } else if (grabbed) {
                        grabbed = false;
                        return;
                    }
                }
                break;
            }
        }
    }
    __real_tp_nested_seat_event(backend, event);
}
