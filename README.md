# Практична робота 13.1: Time-Series Analytics з OpenHAB

## Варіант 1: InfluxDB Integration

Повноцінна система збору, зберігання та аналізу IoT даних з OpenHAB, InfluxDB 2.x та Grafana.

---

## Architecture Diagram

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   OpenHAB   │────▶│  InfluxDB   │◀────│   Grafana   │
│  (Items +   │     │    2.x      │     │  Dashboard  │
│   Rules)    │     │  (Metrics)  │     │  + Alerts   │
└─────────────┘     └─────────────┘     └─────────────┘
       │                    │
       │  Persistence       │  Flux queries
       │  (everyChange,     │  Visualization
       │   every15Min)      │  Line, Gauge, Stat
       ▼                    ▼
  7 sensors           Retention: 52w
  Simulated data      Bucket: openhab
```

---

## Quick Start

```bash
# Запуск всіх сервісів
docker compose up -d

# Чекаємо ~2 хвилини поки OpenHAB повністю стартує
# Перевірка: docker compose logs -f openhab
```

### Доступ

| Сервіс | URL | Логін/Пароль |
|--------|-----|--------------|
| **OpenHAB** | http://localhost:8080 | (перший запуск - створіть користувача) |
| **Grafana** | http://localhost:3000 | admin / admin123 |
| **InfluxDB** | http://localhost:8086 | admin / openhab123 |

### Після запуску

1. **OpenHAB** → Basic UI: http://localhost:8080/basicui/app
2. **Grafana** → Dashboards → IoT → OpenHAB IoT Analytics
3. **Дані** з'являться через 1-2 хвилини (rules генерують кожну хвилину)

---

## Metrics Catalog

| Item | Measurement | Unit | Опис |
|------|-------------|------|------|
| Temperature_Living | temperature | °C | Температура (добова симуляція) |
| Humidity_Living | humidity | % | Вологість |
| Pressure_Home | pressure | hPa | Атмосферний тиск |
| Light_Office | light | lx | Освітленість |
| Motion_Kitchen | motion | ON/OFF | Рух |
| Power_Total | power | W | Споживання (derived metric) |
| CO2_Office | co2 | ppm | CO2 |

---

## InfluxDB Query Examples (Flux)

```flux
// Temperature за останню годину
from(bucket: "openhab")
  |> range(start: -1h)
  |> filter(fn: (r) => r._measurement == "temperature")
  |> filter(fn: (r) => r._field == "value")

// Середнє споживання за годину
from(bucket: "openhab")
  |> range(start: -24h)
  |> filter(fn: (r) => r._measurement == "power")
  |> aggregateWindow(every: 1h, fn: mean)
```

---

## Grafana Dashboard

- **3 типи графіків**: Line (timeseries), Gauge, Stat
- **Time-range selector**: 15m, 1h, 6h, 24h, 7d
- **Панелі**: Temperature, Humidity, Power, CO2, Motion

---

## Continuous Queries (InfluxDB Tasks)

Створіть Task для щогодинних агрегацій:

```bash
docker exec -it influxdb influx task create \
  --org openhab \
  --name "hourly-aggregation" \
  --every 1h \
  -f /path/to/hourly_aggregation.flux
```

Або через InfluxDB UI: Load Data → Tasks → Create Task

---

## Project Structure

```
prakt131/
├── docker-compose.yml      # OpenHAB + InfluxDB + Grafana
├── openhab/
│   └── conf/
│       ├── items/demo.items
│       ├── persistence/influxdb.persist
│       ├── rules/analytics.rules
│       ├── services/influxdb.cfg
│       └── sitemaps/default.sitemap
├── grafana/
│   ├── provisioning/datasources/
│   ├── provisioning/dashboards/
│   └── dashboards/openhab-iot.json
├── influxdb/
│   └── tasks/hourly_aggregation.flux
└── README.md
```

---

## Alerting

Grafana Alerting (налаштувати вручну):

1. Grafana → Alerting → Alert rules → New
2. Виберіть панель Temperature
3. Умова: WHEN last() OF query(A) IS ABOVE 28

---

## Demo Video Checklist

- [ ] Показати docker compose up
- [ ] OpenHAB Basic UI з charts
- [ ] Grafana dashboard з даними
- [ ] InfluxDB Data Explorer з запитом

---

## Troubleshooting

**Немає даних в Grafana?**
- Перевірте що OpenHAB rules працюють: `docker compose logs openhab | grep -i rule`
- InfluxDB має дані: http://localhost:8086 → Data Explorer

**OpenHAB не підключається до InfluxDB?**
- Перевірте `openhab/conf/services/influxdb.cfg` — token має співпадати з docker-compose
- Перезапустіть: `docker compose restart openhab`
