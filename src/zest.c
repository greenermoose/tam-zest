#define _GNU_SOURCE
#include <errno.h>
#include <ftw.h>
#include <limits.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static volatile sig_atomic_t stopping;
static void stop(int sig) { stopping = sig; }
static void env(const char *key, const char *value) {
  if (setenv(key, value, 1)) {
    perror(key);
    exit(1);
  }
}
static char *join(const char *a, const char *b) {
  char *p;
  if (asprintf(&p, "%s/%s", a, b) < 0)
    exit(1);
  return p;
}
static int discard(const char *p, const struct stat *s, int type,
                   struct FTW *f) {
  (void)s;
  (void)type;
  (void)f;
  return remove(p);
}

// Detached clients become our children when their parents exit.
static void drain(void) {
  for (int i = 0; i < 60; i++) {
    int n;
    do
      n = waitpid(-1, NULL, WNOHANG);
    while (n > 0);
    if (n < 0 && errno == ECHILD)
      return;
    FILE *f = fopen("/proc/thread-self/children", "r");
    if (!f)
      break;
    int pid;
    while (fscanf(f, "%d", &pid) == 1)
      if (pid > 1)
        kill(pid, i < 40 ? SIGTERM : SIGKILL);
    fclose(f);
    usleep(50000);
  }
  fprintf(stderr, "Check for remaining demo processes.\n");
}
static int browser(void) {
  char *profile = NULL;
  if (asprintf(&profile, "--user-data-dir=%s/chromium",
               getenv("XDG_RUNTIME_DIR")) < 0)
    return 1;
  char *url = NULL;
  if (getenv("ZEST_TEST_FORM") &&
      asprintf(&url, "file://%s/form.html", getenv("ZEST_ROOT")) < 0)
    return 1;
  const char *name =
      access("/usr/bin/chromium", X_OK) == 0 ? "chromium" : "chromium-browser";
  execlp(name, name, "--ozone-platform=wayland", "--no-first-run", profile, url,
         (char *)NULL);
  perror("Install Chromium in Linux");
  return 1;
}
int main(int argc, char **argv) {
  if (argc == 2 && getenv("ZEST_ROOT") && getenv("XDG_RUNTIME_DIR")) {
    if (!strcmp(argv[1], "browser"))
      return browser();
    if (!strcmp(argv[1], "tour")) {
      puts("\033[1;36mGet a zest for Tamlinux\033[0m   Bear Swamp\n\n"
           "Click Go to open Chromium or another terminal.\n"
           "Click a window to use it.\n\n"
           "Tags are workspaces. Click 2 on the top bar for an empty\n"
           "workspace, then 1 to return. Meta+2 and Meta+1 do the same\n"
           "when your host passes the keys through.\n\n"
           "Drag the blank top bar to move, edges to resize.\n"
           "Choose Go > Leave Tamlinux to exit.\n\n"
           "This is a real Linux shell. Demo home is temporary.\n");
      fflush(stdout);
      execl("/bin/bash", "bash", "--norc", (char *)NULL);
      return 1;
    }
  }
  const char *d = getenv("WAYLAND_DISPLAY"), *base = getenv("XDG_RUNTIME_DIR");
  struct stat st;
  if (geteuid() == 0) {
    fprintf(stderr,
            "Use a normal Linux account for the desktop and Chromium.\n");
    return 1;
  }
  const char *display = NULL;
  if (d && *d)
    display = *d == '/' ? d : join(base && *base ? base : "/mnt/wslg/runtime-dir", d);
  if (!display || stat(display, &st) || !S_ISSOCK(st.st_mode)) {
    if (d && *d && strcmp(d, "wayland-0"))
      goto missing;
    display = "/mnt/wslg/runtime-dir/wayland-0";
    if (stat(display, &st) || !S_ISSOCK(st.st_mode))
      goto missing;
  }
  env("WAYLAND_DISPLAY", display);
  char *root = realpath("/proc/self/exe", NULL);
  if (!root)
    return 1;
  *strrchr(root, '/') = 0;
  env("ZEST_ROOT", root);
  env("PATH", join(root, ":/usr/bin:/bin:/snap/bin"));
  env("TERMINFO", join(root, "terminfo"));
  env("TAMLINUX_BAR_LAYOUT", join(root, "layout.json"));
  env("TAMLINUX_MENU_DEFAULT", join(root, "menu.jsonc"));
  env("TAMLINUX_CLOCK_OFFLINE", "1");
  if (!access("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", R_OK)) {
    env("ATOM_FONT_SANS", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf");
    env("ATOM_FONT_SANS_BOLD",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf");
    env("ATOM_FONT_MONO",
        "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf");
    env("TAM_LAST_FONT", getenv("ATOM_FONT_MONO"));
  }
  unsetenv("DISPLAY");
  unsetenv("WAYLAND_SOCKET");
  unsetenv("TAM_PANE_SOCKET");
  unsetenv("DBUS_SESSION_BUS_ADDRESS");
  unsetenv("TAMLINUX_MENU_EXTENSION");
  env("WLR_BACKENDS", "wayland");
  env("WLR_WL_OUTPUTS", "1");
  env("LIBGL_ALWAYS_SOFTWARE", "1");
  char dir[] = "/tmp/tam-zest-XXXXXX";
  if (prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0) || !mkdtemp(dir) ||
      chdir(dir)) {
    perror("Private demo session");
    return 1;
  }
  env("HOME", dir);
  env("XDG_RUNTIME_DIR", dir);
  env("XDG_CONFIG_HOME", join(dir, "config"));
  env("XDG_CACHE_HOME", join(dir, "cache"));
  env("XDG_DATA_HOME", join(dir, "data"));
  env("XDG_STATE_HOME", join(dir, "state"));
  struct sigaction sa = {.sa_handler = stop};
  sigaction(SIGINT, &sa, NULL);
  sigaction(SIGTERM, &sa, NULL);
  sigaction(SIGHUP, &sa, NULL);
  pid_t child = fork();
  if (!child) {
    execl(join(root, "tam-pane"), "tam-pane", "-c", join(root, "init.lua"),
          (char *)NULL);
    perror("Cannot start tam-pane");
    _exit(1);
  }
  int status = 1;
  if (child > 0) {
    while (!stopping) {
      int s;
      if (waitpid(child, &s, 0) == child) {
        if (WIFEXITED(s))
          status = WEXITSTATUS(s);
        break;
      }
      if (errno != EINTR)
        break;
    }
  } else
    perror("fork");
  drain();
  chdir("/");
  if (nftw(dir, discard, 32, FTW_DEPTH | FTW_PHYS | FTW_MOUNT))
    fprintf(stderr, "Left demo files in %s\n", dir);
  if (status && !stopping)
    fprintf(stderr, "Desktop failed. Check WSLg and Mesa, then retry.\n");
  return status;
missing:
  fprintf(stderr,
          "No Wayland display. Open a WSL 2 shell with WSLg enabled.\n");
  return 1;
}
