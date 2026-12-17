# Пакеты ALT Linux, `control` и Flatpak

## Особенности APT в ALT Linux
- `apt-get` в ALT Linux работает поверх пакетов RPM.
- В стандартном ALT ядро не обновляется через `apt-get dist-upgrade`; для обновлений нашей сборки используйте `alt-system-update`.
- Просмотр подключённых репозиториев: `apt-repo` и `/etc/apt/sources.list.d/`.
- Проверка, какому пакету принадлежит файл: `rpm -qf /путь/к/файлу`.
- Проверка целостности установленного пакета: `rpm -V <пакет>`.

## Утилита `control`
- `control` управляет системными политиками доступа в ALT Linux.
- Посмотреть статус политики: `control <имя>` (например, `control sudo`).
- Список всех политик: `control list`.

## Flatpak и права доступа
- Поиск и установка: `flatpak search <имя>`, `flatpak install flathub <ID>`.
- Для Flatpak-игр и MangoHud используйте слой `org.freedesktop.Platform.VulkanLayer.MangoHud`.
- Для выдачи доступа Flatpak-приложениям к внешним дискам с играми используйте `flatpak override --user --filesystem=/путь <ID>` или `Flatseal`.
