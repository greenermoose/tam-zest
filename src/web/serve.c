/* The demo's web server, for Linux, macOS and Windows. It answers only this
 * computer. README has the commands that compile it.
 *
 *   serve SITE [PORT [MBIT]]   serve the folder SITE
 *   serve try [PORT]           get the ready-made demo, check it and serve it
 *   serve fetch                get and check it only
 *
 * MBIT limits the speed for tests: all answers share it, and each waits 20 ms
 * first. PLAIN=1 leaves out the isolation headers, as many web hosts do.
 * try and fetch need curl and tar, and run in the top folder of tam-zest.
 *
 * One thread serves every connection. Files are sent in pieces, because the
 * page reads the disk image with Range requests. */
#ifdef _WIN32
#define FD_SETSIZE 128
#include <winsock2.h>
#include <ws2tcpip.h>
#include <direct.h>
#else
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE /* macOS hides INADDR_LOOPBACK without it */
#define _FILE_OFFSET_BITS 64
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
#endif
#include <ctype.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>

/* What differs between the systems. */
#ifdef _WIN32
typedef SOCKET sock;
typedef struct _stat64 file_info;
#define NO_SOCK INVALID_SOCKET
#define get_info _stat64
#define seek_to _fseeki64
#define make_dir(p) _mkdir(p)
#define REMOVE_READY "if exist build\\web\\ready rmdir /s /q build\\web\\ready"
static bool would_block(void) { return WSAGetLastError() == WSAEWOULDBLOCK; }
static bool port_taken(void) { return WSAGetLastError() == WSAEADDRINUSE || WSAGetLastError() == WSAEACCES; }
static void close_sock(sock s) { closesocket(s); }
static bool no_wait(sock s) { u_long on = 1; return ioctlsocket(s, FIONBIO, &on) == 0; }
static double now(void) { return (double)GetTickCount64(); }
#else
typedef int sock;
typedef struct stat file_info;
#define NO_SOCK (-1)
#define get_info stat
#define seek_to fseeko
#define make_dir(p) mkdir(p, 0777)
#define REMOVE_READY "rm -rf build/web/ready"
static bool would_block(void) { return errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR; }
static bool port_taken(void) { return errno == EADDRINUSE; }
static void close_sock(sock s) { close(s); }
static bool no_wait(sock s) {
    return s < FD_SETSIZE && fcntl(s, F_SETFL, O_NONBLOCK) == 0 && fcntl(s, F_SETFD, FD_CLOEXEC) == 0;
}
static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec * 1e3 + (double)t.tv_nsec / 1e6;
}
#endif

static void stop(const char *format, ...) {
    va_list args;
    va_start(args, format);
    vfprintf(stderr, format, args);
    va_end(args);
    fputc('\n', stderr);
    exit(1);
}

/* ---- Serving ---- */

enum { CONNECTIONS = 60, REQUEST = 16384, PIECE = 65536 };

struct conn {
    sock s;
    enum { READING, SENDING, ENDING } state; /* ENDING: answered, waiting for the browser to close */
    uint64_t turn;                           /* when it last did something, to drop the idlest */
    char in[REQUEST + 1];
    size_t in_len, request_len;
    char out[PIECE];
    size_t out_len, out_sent;
    FILE *file;
    int64_t left;   /* bytes of the file still to read */
    double due;     /* do not send before this time */
    bool keep;
};

static struct conn *conns[CONNECTIONS];
static const char *site;
static bool plain;
static double rate, line_free; /* bytes a millisecond, and when the shared line is next free */
static uint64_t turns, requests, sent;

static void drop(int i) {
    if (conns[i]->file)
        fclose(conns[i]->file);
    close_sock(conns[i]->s);
    free(conns[i]);
    conns[i] = NULL;
}

/* A header's value in the request, or NULL. Names ignore case. */
static const char *header(const struct conn *c, const char *name, char *value, size_t size) {
    size_t n = strlen(name);
    const char *line = strstr(c->in, "\r\n");
    for (; line && line < c->in + c->request_len - 4; line = strstr(line, "\r\n")) {
        line += 2;
        size_t i = 0;
        while (i < n && tolower((unsigned char)line[i]) == name[i])
            i++;
        if (i < n || line[n] != ':')
            continue;
        const char *start = line + n + 1, *end = strstr(line, "\r\n");
        while (start < end && (*start == ' ' || *start == '\t'))
            start++;
        while (end > start && (end[-1] == ' ' || end[-1] == '\t'))
            end--;
        size_t len = (size_t)(end - start);
        if (len >= size)
            len = size - 1;
        memcpy(value, start, len);
        value[len] = 0;
        return value;
    }
    return NULL;
}

