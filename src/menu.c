#include <errno.h>
#include <string.h>

/* The pinned dock launches actions via a systemd user scope and a login
 * shell. Keep our three menu actions inside the demo's session and PATH. */
int __real_tam_spawn_detached(const char *const args[]);

int __wrap_tam_spawn_detached(const char *const args[]) {
    if (strcmp(args[0], "/usr/bin/systemd-run"))
        return __real_tam_spawn_detached(args);

    size_t n = 0;
    while (args[n])
        ++n;
    const char *action = args[n - 1];
    if (!strcmp(action, "tam-last"))
        return __real_tam_spawn_detached((const char *[]){"tam-last", NULL});
    if (!strcmp(action, "tam-zest browser"))
        return __real_tam_spawn_detached((const char *[]){"tam-zest", "browser", NULL});
    if (!strcmp(action, "tam-pane msg dispatch quit"))
        return __real_tam_spawn_detached((const char *[]){"tam-pane", "msg", "dispatch", "quit", NULL});
    errno = EINVAL;
    return -1;
}
