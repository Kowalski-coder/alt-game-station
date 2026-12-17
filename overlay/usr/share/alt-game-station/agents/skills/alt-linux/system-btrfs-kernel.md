# BTRFS, `snapper`, ядро и `make-initrd`

## Снимки BTRFS (`snapper`)
- Корень `/` размечен на BTRFS (субтома `@` и `@home`).
- `alt-system-update` создаёт снимки `pre` и `post` вокруг `apt-get dist-upgrade`.
- Просмотр снимков: `pkexec snapper list`.
- Удаление старого снимка: `pkexec snapper delete <номер>`.

## Ядро и `make-initrd`
- В системе используется ядро `-decky-alt` (`7.3.8-decky-alt`) с патчами handheld, `ntsync` и `sched_ext`.
- `make-initrd` в ALT Linux собирает `initramfs` по набору модулей (`features`) с `udev`.
- Пересборка для текущего ядра: `pkexec make-initrd -k "$(uname -r)"`.
- Проверка доступных модулей в системе: `modinfo <модуль>`.

## Память и сервисы
- Swap настроен через `zram` (`zstd`, половина ОЗУ, максимум 8 ГБ).
- Пороги OOM защищает `earlyoom`, приоритеты процессов — `ananicy-cpp`.
- Диагностика загрузки и ошибок: `systemctl --failed` и `journalctl -p err -b`.