static void answer(struct conn *c, const char *status, const char *type, const char *extra, int64_t length) {
    int n = snprintf(c->out, sizeof c->out,
        "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %lld\r\nCache-Control: no-cache\r\n"
        "X-Content-Type-Options: nosniff\r\n%s%s%s\r\n",
        status, type, (long long)length, extra,
        plain ? "" : "Cross-Origin-Opener-Policy: same-origin\r\nCross-Origin-Embedder-Policy: require-corp\r\n"
                     "Cross-Origin-Resource-Policy: same-origin\r\n",
        c->keep ? "" : "Connection: close\r\n");
    c->out_len = (size_t)n;
    c->out_sent = 0;
    c->left = 0;
    c->due = rate > 0 ? now() + 20 : 0;
    c->state = SENDING;
}

static void answer_text(struct conn *c, const char *status, const char *text) {
    answer(c, status, "text/plain; charset=utf-8", "", (int64_t)strlen(text));
    if (strncmp(c->in, "HEAD ", 5) != 0)
        c->out_len += (size_t)snprintf(c->out + c->out_len, sizeof c->out - c->out_len, "%s", text);
}

static void refuse(struct conn *c, const char *status, const char *text) {
    c->keep = false;
    answer_text(c, status, text);
}

static const char *type_of(const char *name) {
    static const char *const types[][2] = {
        {".html", "text/html; charset=utf-8"}, {".js", "text/javascript"}, {".mjs", "text/javascript"},
        {".css", "text/css"}, {".wasm", "application/wasm"}, {".txt", "text/plain; charset=utf-8"},
    };
    const char *dot = strrchr(name, '.');
    for (size_t i = 0; dot && i < sizeof types / sizeof *types; i++)
        if (strcmp(dot, types[i][0]) == 0)
            return types[i][1];
    return "application/octet-stream";
}

/* The site uses plain names. Refusing all others, and names that start with a
 * dot, keeps requests inside its folder on every system. */
static bool locate(const char *url, size_t len, char *path, size_t size) {
    if (len == 0 || url[0] != '/' || strlen(site) + len + sizeof "index.html" > size)
        return false;
    for (size_t i = 0; i < len; i++) {
        if (!isalnum((unsigned char)url[i]) && !strchr("/._-", url[i]))
            return false;
        if (url[i] == '.' && url[i - 1] == '/')
            return false;
    }
    snprintf(path, size, "%s%.*s%s", site, (int)len, url, len == 1 ? "index.html" : "");
    return true;
}

/* bytes=START- or bytes=START-END. Other forms get the whole file. */
static bool read_range(const char *text, int64_t *start, int64_t *end) {
    int64_t values[2] = {0, INT64_MAX};
    if (strncmp(text, "bytes=", 6) != 0)
        return false;
    text += 6;
    for (int i = 0; i < 2; i++) {
        if (isdigit((unsigned char)*text)) {
            values[i] = 0;
            for (; isdigit((unsigned char)*text); text++) {
                if (values[i] > (INT64_MAX - 9) / 10)
                    return false;
                values[i] = values[i] * 10 + (*text - '0');
            }
        } else if (i == 0) {
            return false;
        }
        if (i == 0 && *text++ != '-')
            return false;
    }
    *start = values[0];
    *end = values[1];
    return *text == 0 && *start <= *end;
}

