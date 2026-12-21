# POWER TIME — сайт
Статичний сайт для GitHub Pages: `index.html` + папка `api/` (API у форматі POWER TIME).
1. Завантажте всі файли в репозиторій, у Settings → Pages виберіть гілку main, папку root.
2. Папку `api/` оновлює GitHub Actions кожні ~10 хв (`.github/workflows/update.yml`, скрипт `scripts/update_data.py`). Її читають і сайт, і програма.
3. Посилання на завантаження — у блоці CFG на початку скрипта в `index.html` (DOWNLOAD_EXE, DOWNLOAD_ZIP). Поки порожні — показується «Тимчасово недоступно».
Перший запуск: вкладка Actions → «Оновлення даних» → Run workflow.

## Оновлення програми (сервер = сайт)
- Програма читає `version.json` з сайту (`UpdateFeed` у `config/params.txt`), показує вікно оновлення і сама завантажує та ставить нову версію (лише https, перевірка SHA-256).
- Випуск: завантажте новий `POWER TIME.exe` у GitHub Releases, потім
  `python scripts/make_version.py "POWER TIME.exe" 1.0.1 <https-посилання на exe> --added "..." --fixes "..."`
  і закомітьте `version.json`.
- Номер версії в `version.json` має збігатися з `AppVersion` у `config/params.txt` нової збірки, інакше програма пропонуватиме оновлення знову.


