#ifndef TAM_ZEST_MAC_ANSI_H
#define TAM_ZEST_MAC_ANSI_H

#include <stddef.h>

typedef enum {
    ANSI_TEXT = 0,
    ANSI_ESC,
    ANSI_ESC_INTER,
    ANSI_CSI,
    ANSI_OSC,
    ANSI_OSC_ESC,
    ANSI_ST,
    ANSI_ST_ESC
} ansi_strip_state;

/* Strip ANSI/VT escape sequences and non-whitespace C0 controls from a byte
 * stream while preserving printable ASCII, UTF-8 bytes, \n, \r and \t.
 * out must have space for at least len bytes (may alias in). */
static inline size_t ansi_strip_bytes(ansi_strip_state *state,
                                      const unsigned char *in, size_t len,
                                      unsigned char *out) {
    size_t n = 0;
    ansi_strip_state s = *state;

    for (size_t i = 0; i < len; i++) {
        unsigned char c = in[i];
        switch (s) {
        case ANSI_TEXT:
            if (c == 0x1b) {
                s = ANSI_ESC;
            } else if ((c >= 0x20 && c != 0x7f) || c == '\n' || c == '\r' || c == '\t') {
                out[n++] = c;
            }
            break;
        case ANSI_ESC:
            if (c == '[') {
                s = ANSI_CSI;
            } else if (c == ']') {
                s = ANSI_OSC;
            } else if (c == 'P' || c == 'X' || c == '^' || c == '_') {
                s = ANSI_ST;
            } else if (c >= 0x20 && c <= 0x2f) {
                s = ANSI_ESC_INTER;
            } else if (c == 0x1b) {
                s = ANSI_ESC;
            } else {
                s = ANSI_TEXT;
            }
            break;
        case ANSI_ESC_INTER:
            if (c >= 0x20 && c <= 0x2f) {
                /* stay in intermediate */
            } else if (c == 0x1b) {
                s = ANSI_ESC;
            } else {
                s = ANSI_TEXT;
            }
            break;
        case ANSI_CSI:
            if (c >= 0x20 && c <= 0x3f) {
                /* parameter or intermediate byte */
            } else if (c == 0x1b) {
                s = ANSI_ESC;
            } else {
                s = ANSI_TEXT;
            }
            break;
        case ANSI_OSC:
            if (c == 0x07) {
                s = ANSI_TEXT;
            } else if (c == 0x1b) {
                s = ANSI_OSC_ESC;
            }
            break;
        case ANSI_OSC_ESC:
            if (c == '\\') {
                s = ANSI_TEXT;
            } else if (c == 0x1b) {
                s = ANSI_OSC_ESC;
            } else if (c == 0x07) {
                s = ANSI_TEXT;
            } else {
                s = ANSI_OSC;
            }
            break;
        case ANSI_ST:
            if (c == 0x1b) {
                s = ANSI_ST_ESC;
            }
            break;
        case ANSI_ST_ESC:
            if (c == '\\') {
                s = ANSI_TEXT;
            } else if (c == 0x1b) {
                s = ANSI_ST_ESC;
            } else {
                s = ANSI_ST;
            }
            break;
        }
    }

    *state = s;
    return n;
}

#endif
