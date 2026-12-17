# Сборка ядра `-decky-alt`

Документ описывает сборку RPM-пакетов ядра **ALT Game Station** в контейнере `localhost/alt-kernelbuild:latest`.

Главный регламент и ссылки на остальные документы приведены в [AGENTS.md](AGENTS.md).

---

## 1. Требования к окружению

- Контейнер: `localhost/alt-kernelbuild:latest` на базе ALT Linux Sisyphus.
- Инструменты: `rpmbuild`, `gcc16`, `gcc16-c++`, `dwarves`, `bc`, `flex`, `bison`, `kmod`, `libssl-devel`, `libelf-devel`, `libxxhash-devel`.
- Исходный код: архив и патчи ядра CachyOS (`config`, `0001-acpi-call.patch`, `0001-handheld.patch`).
- Свободное место: не менее 15 ГБ в `/var/tmp/kernel-build`.

---

## 2. Запуск сборки

Используйте скрипт [scripts/build-release.sh](scripts/build-release.sh):

```bash
# Полная сборка (ядро + ISO + проверка) с окном статуса в foot
bash scripts/build-release.sh --all --foot --jobs 8

# Пересборка и проверка только ISO
bash scripts/build-release.sh --iso --verify --foot
```

Скрипт запускает [scripts/watch-build.sh](scripts/watch-build.sh) в окне терминала `foot` и отображает прогресс.

---

## 3. Этапы сборки ядра

1. Скрипт загружает исходники ядра в `/var/tmp/kernel-build/SOURCES/`.
2. Спек [kernel-cachyos-deckify.spec](kernel-cachyos-deckify.spec) применяет патчи `0001-acpi-call.patch` и `0001-handheld.patch`.
3. Конфигурация задает `LOCALVERSION="-decky-alt"`, `CONFIG_KERNEL_ZSTD=y`, `CONFIG_MODULE_COMPRESS_ZSTD=y` и модули Steam Deck (`=m`).
4. `rpmbuild` собирает четыре пакета в `kernel-pkg/decky-out/`:
   - `kernel-image-decky-*.x86_64.rpm`
   - `kernel-modules-drm-decky-*.x86_64.rpm`
   - `kernel-headers-decky-*.x86_64.rpm`
   - `kernel-headers-modules-decky-*.x86_64.rpm`
5. Скрипт исключает `debuginfo`-пакеты из `kernel-pkg/decky-out/`.

---

## 4. Проверка собранного ядра

Перед сборкой ISO проверьте наличие модулей Steam Deck:

```bash
rpm -qlp kernel-pkg/decky-out/kernel-image-decky-*.rpm | grep -E 'vmlinuz|steamdeck|nau8821'
```
