# Fastfetch при открытии терминала (как в SteamOS).
# Подключается из /etc/bashrc только для интерактивных оболочек.
# FASTFETCH_SHOWN не даёт печатать приветствие повторно во вложенных bash.
if [ -n "${PS1-}" ] && [ -t 1 ] && [ -z "${FASTFETCH_SHOWN-}" ]; then
	FASTFETCH_SHOWN=1
	export FASTFETCH_SHOWN
	if command -v fastfetch >/dev/null 2>&1; then
		fastfetch
	fi
fi
