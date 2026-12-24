# /etc/profile.d/zz-tamlinux.sh: the demo's console login. Other login shells
# (those that the page or a test starts) carry on as usual.
case $- in *i*)
  if [ "$(tty)" = /dev/hvc0 ] && [ -x /usr/local/bin/tam-clam ]; then
    printf '\nTamlinux, on Alpine Linux %s and Linux %s\n\n' "$(cat /etc/alpine-release)" "$(uname -r)"
    printf 'To start the desktop, type \033[1mtam-desktop\033[0m and press Enter.\n'
    printf 'This is a real Linux system in your browser. It has no network, and\n'
    printf 'everything in it is gone when you close the tab.\n\n'
    export SHELL=/usr/local/bin/tam-clam
    unset PS1 ENV # Alpine's, which tam-clam would show as they are
    # Tell the page through the console itself. demo-page may not be ready yet.
    printf '\033]5379;prompt\007'
    exec tam-clam
  fi ;;
esac
