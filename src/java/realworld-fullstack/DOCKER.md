# Запуск в Docker (приложение + база данных)

Один образ содержит **и фронтенд, и бэкенд** (React собирается в статику и упаковывается внутрь Spring Boot), плюс отдельный контейнер **MySQL 8**. Приложение раздаётся с одного порта **8080**, БД доступна на хосте через **3308**.

## Требования

- Docker Desktop (или Docker Engine + compose plugin).
- Проверка: `docker --version` и `docker compose version`.

## Быстрый старт (одна команда)

```bash
cd ~/Desktop/realworld-fullstack
cp .env.example .env    # один раз: впишите свои пароль БД и TOKEN_SECRET
docker compose up --build
```

- `--build` собирает образ из `Dockerfile`. Первый раз это занимает несколько минут (скачиваются базовые образы `node`/`maven`/`jre`, ставятся npm- и maven-зависимости). Повторные сборки идут из кэша слоёв.
- Когда в логах появится `Started RealworldApplication` — открыть **http://localhost:8080**.
- Остановить: `Ctrl+C`, затем (необязательно) `docker compose down`.

Эквивалентно:

```bash
docker compose up -d --build     # в фоне
docker compose logs -f realworld-app
```

## Как устроена сборка (Dockerfile, 3 стадии)

1. **frontend** (`node:20-alpine`) — `npm install` + `npm run build` → статика React.
2. **backend** (`maven:3.9-eclipse-temurin-21`) — копирует `pom.xml` и `src`, кладёт собранный фронт в `src/main/resources/static`, запускает `mvn -DskipTests -Dskip.frontend.build=true package` → **один jar с API и SPA внутри**.
3. **runtime** (`eclipse-temurin:21-jre-alpine`) — только JRE + `realworld.jar` + `wait-for-it.sh`.

`docker-compose.yml` поднимает:
- **realworld-mysql** — `mysql:8.0`, `root/root`, volume `realworld-mysql-data`, healthcheck; порт на хосте `3308:3306`.
- **realworld-app** — образ из `Dockerfile`, ждёт готовности MySQL (`wait-for-it` + `depends_on: service_healthy`), стартует на `8080`.

База `realword` создаётся автоматически, схему накатывает Flyway при старте.

## Полезные команды

```bash
docker compose build                 # собрать образ без запуска
docker compose up -d                 # запустить в фоне
docker compose ps                    # статус контейнеров
docker compose logs -f realworld-app # логи приложения
docker compose logs -f realworld-mysql
docker compose down                  # остановить (данные БД сохраняются)
docker compose down -v               # остановить и удалить данные БД
docker compose up -d --build         # пересобрать и перезапустить после правок кода
```

Посмотреть БД:

```bash
docker exec -it realworld-mysql mysql -uroot -proot -e "use realword; show tables;"
# или любым клиентом: host 127.0.0.1, port 3308, user root, pass root
```

## Порты и переменные

| Что | Значение |
|-----|----------|
| Приложение (API + SPA) | `localhost:8080` |
| MySQL (снаружи) | `localhost:3308` → внутри `3306` |

Переменные приложения (в `docker-compose.yml`, service `realworld-app`):

| Переменная | Значение |
|---|---|
| `SPRING_PROFILE` | `dev` |
| `DB_HOST` | `realworld-mysql` |
| `DB_PORT` | `3306` (внутренний порт контейнера MySQL, НЕ 3308) |
| `DB_USER` / `DB_PASSWORD` | `root` / `root` |
| `TOKEN_SECRET` | base64-секрет JWT (≥32 байта) — **из `.env`** |

> **Секреты.** Пароль MySQL, `DB_PASSWORD` и `TOKEN_SECRET` берутся из файла **`.env`** (он в `.gitignore` и в репозиторий не попадает). `docker compose` читает `.env` автоматически. Шаблон — `.env.example`; если переменная не задана, compose упадёт с явной ошибкой (`... is not set`), а не запустится с небезопасным дефолтом.

> `TOKEN_SECRET` обязан быть в **base64** (декодируется через `Decoders.BASE64`). Для продакшена задайте свой.

## Частые вопросы

- **Порт занят** (`3308` или `8080`): остановите старый контейнер — `docker ps`, затем `docker compose down` в старом проекте.
- **Другой хост-порт**: поменяйте проброс (`"8080:8080"` / `"3308:3306"`) в `docker-compose.yml`.
- **Изменил фронт/бэкенд** — образ надо пересобрать: `docker compose up -d --build` (в Docker-режиме hot-reload нет; для разработки с hot-reload используйте `make dev`).
- **Данные БД** лежат в volume `realworld-mysql-data`; `docker compose down -v` удалит их.
- **Production**: смените `TOKEN_SECRET` и пароль БД, не публикуйте `3308` наружу, при необходимости задайте `SPRING_PROFILE` для боевого профиля.

## Только база (для локальной разработки)

Если нужен MySQL, а приложение запускаете локально (`make dev`/`make backend`):

```bash
docker compose up -d realworld-mysql     # MySQL на 127.0.0.1:3308
```