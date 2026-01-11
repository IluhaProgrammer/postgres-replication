# 🐘 PostgreSQL Replication Lab — Patroni + etcd + Docker

## 📌 Цель лабы

Эта лабораторная работа демонстрирует **настоящую high availability (HA)** для PostgreSQL с использованием **Patroni** и **etcd**.

В результате ты:

- Поднимешь **PostgreSQL cluster** (Primary + Replica)
- Увидишь, как **Patroni автоматически управляет ролями**
- Выполнишь **failover** (падение primary)
- Убедишься, что:
  - replica становится новым primary
  - старая primary после возврата **автоматически подключается как replica**


## 🧱 Архитектура

```
┌─────────┐        ┌──────────────┐
│  etcd   │◄──────►│   Patroni    │
│ (DCS)   │        │  (Leader)    │
└─────────┘        └──────────────┘
       ▲                    ▲
       │                    │
┌──────────────┐   ┌────────────────┐
│ patroni1     │   │ patroni2       │
│ PostgreSQL   │   │ PostgreSQL     │
│ primary/rep  │   │ replica/prim   │
└──────────────┘   └────────────────┘
```

**Компоненты:**

- **etcd** — Distributed Configuration Store (хранит состояние кластера)
- **Patroni** — оркестратор PostgreSQL (leader election, failover)
- **PostgreSQL 16** — база данных
- **Docker Compose** — инфраструктура лабы


## 📁 Структура проекта

```
day8-postgres/
├── docker-compose.yml
├── Dockerfile
├── patroni.yml
└── README.md
```


## ⚙️ Конфигурация

### 🔹 docker-compose.yml

- Поднимает:
  - `etcd`
  - `patroni1` (PostgreSQL instance)
  - `patroni2` (PostgreSQL instance)
- Для каждого Postgres используется **отдельный volume**
- REST API Patroni доступен на портах `8008`, `8009`


### 🔹 Dockerfile

Образ PostgreSQL 16 + Patroni:

- Устанавливается:
  - Python
  - Patroni с поддержкой etcd
  - psycopg
- Запуск контейнера сразу через `patroni patroni.yml`


### 🔹 patroni.yml (ключевое)

Основные моменты:

- `scope: pg-cluster` — имя кластера
- `etcd3.hosts` — хранение состояния
- `ttl / loop_wait` — heartbeat лидера
- `maximum_lag_on_failover` — защита от split-brain
- `use_pg_rewind: true` — автоматическое переподключение старого primary

PostgreSQL параметры:

- `wal_level = replica`
- `hot_standby = on`
- `max_wal_senders = 10`
- `replication slots = 10`

Создаётся пользователь:

```
replicator / replicator
```


## 🚀 Запуск лабы

```bash
docker compose up -d --build
```

Проверка контейнеров:

```bash
docker compose ps
```


## 🔍 Проверка кластера

### Узнать, кто primary

```bash
docker exec -it patroni1 patronictl list
```

Пример вывода:

```
+ Cluster: pg-cluster +---------+---------+----+-----------+
| Member   | Host    | Role    | State   | Lag |
+----------+---------+---------+---------+-----+
| patroni1 | patroni1| Leader  | running | 0   |
| patroni2 | patroni2| Replica | running | 0   |
+----------+---------+---------+---------+-----+
```

## 💥 Failover (ключевая часть)

### 1️⃣ Убиваем primary

```bash
docker stop patroni1
```

### 2️⃣ Наблюдаем failover

```bash
docker exec -it patroni2 patronictl list
```

Результат:

- `patroni2` становится **Leader**
- кластер остаётся доступным


## ♻️ Возврат старого primary

```bash
docker start patroni1
```

Что происходит:

- Patroni видит, что лидер уже есть
- Выполняется `pg_rewind`
- `patroni1` **автоматически становится replica**