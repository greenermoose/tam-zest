#include "../src/mac/ansi.h"

#include <assert.h>
#include <stdio.h>
#include <string.h>

static void check_case(const char *input, const char *expected) {
    size_t len = strlen(input);
    unsigned char whole[1024];
    unsigned char streamed[1024];
    assert(len < sizeof(whole));

    ansi_strip_state s1 = ANSI_TEXT;
    size_t n1 = ansi_strip_bytes(&s1, (const unsigned char *)input, len, whole);
    whole[n1] = '\0';
    assert(strcmp((const char *)whole, expected) == 0);

    ansi_strip_state s2 = ANSI_TEXT;
    size_t n2 = 0;
    for (size_t i = 0; i < len; i++) {
        n2 += ansi_strip_bytes(&s2, (const unsigned char *)input + i, 1, streamed + n2);
    }
    streamed[n2] = '\0';
    assert(n1 == n2);
    assert(strcmp((const char *)streamed, expected) == 0);
}

int main(void) {
    /* Device Status Report (cursor position query) and cursor move */
    check_case("boot\x1b[999;999H\x1b[6nready\r\n", "bootready\r\n");

    /* SGR colors and private modes */
    check_case("[\x1b[0;32m  OK  \x1b[0m] Started \x1b[?25lservice\x1b[?25h.\n",
               "[  OK  ] Started service.\n");

    /* OSC terminated by BEL and by ST (systemd OSC 3008) */
    check_case("\x1b]0;title\x07line1\n\x1b]3008;start=1;user=root\x1b\\line2\n",
               "line1\nline2\n");

    /* Charset designation (intermediate escape) and 2-byte escape */
    check_case("\x1b(B\x1b" "c\x1b" "7hello\t\x1b" "8world\n", "hello\tworld\n");

    /* DCS / APC terminated by ST */
    check_case("a\x1bP1$r0m\x1b\\b\x1b_ignored\x1b\\c", "abc");

    /* Stray C0 controls and DEL dropped, UTF-8 (including 0x9B byte in U+259B) preserved */
    check_case("ok\x01\x07\x08\x7f \xe2\x96\x9b\xe2\x9c\x93\n", "ok \xe2\x96\x9b\xe2\x9c\x93\n");

    printf("ansi tests passed\n");
    return 0;
}
