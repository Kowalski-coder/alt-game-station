#!/usr/bin/env python3
"""Мониторинг компонентов ALT Игровая станция с уведомлением в MAX.

Отслеживает ядро CachyOS Deckify, патчи портативок, игровые настройки
CachyOS и прошивки.
Уведомление уходит только при изменении версии или SHA.
"""

import hashlib
import json
import os
import re
import ssl
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
STATE_DIR = Path(os.environ.get("ALT_MAX_STATE_DIR", str(ROOT / ".state")))
STATE_FILE = STATE_DIR / "max_monitor_state.json"

UA = "alt-game-station-monitor/1.0"
TIMEOUT = 40

MAX_API = "https://platform-api2.max.ru/messages"

KERNEL_REPO = "CachyOS/linux-cachyos"
KERNEL_DIR = "linux-cachyos-deckify"
PATCHES_REPO = "cachyos/kernel-patches"
SETTINGS_REPO = "CachyOS/CachyOS-Settings"
SETTINGS_FILES = [
    "usr/lib/sysctl.d/70-cachyos-settings.conf",
    "usr/lib/udev/rules.d/60-ioschedulers.rules",
    "etc/security/limits.d/20-audio.conf",
    "usr/lib/modules-load.d/ntsync.conf",
]
ALT_SRPM_URL = "https://packages.altlinux.org/en/sisyphus/srpms/{name}/"
ALT_PACKAGES = {
    "linux_firmware": "firmware-linux",
    "alsa_ucm_conf": "alsa-ucm-conf",
    "steamdeck_firmware": "steamdeck-firmware",
}

REBUILD_HINT = (
    "пересобрать пакет/ядро в проекте alt_game_station "
    "и опубликовать в repo"
)


def load_env(path):
    data = {}
    if not path.exists():
        return data
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        data[key.strip()] = value.strip().strip('"').strip("'")
    return data


def http_get(url, headers=None):
    req = urllib.request.Request(url, headers={"User-Agent": UA, **(headers or {})})
    with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
        return resp.read()


def http_json(url):
    headers = {"Accept": "application/vnd.github+json"}
    token = os.environ.get("GITHUB_TOKEN", "")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return json.loads(http_get(url, headers).decode("utf-8"))


def sha256(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def short(value, length=10):
    return value[:length] if value else "нет"


def fetch_text(url):
    return http_get(url).decode("utf-8", "replace")


def last_commit(repo, path):
    try:
        items = http_json(
            f"https://api.github.com/repos/{repo}/commits?path={path}&per_page=1"
        )
        if items:
            item = items[0]
            return item.get("sha", ""), item.get("html_url", "")
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError):
        pass
    return "", f"https://github.com/{repo}/commits/master/{path}"


def check_kernel():
    raw = f"https://raw.githubusercontent.com/{KERNEL_REPO}/master/{KERNEL_DIR}"
    pkgbuild = fetch_text(f"{raw}/PKGBUILD")
    variables = dict(re.findall(r"^(_[A-Za-z0-9_]+)=([^\s#]+)", pkgbuild, re.MULTILINE))
    match = re.search(r"^pkgver=([^\s#]+)", pkgbuild, re.MULTILINE)
    version = match.group(1) if match else "unknown"
    for key, value in variables.items():
        version = version.replace("${" + key + "}", value).replace("$" + key, value)
    config_hash = sha256(fetch_text(f"{raw}/config"))
    commit_sha, commit_url = last_commit(KERNEL_REPO, KERNEL_DIR)
    return {
        "id": "kernel_cachyos_deckify",
        "title": "Ядро CachyOS Deckify",
        "version": version,
        "sha": commit_sha or config_hash,
        "detail": {"config": config_hash[:12]},
        "url": commit_url,
    }


def patch_version_key(name):
    parts = re.findall(r"\d+", name)
    return tuple(int(part) for part in parts)


