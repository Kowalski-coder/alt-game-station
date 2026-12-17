---
name: alt-steam
description: >
  Работа со Steam, Game Mode (gamescope-session-steam), Proton, PortProtonQt,
  MangoHud, GameMode и контроллером Steam Deck в ALT Игровая станция.
---

# Скилл: Steam и игровой стек (ALT Игровая станция)

## Тематические справочники
Перед диагностикой графики и контроллеров прочитайте файл рядом с этим скиллом:
- [`gaming-devices.md`](gaming-devices.md) — ПК (AMD/Intel), портативные консоли, Vulkan, `inputplumber`

## Режимы работы и переключение
- **Игровой режим (Game Mode):** `gamescope-session-steam` (сессия `gamescope-wayland`).
- **Рабочий стол:** KDE Plasma Wayland.
- **Переключение сессии:** используйте команду `alt-session-select` или ярлык на рабочем столе.
- **Автооткат:** при сбое `gamescope` система автоматически возвращает рабочий стол Plasma.

## Steam и запуск игр
- Клиент Steam запускается через `steam` (`i586-steam`).
- Сторонние игры (`.exe`, `.dll`) запускайте через `PortProtonQt` (`/usr/bin/portprotonqt`).
- Производительность и оверлей:
  - `gamemoderun %command%` — включение `gamemode` (приоритеты CPU/GPU и `ananicy-cpp`).
  - `mangohud %command%` — оверлей FPS, температур и нагрузки.
- Конфиги и сохранения Steam лежат в `~/.local/share/Steam/`.

## Контроллер, вентилятор и питание (Steam Deck)
- Ввод: `hid_steam`, `inputplumber`, правила `70-steam-jupiter-input.rules` и `99-steamdeck-controller.rules`.
- Проверить загрузку модулей Deck:
  ```bash
  lsmod | grep -E 'steam|mfd_steamdeck|ath11k|snd_sof'
  ```
- Охлаждение: сервис `jupiter-fan-control.service`.
  ```bash
  systemctl status jupiter-fan-control
  ```
- При проблемах с игрой в Game Mode запустите её из терминала KDE, чтобы увидеть лог `steam` и `gamescope`.

## Стиль общения с пользователем (ASD-STE100)
- Отвечайте на русском языке.
- Используйте короткие предложения до 25 слов, активный залог и прямой порядок слов.
- Излагайте факты, команды и результаты без лишних вводных слов.
