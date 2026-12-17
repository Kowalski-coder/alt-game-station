# ALT Game Station

**ALT Game Station** — игровой дистрибутив на базе ALT Linux Sisyphus для портативных консолей и игровых ПК.

## Основные возможности

- Два режима работы: **Игровой режим** (`gamescope-session-steam`) и **Рабочий стол** (KDE Plasma Wayland).
- Поддержка портативных консолей: Steam Deck (LCD и OLED), ASUS ROG Ally / Ally X, Lenovo Legion Go, MSI Claw, GPD Win, OneXPlayer.
- Ядро серии `-decky-alt` с патчами для портативных устройств.
- Поддержка `steamos-manager` (TDP, профили GPU, питание Wi-Fi, сброс к заводским настройкам).
- Интеграция с `PortProtonQt`, `gamemode`, `mangohud`, `ananicy-cpp` и `flatpak` (Flathub в Discover).
- Установщик Calamares с корнем `btrfs`, субтомами `@` / `@home` и снимками `snapper`.

## Структура репозитория

- `overlay/` — системные конфиги, правила `udev`, скрипты сессий и списки пакетов.
- `packaging/` — RPM-спеки дополнительных компонентов (`steamos-manager`).
- `scripts/` — скрипты сборки пакетов, репозитория, ядра и ISO-образа.
- `mkimage/` — профиль генерации базового образа.

## Документация

- [AGENTS.md](AGENTS.md) — главный регламент для агентов и разработчиков.
- [AUTOHANDHELD.md](AUTOHANDHELD.md) — подробная архитектура системы и сборка ISO.
- [BUILD-kernel-deckify.md](BUILD-kernel-deckify.md) — инструкция по сборке ядра.
- [CONTRIBUTING.md](CONTRIBUTING.md) — руководство для контрибьюторов.
