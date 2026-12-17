#include <assert.h>
#include "../src/window.c"

static unsigned sent, forwarded, opcode, edge;
int tp_nested_wire_send(struct tp_nested_backend *backend, uint32_t id,
                        uint16_t op, const union tam_wire_arg *args, size_t n) {
    assert(backend && id == 23 && args[0].o == 17 && args[1].u == 42);
    assert(n == (op == 5 ? 2 : 3));
    opcode = op;
    edge = n == 3 ? args[2].u : 0;
    sent++;
    return 0;
}
void __real_tp_nested_seat_event(struct tp_nested_backend *backend,
                                 struct tam_wire_closure *event) {
    assert(backend && event);
    forwarded++;
}

static int attempts, succeed_on;
static int64_t now, elapsed;
static struct tp_hw_backend result;

int64_t tp_nested_now_msec(void) { return now; }

struct tp_hw_backend *__real_tp_nested_backend_create(tam_loop_t *loop,
                                                       struct tp_hw_event_loop *output) {
    (void)loop;
    (void)output;
    now += elapsed;
    return ++attempts == succeed_on ? &result : NULL;
}

static void check_start(const char *display, int delay, int success, int count) {
    assert(setenv("WAYLAND_DISPLAY", display, 1) == 0);
    attempts = 0;
    elapsed = delay;
    succeed_on = success;
    struct tp_hw_backend *backend = __wrap_tp_nested_backend_create(NULL, NULL);
    assert(attempts == count);
    assert(backend == (count == success ? &result : NULL));
}

int main(void) {
    const char *wslg = "/mnt/wslg/runtime-dir/wayland-0";
    check_start(wslg, 2000, 1, 1);
    check_start(wslg, 2000, 2, 2);
    check_start(wslg, 2000, 0, 2);
    check_start(wslg, 1, 0, 1);
    check_start("/tmp/wayland-0", 2000, 0, 1);
    struct tp_nested_backend backend = {0};
    struct tp_nested_output output = {.xdg_toplevel_id = 23};
    output.wlr.width = 1280;
    output.wlr.height = 720;
    struct tp_nested_pointer pointer = {.output = &output};
    struct tp_nested_seat seat = {.backend = &backend, .active_pointer = &pointer,
                                  .wl_seat_id = 17};
    struct tam_wire_object object = {.iface = &tam_wire_pointer_interface, .data = &seat};
    struct tam_wire_closure event = {.object = &object};
    event.args[2].f = 200 * 256;
    event.args[3].f = 20 * 256;
    __wrap_tp_nested_seat_event(&backend, &event);
    event.opcode = 3;
    event.args[0].u = 42;
    event.args[2].u = BTN_LEFT;
    event.args[3].u = 1;
    __wrap_tp_nested_seat_event(&backend, &event);
    event.args[3].u = 0;
    __wrap_tp_nested_seat_event(&backend, &event);
    assert(sent == 1 && opcode == 5 && forwarded == 1);
    assert(!start_drag(&seat, 42, 40, 20));
    assert(!start_drag(&seat, 42, 640, 20));
    assert(!start_drag(&seat, 42, 1080, 20));
    assert(!start_drag(&seat, 42, 400, 300));
    assert(start_drag(&seat, 42, 1278, 718) && opcode == 6 && edge == 10);
    assert(start_drag(&seat, 42, 1, 1) && edge == 5);
    assert(start_drag(&seat, 42, 400, 719) && edge == 2);
    return 0;
}
