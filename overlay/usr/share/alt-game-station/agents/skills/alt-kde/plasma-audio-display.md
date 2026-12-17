# Экраны, звук PipeWire и настройки KDE

## Дисплеи в KDE Plasma Wayland
- Список выходов, разрешений и частот: `kscreen-doctor -o`.
- Пример смены масштаба: `kscreen-doctor output.1.scale.1`.
- Профили энергопитания и яркости управляет `powerdevil`.

## Звук PipeWire и WirePlumber
- По умолчанию используется `pipewire` + `wireplumber` + `pipewire-pulse`.
- Проверка состояния пользовательских сервисов:
  ```bash
  systemctl --user status pipewire wireplumber
  ```
- Просмотр устройств и громкости: `wpctl status`.
- Перезапуск аудиостека без перезагрузки:
  ```bash
  systemctl --user restart pipewire wireplumber
  ```

## Бумажник KDE и терминал
- KWallet отключён системно в `/etc/xdg/kwalletrc` (`Enabled=false`).
- Konsole использует профиль `ALT.profile` с размером окна `142x32`.