def check_kernel_patches(preferred=""):
    tree = http_json(
        f"https://api.github.com/repos/{PATCHES_REPO}/git/trees/master?recursive=1"
    )
    entries = {}
    version = ""
    for item in tree.get("tree", []):
        path = item.get("path", "")
        match = re.match(r"^(\d+(?:\.\d+)+)/misc/(0001-(?:acpi-call|handheld)\.patch)$", path)
        if not match:
            continue
        entries.setdefault(match.group(1), {})[match.group(2)] = item.get("sha", "")
    needed = {"0001-acpi-call.patch", "0001-handheld.patch"}
    complete = [name for name, files in entries.items() if needed <= set(files)]
    if preferred and preferred in entries:
        version = preferred
    elif complete:
        version = max(complete, key=patch_version_key)
    elif entries:
        version = max(entries, key=patch_version_key)
    files = entries.get(version, {})
    digest = sha256(json.dumps(files, sort_keys=True))
    commit_sha, commit_url = last_commit(PATCHES_REPO, f"{version}/misc")
    return {
        "id": "kernel_patches",
        "title": f"Патчи портативок CachyOS ({version or 'нет версии'})",
        "version": version or "unknown",
        "sha": digest,
        "detail": {name: short(value, 8) for name, value in files.items()},
        "url": commit_url,
    }


def check_settings():
    hashes = {}
    urls = {}
    for path in SETTINGS_FILES:
        raw = f"https://raw.githubusercontent.com/{SETTINGS_REPO}/master/{path}"
        hashes[path] = sha256(fetch_text(raw))[:12]
    changed_path = SETTINGS_FILES[0]
    commit_sha, commit_url = last_commit(SETTINGS_REPO, changed_path)
    combined = sha256(json.dumps(hashes, sort_keys=True))
    return {
        "id": "cachyos_settings",
        "title": "Игровые настройки CachyOS",
        "version": combined[:12],
        "sha": combined,
        "detail": hashes,
        "url": commit_url,
    }


def alt_version(srpm):
    url = ALT_SRPM_URL.format(name=srpm)
    try:
        page = fetch_text(url)
    except (urllib.error.URLError, urllib.error.HTTPError):
        return None, url
    match = re.search(
        r"Version:\s*(?:\s|<[^>]+>)*([0-9][0-9A-Za-z.+_-]*)", page
    )
    if match:
        return match.group(1).strip(), url
    found = re.findall(r"\b\d{2,4}\.\d{2,3}(?:\.\d{2})?\b", page)
    return (found[0] if found else None), url


def check_alt_package(key, srpm, title):
    version, url = alt_version(srpm)
    return {
        "id": key,
        "title": title,
        "version": version or "нет данных",
        "sha": version or "",
        "detail": {},
        "url": url,
    }


def check_firmware():
    items = []
    for key, title in (
        ("linux_firmware", "linux-firmware"),
        ("alsa_ucm_conf", "alsa-ucm-conf (ucm2)"),
        ("steamdeck_firmware", "steamdeck-firmware"),
    ):
        version, url = alt_version(ALT_PACKAGES[key])
        if version is None and key == "steamdeck_firmware":
            continue
        items.append(
            {
                "id": key,
                "title": f"Прошивки: {title}",
                "version": version or "нет данных",
                "sha": version or "",
                "detail": {},
                "url": url,
            }
        )
    return items


def collect():
    results = []
    kernel_version = ""
    try:
        kernel = check_kernel()
        results.append(kernel)
        kernel_version = kernel.get("version", "")
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError, KeyError) as exc:
        print(f"[kernel_cachyos_deckify] ошибка проверки: {exc}", file=sys.stderr)
    preferred = ".".join(kernel_version.split(".")[:2]) if kernel_version not in ("", "unknown") else ""
    try:
        results.append(check_kernel_patches(preferred))
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError, KeyError) as exc:
        print(f"[kernel_patches] ошибка проверки: {exc}", file=sys.stderr)
    try:
        results.append(check_settings())
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError, KeyError) as exc:
        print(f"[cachyos_settings] ошибка проверки: {exc}", file=sys.stderr)
    try:
        results.extend(check_firmware())
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError) as exc:
        print(f"[firmware] ошибка проверки: {exc}", file=sys.stderr)
    return results


