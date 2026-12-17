# tty1 — сессия Game Mode / десктоп (аналог SteamOS)
if [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
	exec /usr/local/bin/alt-session-boot
fi