static void respond(struct conn *c) {
    char value[256], path[4096], etag[64], extra[256];
    size_t line = strcspn(c->in, "\r\n");
    c->keep = false;
    if (strlen(c->in) < c->request_len) { /* a zero byte */
        refuse(c, "400 Bad Request", "Bad request\n");
        return;
    }
    bool head = strncmp(c->in, "HEAD ", 5) == 0;
    if (!head && strncmp(c->in, "GET ", 4) != 0) {
        refuse(c, "405 Method Not Allowed", "Only GET and HEAD work here\n");
        return;
    }
    const char *url = c->in + (head ? 5 : 4);
    size_t url_len = strcspn(url, " \r\n");
    const char *version = url + url_len;
    if ((size_t)(version - c->in) + 9 != line || strncmp(version, " HTTP/1.", 8) != 0 ||
        header(c, "content-length", value, sizeof value) || header(c, "transfer-encoding", value, sizeof value)) {
        refuse(c, "400 Bad Request", "Bad request\n");
        return;
    }
    /* A web page elsewhere can point its own name at this computer. Answer only to these. */
    const char *host = header(c, "host", value, sizeof value);
    size_t host_len = host ? strcspn(host, ":") : 0;
    if (!(host_len == 9 && strncmp(host, "localhost", 9) == 0) && !(host_len == 9 && strncmp(host, "127.0.0.1", 9) == 0)) {
        refuse(c, "403 Forbidden", "Open this page as http://localhost\n");
        return;
    }
    const char *connection = header(c, "connection", value, sizeof value);
    c->keep = version[8] == '1' && !(connection && (strcmp(connection, "close") == 0 || strcmp(connection, "Close") == 0));

    size_t path_len = 0;
    while (path_len < url_len && url[path_len] != '?')
        path_len++;
    if (path_len == 5 && strncmp(url, "/sent", 5) == 0) { /* for check.mjs */
        snprintf(value, sizeof value, "%llu %llu", (unsigned long long)sent, (unsigned long long)requests);
        answer_text(c, "200 OK", value);
        return;
    }
    requests++;
    file_info info;
    if (!locate(url, path_len, path, sizeof path) || get_info(path, &info) != 0 ||
        (info.st_mode & S_IFMT) != S_IFREG || !(c->file = fopen(path, "rb"))) {
        answer_text(c, "404 Not Found", "Not found\n");
        return;
    }
    int64_t size = info.st_size, start = 0, end = size - 1;
    const char *status = "200 OK";
    snprintf(etag, sizeof etag, "\"%llx-%llx\"", (unsigned long long)size, (unsigned long long)info.st_mtime);
    int n = snprintf(extra, sizeof extra, "Accept-Ranges: bytes\r\nETag: %s\r\n", etag);
    const char *known = header(c, "if-none-match", value, sizeof value);
    if (known && strcmp(known, etag) == 0) {
        status = "304 Not Modified";
        head = true;
    } else {
        const char *same = header(c, "if-range", value, sizeof value);
        bool ranges = !same || strcmp(same, etag) == 0;
        const char *range = header(c, "range", value, sizeof value);
        int64_t from, to;
        if (ranges && range && read_range(range, &from, &to)) {
            if (from >= size) {
                fclose(c->file);
                c->file = NULL;
                snprintf(extra + n, sizeof extra - (size_t)n, "Content-Range: bytes */%lld\r\n", (long long)size);
                answer(c, "416 Range Not Satisfiable", "text/plain", extra, 0);
                return;
            }
            start = from;
            end = to < end ? to : end;
            status = "206 Partial Content";
            snprintf(extra + n, sizeof extra - (size_t)n, "Content-Range: bytes %lld-%lld/%lld\r\n",
                (long long)start, (long long)end, (long long)size);
        }
    }
    int64_t length = end - start + 1;
    if (!head && seek_to(c->file, start, SEEK_SET) != 0) {
        fclose(c->file);
        c->file = NULL;
        refuse(c, "500 Internal Server Error", "The file could not be read\n");
        return;
    }
    answer(c, status, type_of(path), extra, length);
    if (head) {
        fclose(c->file);
        c->file = NULL;
    } else {
        c->left = length;
        sent += (uint64_t)length;
    }
}

/* Answer the next request once all of it has arrived. */
static void next_request(struct conn *c) {
    c->in[c->in_len] = 0;
    for (size_t i = 0; i + 4 <= c->in_len; i++) {
        if (memcmp(c->in + i, "\r\n\r\n", 4) == 0) {
            char after = c->in[i + 4];
            c->request_len = i + 4;
            c->in[i + 4] = 0;
            respond(c);
            c->in[i + 4] = after;
            return;
        }
    }
    if (c->in_len == REQUEST)
        refuse(c, "431 Request Header Fields Too Large", "The request is too long\n");
}

/* These return false when the connection is finished. */
static bool receive(struct conn *c) {
    if (c->state == ENDING)
        c->in_len = 0;
    int n = (int)recv(c->s, c->in + c->in_len, (int)(REQUEST - c->in_len), 0);
    if (n <= 0)
        return n < 0 && would_block();
    c->in_len += (size_t)n;
    if (c->state == READING)
        next_request(c);
    return true;
}

