#!/usr/bin/env python3
"""Оновлює version.json після випуску нової версії POWER TIME.
Приклад:
  python scripts/make_version.py "POWER TIME.exe" 1.0.1 \
     "https://github.com/ВАШ_ЛОГІН/powertime/releases/download/v1.0.1/POWER.TIME.exe" \
     --added "Нова функція" --improved "Швидша робота" --fixes "Виправлено помилку" [--type Критичне]
Потім: закомітьте version.json — віджети з меншою версією побачать оновлення.
Версія має збігатися з AppVersion у config/params.txt нової збірки."""
import argparse, hashlib, json
ap = argparse.ArgumentParser()
ap.add_argument("exe"); ap.add_argument("version"); ap.add_argument("url")
ap.add_argument("--type", default="Звичайне", help="Звичайне або Критичне")
for k in ("added", "improved", "fixes"):
    ap.add_argument("--" + k, action="append", default=[])
a = ap.parse_args()
if not a.url.startswith("https://"):
    raise SystemExit("url має починатися з https://")
data = open(a.exe, "rb").read()
n = len(data)
d = {"version": a.version, "type": a.type,
     "size": f"{n/1048576:.1f} MB" if n >= 1048576 else f"{max(1, n//1024)} KB",
     "url": a.url, "sha256": hashlib.sha256(data).hexdigest(),
     "added": a.added, "improved": a.improved, "fixes": a.fixes}
json.dump(d, open("version.json", "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(json.dumps(d, ensure_ascii=False, indent=2))
