---
name: alt-linux
description: >
  Администрирование ALT Linux Sisyphus в ALT Игровая станция: apt-get, rpm,
  alt-system-update, снимки BTRFS (snapper), ядро 7.3.8-decky-alt, initrd и сети.
---

# Скилл: Система ALT Linux Sisyphus

## Тематические справочники
Перед глубокой настройкой прочитайте нужный файл рядом с этим скиллом:
- [`packages-flatpak.md`](packages-flatpak.md) — `apt-get`, `apt-repo`, `rpm`, `control`, `flatpak` и права доступа
- [`system-btrfs-kernel.md`](system-btrfs-kernel.md) — `snapper`, BTRFS, ядро `-decky-alt`, `make-initrd`, `zram`

## Повышение привилегий (`sudo` и `pkexec`)
- Используйте `sudo`, только если открыт интерактивный терминал для ввода пароля.
- Без интерактивного терминала (в графической среде или из фонового агента) запускайте команды через `pkexec` с понятной причиной для пользователя.
- Не оборачивайте команды, которые сами запрашивают права.

## Пакетный менеджер (`apt-get` и `rpm`)
- База: ALT Linux Sisyphus (`x86_64` + `x86_64-i586`). Не добавляйте сторонние репозитории без необходимости.
- Поиск и установка пакетов:
  ```bash
  apt-cache search <имя>
  apt-cache policy <пакет>
  sudo apt-get update && sudo apt-get install <пакет>
  ```
- Проверка установленного пакета: `rpm -q <пакет>` и `rpm -ql <пакет>`.
- Приоритеты пакетов проекта заданы в `/etc/apt/preferences.d/alt-handheld`.

## Приложения Flatpak (Flathub)
- Пользовательские приложения и лаунчеры удобно ставить через `flatpak` (без прав root и без риска для системных пакетов).
- Основные команды:
  ```bash
  flatpak remotes
  flatpak search <приложение>
  flatpak install flathub <ID>
  flatpak update
  ```
- В графическом режиме Flatpak интегрирован с центром приложений `plasma-discover`.

## Обновление системы и снимки BTRFS
- Используйте штатную команду обновления:
  ```bash
  sudo alt-system-update
  ```
- Скрипт автоматически создаёт снимок `snapper` до и после обновления, выполняет `apt-get dist-upgrade` и проверяет `initrd`.
- Просмотр и откат снимков:
  ```bash
  sudo snapper list
  ```
- Корень `/` смонтирован на `btrfs` (субтома `@` и `@home`), swap настроен через `zram` (`zstd`).

## Ядро, initrd и оборудование
- Активное ядро: `uname -r` -> `7.3.8-decky-alt` (с поддержкой `ntsync` и `sched_ext`).
- Пересборка initrd при обновлении ядра или модулей:
  ```bash
  sudo make-initrd -k "$(uname -r)"
  ```
- Сеть (Wi-Fi `ath11k_pci`) и Bluetooth (`btqca`):
  ```bash
  nmcli device status
  systemctl status NetworkManager wpa_supplicant bluetooth
  ```
- Логи системы и ядра для диагностики: `journalctl -p err -b` и `dmesg -T | tail -n 50`.

## Стиль общения с пользователем (ASD-STE100)
- Отвечайте на русском языке.
- Используйте короткие предложения до 25 слов, активный залог и прямой порядок слов.
- Излагайте факты, команды и результаты без лишних вводных слов.