static bool transmit(struct conn *c) {
    if (c->out_sent < c->out_len) {
        int n = (int)send(c->s, c->out + c->out_sent, (int)(c->out_len - c->out_sent), 0);
        if (n < 0)
            return would_block();
        c->out_sent += (size_t)n;
        if (c->out_sent < c->out_len)
            return true;
    }
    if (c->left > 0) {
        size_t want = c->left < PIECE ? (size_t)c->left : PIECE;
        if (fread(c->out, 1, want, c->file) != want)
            return false; /* the file became shorter, so end the connection */
        c->left -= (int64_t)want;
        c->out_len = want;
        c->out_sent = 0;
        if (rate > 0) {
            double t = now();
            c->due = line_free = (line_free > t ? line_free : t) + (double)want / rate;
        }
        return true;
    }
    if (c->file)
        fclose(c->file);
    c->file = NULL;
    if (!c->keep) {
        shutdown(c->s, 1); /* no more to send: SHUT_WR, SD_SEND */
        c->state = ENDING;
        return true;
    }
    c->state = READING;
    c->in_len -= c->request_len;
    memmove(c->in, c->in + c->request_len, c->in_len);
    next_request(c);
    return true;
}

static void accept_one(sock listener) {
    sock s = accept(listener, NULL, NULL);
    if (s == NO_SOCK)
        return;
    int free_slot = -1, idlest = -1;
    for (int i = 0; i < CONNECTIONS; i++) {
        if (!conns[i])
            free_slot = i;
        else if (conns[i]->state != SENDING && (idlest < 0 || conns[i]->turn < conns[idlest]->turn))
            idlest = i;
    }
    if (free_slot < 0 && idlest >= 0) {
        drop(idlest);
        free_slot = idlest;
    }
    struct conn *c = free_slot >= 0 && no_wait(s) ? malloc(sizeof *c) : NULL;
    if (!c) {
        close_sock(s);
        return;
    }
    c->s = s;
    c->state = READING;
    c->turn = ++turns;
    c->in_len = c->out_len = c->out_sent = 0;
    c->file = NULL;
    c->left = 0;
    conns[free_slot] = c;
}

static void serve(const char *folder, int port, double mbit) {
    char index[4096];
    file_info info;
    site = folder;
    plain = getenv("PLAIN") != NULL;
    rate = mbit * 1e6 / 8 / 1e3;
    snprintf(index, sizeof index, "%s/index.html", site);
    if (get_info(index, &info) != 0)
        stop("There is no demo in %s. Run make first.", site);
#ifdef _WIN32
    WSADATA data;
    if (WSAStartup(MAKEWORD(2, 2), &data) != 0)
        stop("Windows could not start its network code.");
#else
    signal(SIGPIPE, SIG_IGN);
#endif
    sock listener = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in address;
    memset(&address, 0, sizeof address);
    address.sin_family = AF_INET;
    address.sin_port = htons((uint16_t)port);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    int on = 1;
#ifdef _WIN32
    setsockopt(listener, SOL_SOCKET, SO_EXCLUSIVEADDRUSE, (const char *)&on, sizeof on);
#else
    setsockopt(listener, SOL_SOCKET, SO_REUSEADDR, &on, sizeof on);
#endif
    if (listener == NO_SOCK || !no_wait(listener) ||
        bind(listener, (const struct sockaddr *)&address, sizeof address) != 0 || listen(listener, 64) != 0)
        stop(port_taken() ? "Port %d is in use. Choose another, such as %d." : "Port %d could not be opened. Try another, such as %d.",
            port, port + 1);
    printf("Open http://localhost:%d/ in a browser. Press Ctrl+C here to stop.\n", port);
    fflush(stdout);

    for (;;) {
        fd_set readable, writable;
        double wait = -1, t = now();
        FD_ZERO(&readable);
        FD_ZERO(&writable);
        FD_SET(listener, &readable);
        sock top = listener;
        for (int i = 0; i < CONNECTIONS; i++) {
            struct conn *c = conns[i];
            if (!c)
                continue;
            if (c->state != SENDING)
                FD_SET(c->s, &readable);
            else if (c->due <= t)
                FD_SET(c->s, &writable);
            else if (wait < 0 || c->due - t < wait)
                wait = c->due - t;
            if (c->s > top)
                top = c->s;
        }
        struct timeval pause = {(long)(wait / 1e3), 0};
        pause.tv_usec = (int)((wait - (double)pause.tv_sec * 1e3) * 1e3) + 1;
        if (pause.tv_usec > 999999)
            pause.tv_usec = 999999;
        if (select((int)top + 1, &readable, &writable, NULL, wait < 0 ? NULL : &pause) < 0) {
            if (would_block())
                continue;
            stop("The server stopped: waiting for the network failed.");
        }
        for (int i = 0; i < CONNECTIONS; i++) {
            struct conn *c = conns[i];
            if (!c)
                continue;
            bool in = FD_ISSET(c->s, &readable), out = FD_ISSET(c->s, &writable);
            if (in || out)
                c->turn = ++turns;
            if ((in && !receive(c)) || (out && !transmit(c)))
                drop(i);
        }
        if (FD_ISSET(listener, &readable))
            accept_one(listener);
    }
}

