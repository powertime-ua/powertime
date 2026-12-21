#!/usr/bin/env python3
"""Збирає графіки з svitlo.live і публікує їх як API у форматі POWER TIME:
  api/regions.json        [["slug","Назва"], ...]
  api/<slug>.json         {"e":0,"s":{"1.1":{"2026-12-20":"<48 символів>","2026-12-21":"..."}}}
Символи: 1 — світло є, 2 — світла немає, 0 — даних немає (по півгодини; годинні дані дублюються).
Цей самий API читають сайт і програма POWER TIME.
Запуск: python scripts/update_data.py   (лише стандартний Python 3.9+)
УВАГА: розбір сторінок написано за описом їхнього тексту; перед використанням запустіть
один раз і перевірте data.json. Якщо розмітка svitlo.live зміниться, правте функцію parse()."""
import json, os, re, sys, html, datetime, urllib.request
from zoneinfo import ZoneInfo

REGIONS = {
 "kyiv":"м. Київ","kiivska-oblast":"Київська область","lvivska-oblast":"Львівська область",
 "odeska-oblast":"Одеська область","harkivska-oblast":"Харківська область","dnipropetrovska-oblast":"Дніпропетровська область",
 "zaporizka-oblast":"Запорізька область","poltavska-oblast":"Полтавська область","sumska-oblast":"Сумська область",
 "chernigivska-oblast":"Чернігівська область","cherkaska-oblast":"Черкаська область","vinnitska-oblast":"Вінницька область",
 "zhitomirska-oblast":"Житомирська область","volinska-oblast":"Волинська область","rivnenska-oblast":"Рівненська область",
 "ternopilska-oblast":"Тернопільська область","hmelnitska-oblast":"Хмельницька область","ivano-frankivska-oblast":"Івано-Франківська область",
 "zakarpatska-oblast":"Закарпатська область","chernivetska-oblast":"Чернівецька область","mikolaivska-oblast":"Миколаївська область",
 "hersonska-oblast":"Херсонська область","kirovogradska-oblast":"Кіровоградська область","donetska-oblast":"Донецька область",
 "luganska-oblast":"Луганська область",
}
# slug з svitlo.live → slug у цьому файлі (де відрізняється від списку вище)
SLUG_FIX = {"zhitomirska-oblast":"jitomirska-oblast"}
MAP = {"●":"1","+":"1","✕":"2","×":"2","x":"2","±":"2","-":"0","–":"0"}  # ± (можливе) трактуємо як відключення

def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent":"Mozilla/5.0 PowerTimeSite"})
    return urllib.request.urlopen(req, timeout=30).read().decode("utf-8","replace")

def to_text(raw):
    raw = re.sub(r"<(script|style)\b.*?</\1>", " ", raw, flags=re.S|re.I)
    raw = re.sub(r"<[^>]+>", " ", raw)
    return html.unescape(raw)

def parse(text, today, tomorrow):
    """повертає {черга: {дата: 48 символів}}"""
    out = {}
    for date, word in ((today, "сьогодні"), (tomorrow, "завтра")):
        for m in re.finditer(r"Графік на %s\s*[-–—]\s*черга\s*(\d+\.\d+)" % word, text, flags=re.I):
            q = m.group(1)
            syms = re.findall(r"[●✕×±+\-–]", text[m.end(): m.end()+1500])
            if len(syms) >= 24:
                hours = "".join(MAP.get(c, "0") for c in syms[:24])
                out.setdefault(q, {})[date] = "".join(ch * 2 for ch in hours)   # година → дві півгодини
    return out

def main():
    now = datetime.datetime.now(ZoneInfo("Europe/Kyiv"))
    today = now.date().isoformat()
    tomorrow = (now.date() + datetime.timedelta(days=1)).isoformat()
    os.makedirs("api", exist_ok=True)
    regions = []
    for slug, name in REGIONS.items():
        url = "https://svitlo.live/" + SLUG_FIX.get(slug, slug)
        try:
            text = to_text(fetch(url))
            qs = parse(text, today, tomorrow)
        except Exception as e:
            print("помилка", url, e, file=sys.stderr); continue
        if not qs:
            i = text.find("Графік")
            print("порожньо:", url, "| довжина тексту:", len(text), "| є «Графік на»:", "Графік на" in text,
                  "| уривок:", repr(text[max(0, i):max(0, i) + 300]) if i >= 0 else repr(text[:300]), file=sys.stderr)
            continue
        regions.append([slug, name])
        with open("api/%s.json" % slug, "w", encoding="utf-8") as f:
            json.dump({"e": 0, "s": qs}, f, ensure_ascii=False, separators=(",", ":"))
    if not regions:
        sys.exit("жодної області не прочитано — api/ не змінено")
    with open("api/regions.json", "w", encoding="utf-8") as f:
        json.dump(regions, f, ensure_ascii=False, separators=(",", ":"))
    print("готово, областей:", len(regions))

if __name__ == "__main__":
    main()
