# Link the pinned compositor a second time as a headless test display.
include Makefile
../../parent: build/tam-pane ../../../tests/keyboard.c
	$(CC) $(CFLAGS) -DTP_NATIVE_PRODUCTION -o $@ ../../../tests/keyboard.c -Wl,--wrap=tp_input_update_caps \
		$(PROD_WM_OBJS) $(WIRE_SERVER_OBJS) $(LUA_OBJS) $(LIBTAM_KMS) \
		$(LIBTAM_KEYMAP) $(LIBTAM_SESSION) $(LIBTAM_WIRE) $(LIBTAM) $(PROD_LIBS) -lm