def load_state():
    if not STATE_FILE.exists():
        return {}
    try:
        return json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except ValueError:
        return {}


def save_state(state):
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    tmp = STATE_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")
    tmp.replace(STATE_FILE)


def build_message(changes):
    blocks = []
    for item in changes:
        old = item["old"] or "нет"
        detail = ""
        if item.get("detail"):
            parts = ", ".join(f"{k.split('/')[-1]}={v}" for k, v in item["detail"].items())
            detail = f"\nФайлы: {parts}"
        if item["id"] in ("linux_firmware", "alsa_ucm_conf", "steamdeck_firmware"):
            detail += "\nПроверить: ath11k/QCA2066, amd/sof sof-vangogh, alsa ucm2"
        blocks.append(
            f"Компонент: {item['title']}\n"
            f"Изменение: {old} -> {item['version']}{detail}\n"
            f"Ссылка на коммит/релиз: {item['url']}\n"
            f"Что сделать: {REBUILD_HINT}"
        )
    stamp = datetime.now(timezone.utc).strftime("%d.%m.%Y %H:%M UTC")
    header = f"ALT Игровая станция: обновления компонентов ({stamp})"
    return header + "\n\n" + "\n\n".join(blocks)


def send_max(text, token, chat_id, ca_file=""):
    param = "chat_id" if int(chat_id) < 0 else "user_id"
    payload = json.dumps({"text": text}).encode("utf-8")
    req = urllib.request.Request(
        f"{MAX_API}?{param}={chat_id}",
        data=payload,
        headers={
            "Authorization": token,
            "Content-Type": "application/json",
            "User-Agent": "alt-game-station-monitor",
        },
        method="POST",
    )
    ctx = ssl.create_default_context(cafile=ca_file or None)
    with urllib.request.urlopen(req, timeout=TIMEOUT, context=ctx) as resp:
        return resp.status, resp.read().decode("utf-8", "replace")


def main():
    env = load_env(ENV_FILE)
    for key in ("GITHUB_TOKEN",):
        if env.get(key):
            os.environ.setdefault(key, env[key])
    token = os.environ.get("MAX_BOT_TOKEN") or env.get("MAX_BOT_TOKEN", "")
    chat_id = os.environ.get("MAX_CHAT_ID") or env.get("MAX_CHAT_ID", "")
    ca_file = os.environ.get("DECKY_MAX_CA_FILE") or env.get("DECKY_MAX_CA_FILE", "")
    if not token or not chat_id:
        print("нет MAX_BOT_TOKEN или MAX_CHAT_ID", file=sys.stderr)
        return 2

    if "--test" in sys.argv:
        status, body = send_max(
            "ALT Игровая станция: тестовое сообщение от монитора компонентов.",
            token,
            chat_id,
            ca_file,
        )
        print("MAX test:", status, body[:200])
        return 0 if status < 300 else 1

    current = collect()
    if not current:
        print("не удалось получить данные ни по одному источнику", file=sys.stderr)
        return 3

    state = load_state()
    changes = []
    for item in current:
        previous = state.get(item["id"], {})
        old = previous.get("version")
        same_version = old == item["version"]
        same_sha = previous.get("sha") == item["sha"]
        if old is not None and not (same_version and same_sha):
            changes.append({**item, "old": old})
        state[item["id"]] = {
            "version": item["version"],
            "sha": item["sha"],
            "detail": item.get("detail", {}),
            "url": item["url"],
            "checked": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        }

    save_state(state)

    if not changes:
        print("изменений нет")
        return 0

    text = build_message(changes)
    if "--dry-run" in sys.argv:
        print(text)
        print("| dry-run: сообщение не отправлено")
        return 0
    status, body = send_max(text, token, chat_id, ca_file)
    print("изменений:", len(changes), "| MAX:", status, body[:200])
    return 0 if status < 300 else 1


if __name__ == "__main__":
    sys.exit(main())
