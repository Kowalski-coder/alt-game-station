# Устройства ввода, графика и Vulkan

## Поддерживаемое железо
- Портативные ПК: Steam Deck (LCD/OLED), ASUS ROG Ally / Ally X, Lenovo Legion Go, MSI Claw, GPD Win, OneXPlayer.
- Настольные ПК и ноутбуки с GPU AMD и Intel.

## Графика и Vulkan (AMD / Intel)
- Драйверы: `mesa` (`RADV` для AMD, `ANV` для Intel), `gamescope` и `gamemode`.
- Проверка поддержки Vulkan:
  ```bash
  vulkaninfo --summary
  ```
- Проверка OpenGL: `glxinfo -B` (из `mesa-demos`, если установлен).

## Контроллеры и `inputplumber`
- Эмуляция и переназначение геймпадов работает через сервис `inputplumber`.
- Статус сервиса: `systemctl status inputplumber`.
- Подключённые устройства ввода: `ls -la /dev/input/by-id/` и `evtest`.
- Для Steam Deck дополнительно работают `hid_steam`, `steamdeck_hwmon` и `jupiter-fan-control`.
