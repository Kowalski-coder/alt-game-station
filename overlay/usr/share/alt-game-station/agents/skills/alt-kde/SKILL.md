---
name: alt-kde
description: >
  Настройка KDE Plasma Wayland, экранов, звука PipeWire, Konsole, приложений
  рабочего стола и браузера DeckyBird в ALT Игровая станция.
---

# Скилл: Рабочий стол KDE Plasma Wayland

## Тематические справочники
Перед настройкой экранов и звука прочитайте файл рядом с этим скиллом:
- [`plasma-audio-display.md`](plasma-audio-display.md) — `kscreen-doctor`, PipeWire, WirePlumber, `kwalletrc`, Konsole

## Сессия и дисплеи
- Рабочий стол работает на **KDE Plasma Wayland**.
- Масштаб по умолчанию для Steam Deck и экранов — `100%` (`alt-scale-100`).
- Управление экранами и частотой обновления из терминала:
  ```bash
  kscreen-doctor -o
  ```
- Настройки Plasma лежат в `~/.config/kdeglobals`, `~/.config/kwinrc`, `~/.config/plasma-org.kde.plasma.desktop-appletsrc`.

## Звук (PipeWire и WirePlumber)
- Звуковая подсистема: `pipewire`, `wireplumber`, `pipewire-pulse`.
- На Steam Deck OLED используется драйвер `snd_sof_amd_vangogh` и профиль UCM2 `sof-nau8821-max`.
- Проверка и управление громкостью из CLI:
  ```bash
  wpctl status
  wpctl set-volume @DEFAULT_AUDIO_SINK@ 70%
  ```
- При отсутствии звука проверьте `systemctl --user status pipewire wireplumber`.

## Терминал Konsole и приложения
- Профиль Konsole по умолчанию: `ALT.profile`, светлая тема `ALTWhite`, размер окна `142x32`.
- Браузер по умолчанию: `DeckyBird` (`/opt/deckybird`).
- Основные утилиты KDE: `dolphin` (файлы), `kate` / `kwrite` (текст), `spectacle` (скриншоты), `ark` (архивы), `gwenview` (фото), `plasma-systemmonitor` (монитор), `partitionmanager` (диски).
- Виртуальная клавиатура в Wayland: `plasma-keyboard`.

## Стиль общения с пользователем (ASD-STE100)
- Отвечайте на русском языке.
- Используйте короткие предложения до 25 слов, активный залог и прямой порядок слов.
- Излагайте факты, команды и результаты без лишних вводных слов.