/* ---- SHA-256 as specified in FIPS 180-4, from libtam's src/tam_sha256.c ---- */

struct sha256 {
    uint32_t state[8];
    uint64_t bytes;
    uint8_t block[64];
    size_t used;
};

static const uint32_t K[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
};

static uint32_t rotr(uint32_t x, unsigned n) { return (x >> n) | (x << (32 - n)); }

static void compress(uint32_t state[8], const uint8_t block[64]) {
    uint32_t w[64];
    for (int i = 0; i < 16; i++) {
        w[i] = (uint32_t)block[4 * i] << 24 | (uint32_t)block[4 * i + 1] << 16 |
               (uint32_t)block[4 * i + 2] << 8 | (uint32_t)block[4 * i + 3];
    }
    for (int i = 16; i < 64; i++) {
        uint32_t s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = state[0], b = state[1], c = state[2], d = state[3];
    uint32_t e = state[4], f = state[5], g = state[6], h = state[7];
    for (int i = 0; i < 64; i++) {
        uint32_t S1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        uint32_t ch = (e & f) ^ (~e & g);
        uint32_t t1 = h + S1 + ch + K[i] + w[i];
        uint32_t S0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
        uint32_t t2 = S0 + maj;
        h = g; g = f; f = e; e = d + t1;
        d = c; c = b; b = a; a = t1 + t2;
    }
    state[0] += a; state[1] += b; state[2] += c; state[3] += d;
    state[4] += e; state[5] += f; state[6] += g; state[7] += h;
}

static void sha256_init(struct sha256 *ctx) {
    static const uint32_t H0[8] = {
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    };
    memcpy(ctx->state, H0, sizeof H0);
    ctx->bytes = 0;
    ctx->used = 0;
}

static void sha256_update(struct sha256 *ctx, const void *data, size_t len) {
    const uint8_t *p = data;
    ctx->bytes += len;
    if (ctx->used > 0) {
        size_t take = 64 - ctx->used;
        if (take > len) take = len;
        memcpy(ctx->block + ctx->used, p, take);
        ctx->used += take;
        p += take;
        len -= take;
        if (ctx->used < 64) return;
        compress(ctx->state, ctx->block);
        ctx->used = 0;
    }
    for (; len >= 64; p += 64, len -= 64) compress(ctx->state, p);
    memcpy(ctx->block, p, len);
    ctx->used = len;
}

static void sha256_final(struct sha256 *ctx, uint8_t digest[32]) {
    uint64_t bits = ctx->bytes * 8;
    ctx->block[ctx->used++] = 0x80;
    if (ctx->used > 56) {
        memset(ctx->block + ctx->used, 0, 64 - ctx->used);
        compress(ctx->state, ctx->block);
        ctx->used = 0;
    }
    memset(ctx->block + ctx->used, 0, 56 - ctx->used);
    for (int i = 0; i < 8; i++) ctx->block[56 + i] = (uint8_t)(bits >> (56 - 8 * i));
    compress(ctx->state, ctx->block);
    for (int i = 0; i < 8; i++) {
        digest[4 * i] = (uint8_t)(ctx->state[i] >> 24);
        digest[4 * i + 1] = (uint8_t)(ctx->state[i] >> 16);
        digest[4 * i + 2] = (uint8_t)(ctx->state[i] >> 8);
        digest[4 * i + 3] = (uint8_t)ctx->state[i];
    }
    memset(ctx, 0, sizeof *ctx);
}

static void sha256_hex(const uint8_t digest[32], char out[64 + 1]) {
    static const char hex[] = "0123456789abcdef";
    for (int i = 0; i < 32; i++) {
        out[2 * i] = hex[digest[i] >> 4];
        out[2 * i + 1] = hex[digest[i] & 0x0f];
    }
    out[64] = '\0';
}

/* ---- The ready-made demo ---- */

/* A value from src/web/pins.mk. A variable of the same name replaces it, for tests. */
static void pin(const char *name, char *value, size_t size) {
    char line[1024];
    const char *given = getenv(name);
    if (given) {
        snprintf(value, size, "%s", given);
        return;
    }
    FILE *f = fopen("src/web/pins.mk", "r");
    if (!f)
        stop("Run this in the tam-zest folder: src/web/pins.mk is missing.");
    size_t n = strlen(name);
    value[0] = 0;
    while (fgets(line, sizeof line, f)) {
        if (strncmp(line, name, n) != 0 || strncmp(line + n, " =", 2) != 0)
            continue;
        const char *start = line + n + 2;
        while (*start == ' ' || *start == '\t')
            start++;
        snprintf(value, size, "%.*s", (int)strcspn(start, " \t\r\n"), start);
        break;
    }
    fclose(f);
}

static bool plain_text(const char *s, const char *others) {
    for (; *s; s++)
        if (!isalnum((unsigned char)*s) && !strchr(others, *s))
            return false;
    return true;
}

static void hash_file(const char *path, char hex[65]) {
    static unsigned char piece[PIECE];
    struct sha256 h;
    size_t n;
    FILE *f = fopen(path, "rb");
    if (!f)
        stop("The download could not be read.");
    sha256_init(&h);
    while ((n = fread(piece, 1, sizeof piece, f)) > 0)
        sha256_update(&h, piece, n);
    if (ferror(f))
        stop("The download could not be read.");
    fclose(f);
    unsigned char digest[32];
    sha256_final(&h, digest);
    sha256_hex(digest, hex);
}

/* Returns the folder that holds the demo. It is named after the checksum, so
 * a new one is never mixed with an old one. */
static const char *fetch(void) {
    static char folder[160];
    char address[512], sum[128], got[65], command[1024], index[192];
    file_info info;
    pin("ready", address, sizeof address);
    pin("ready_sha256", sum, sizeof sum);
    if (!*address || !*sum)
        stop("No ready-made demo has been published yet. To build it, run: make");
    if (strlen(sum) != 64 || !plain_text(sum, "") || !plain_text(address, ":/._~-"))
        stop("The address or checksum in src/web/pins.mk is wrong.");
    snprintf(folder, sizeof folder, "build/web/ready/%s", sum);
    snprintf(index, sizeof index, "%s/index.html", folder);
    if (get_info(index, &info) == 0)
        return folder;
    if (system(REMOVE_READY) != 0)
        stop("The folder build/web/ready could not be removed.");
    make_dir("build");
    make_dir("build/web");
    make_dir("build/web/ready");
    if (make_dir("build/web/ready/new") != 0)
        stop("The folder build/web/ready could not be made.");
    puts("Downloading the ready-made demo.");
    fflush(stdout);
    snprintf(command, sizeof command, "curl -fL --retry 2 -o build/web/ready/download.tar \"%s\"", address);
    if (system(command) != 0)
        stop("The download failed. Check the connection and try again.");
    hash_file("build/web/ready/download.tar", got);
    if (strcmp(got, sum) != 0) {
        remove("build/web/ready/download.tar");
        stop("The download does not match its checksum, so it was deleted. Try again.");
    }
    if (system("tar -xf build/web/ready/download.tar -C build/web/ready/new") != 0)
        stop("The download could not be unpacked.");
    remove("build/web/ready/download.tar");
    if (rename("build/web/ready/new", folder) != 0 || get_info(index, &info) != 0)
        stop("The download holds no demo.");
    return folder;
}

static int port_number(const char *text) {
    char *end;
    long port = strtol(text, &end, 10);
    if (*end || port < 1 || port > 65535)
        stop("The port must be a number from 1 to 65535.");
    return (int)port;
}

int main(int argc, char **argv) {
    if (argc < 2 || argc > 4)
        stop("Use: serve SITE [PORT [MBIT]], serve try [PORT] or serve fetch");
    if (strcmp(argv[1], "fetch") == 0) {
        fetch();
        return 0;
    }
    int port = argc > 2 ? port_number(argv[2]) : 8097;
    serve(strcmp(argv[1], "try") == 0 ? fetch() : argv[1], port, argc > 3 ? atof(argv[3]) : 0);
}
