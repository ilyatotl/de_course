# ДЗ-1. Годовая инфляция по данным Всемирного 

## Выполнил Мерочкин Илья Александрович

Ноутбук загружает годовое изменение потребительских цен в Бразилии, Индии и ЮАР за 2000–2024 годы. Всемирный банк публикует для трёх стран один и тот же показатель `FP.CPI.TOTL.ZG`, поэтому его удобно сравнивать по странам и годам. Доступ к REST API открыт без ключа.

## Источник и схема

Одна строка соответствует одной стране и одному году. В выборке 75 наблюдений: 3 страны × 25 лет. API возвращает массив из метаданных страницы и списка наблюдений. Ноутбук запрашивает по 20 записей и читает страницы до номера `pages` включительно. [Запрос первой страницы](https://api.worldbank.org/v2/country/BRA;IND;ZAF/indicator/FP.CPI.TOTL.ZG?date=2000:2024&format=json&per_page=20&page=1)

Фрагмент ответа с полями, которые использует ноутбук:

```json
[
  {"page": 1, "pages": 4, "per_page": 20, "total": 75},
  [{
    "indicator": {"id": "FP.CPI.TOTL.ZG"},
    "countryiso3code": "BRA",
    "country": {"value": "Brazil"},
    "date": "2024",
    "value": 4.36746407652336
  }]
]
```

| Поле API | Тип JSON | Колонка ClickHouse | Значение |
|---|---|---|---|
| countryiso3code | string | country_code FixedString(3) | Код страны ISO |
| country.value | string | country_name String | Название страны |
| date | string | year UInt16 | Год наблюдения |
| value | number или null | inflation_pct Nullable(Float64) | Годовое изменение цен в процентах. Пропуск сохраняется как NULL |

## Архитектура

```mermaid
flowchart LR
    API[World Bank Indicators API] -->|4 страницы JSON| ETL[Jupyter Notebook]
    ETL -->|75 наблюдений| ST[Промежуточная таблица ClickHouse]
    ST -->|EXCHANGE TABLES| DB[(catalog.inflation)]
```

Перед записью ноутбук проверяет показатель и наличие ровно одной строки для каждой пары страна–год. Готовый снимок публикуется атомарно. Если запрос к API или вставка завершатся ошибкой, читателям будет доступен предыдущий снимок.

## Запуск

Понадобятся Git, Python 3.11, Docker с Compose и доступ к World Bank Indicators API. Команды выполняются в терминале из каталога задания.

```bash
git clone https://github.com/ilyatotl/de_course.git de_course
cd de_course/hm1
```

При первом запуске скопируйте шаблон настроек:

```bash
cp env.example .env
```

После копирования запустите:

```bash
docker compose up -d --wait
python3.11 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
jupyter lab notebooks/etl.ipynb
```

В JupyterLab выберите **Run → Run All Cells**. Для проверки идемпотентности выполните все ячейки ещё раз. Проверить число строк из терминала можно той же командой SQL:

```bash
docker compose exec db sh -c 'clickhouse-client --user "$CLICKHOUSE_USER" --password "$CLICKHOUSE_PASSWORD" --query "SELECT COUNT(*) FROM catalog.inflation"'
```

После работы выполните `docker compose down`. Данные останутся в именованном томе.


## Результат

```text
Всего строк: 75, уникальных пар страна–год: 75
b'BRA'  Brazil  2024  4.37%
b'BRA'  Brazil  2023  4.59%
b'BRA'  Brazil  2022  9.28%
b'BRA'  Brazil  2021  8.30%
b'BRA'  Brazil  2020  3.21%
```
