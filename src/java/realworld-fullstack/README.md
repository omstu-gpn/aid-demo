# RealWorld — Spring Boot + React (объединённый проект)

[RealWorld](https://github.com/gothinkster/realworld) «Conduit»: REST API на **Spring Boot 3 / Java 21** и SPA на **React + Redux** (`react-redux-realworld-example-app`) — лежат вместе в одном проекте и **редактируются независимо**. Бэкенд и фронтенд собираются/запускаются каждый своей командой; при желании их можно собрать в один runnable jar (Maven-профиль `bundled`).

## Структура

```
realworld-fullstack/
├── Makefile                     # удобные команды запуска/сборки (см. ниже)
├── pom.xml                      # Maven-бэкенд (Spring Boot)
├── src/main/java/...            # Java: API, security, JPA
├── src/main/resources/
│   ├── application*.properties  # конфигурация
│   └── db/migration, db/testdata
├── frontend/                    # React + Redux SPA (полностью редактируемая)
│   ├── package.json
│   ├── patches/                 # patch-package: фикс webpack-dev-server под новый Node
│   ├── public/                  # index.html, main.css, ionicons (локальные ассеты)
│   └── src/
├── docker-compose.yml
├── Dockerfile
└── wait-for-it.sh
```

## Требования

- **JDK 21+**. На этой машине по умолчанию стоит JDK 27, но для сборки нужен **JDK 23** (Lombok под JDK 23+ требует `-proc:full` — в `pom.xml` уже включён). Makefile сам подставляет JDK 23.
- **Maven** — не в PATH, используется `./mvnw` (wrapper, Maven 3.9.6 уже скачан).
- **Node.js + npm** — в `~/.local/bin`, на PATH есть.
- **MySQL 8** — через Docker (`make db`).

## Запуск одной командой

```bash
cd realworld-fullstack
cp .env.example .env    # один раз: впишите пароль БД и TOKEN_SECRET (файл gitignored)
make dev
```

Поднимает MySQL (если не запущен), ждёт его готовности, стартует бэкенд (:8080) и фронтенд (:4100), печатает URL. **Ctrl+C — останавливает всё.** Логи: `logs/backend.log`, `logs/frontend.log`.

Открыть **http://localhost:4100**.

Если нужно по частям (отдельные терминалы):

```bash
make db          # MySQL (docker, :3308)
make backend     # терминал 1 (:8080)
make frontend    # терминал 2 (:4100; первый раз: cd frontend && npm install)
```

`make help` — список всех команд:

```
make dev       ✅ одной командой: MySQL + backend + frontend (:4100)
make db        поднять MySQL (docker, :3308)
make backend   запустить Spring Boot API (:8080)
make frontend  запустить React dev-сервер (:4100, прокси на :8080)
make build     собрать только бэкенд (jar без SPA)
make bundle    собрать единый jar (API + SPA)
make up        docker compose: MySQL + приложение (:8080); сначала make bundle
make down      остановить docker compose
```

> **Почему Makefile.** В твоём терминале `mvn` нет в PATH, а `java` по умолчанию — JDK 27. Makefile выставляет `JAVA_HOME` на JDK 23 (`/usr/libexec/java_home -v 23`), запускает `./mvnw` и задаёт `DB_HOST/DB_PORT` для MySQL из compose. Вручную без make: `export JAVA_HOME=$(/usr/libexec/java_home -v 23)`.

## Сборка

```bash
make build     # только бэкенд -> target/realworld-0.0.1-SNAPSHOT.jar (без SPA)
make bundle    # единый jar: собирает фронт, кладёт в classpath:/static, Spring Boot раздаёт SPA
```

Напрямую:

```bash
JAVA_HOME=$(/usr/libexec/java_home -v 23) ./mvnw clean package
JAVA_HOME=$(/usr/libexec/java_home -v 23) ./mvnw -Pbundled clean package
```

## Docker (приложение + БД)

```bash
docker compose up --build        # образ сам соберёт фронт+бэкенд; MySQL :3308, приложение :8080
```

Подробная инструкция (шаги, команды, порты, переменные) — в [`DOCKER.md`](DOCKER.md).

## Переменные окружения

| Переменная       | По умолчанию (dev)      | Назначение                              |
|------------------|-------------------------|-----------------------------------------|
| `SPRING_PROFILE` | `dev`                   | активный профиль Spring                 |
| `DB_HOST`        | `localhost`             | хост MySQL                              |
| `DB_PORT`        | `3306`                  | порт MySQL (compose — 3308)             |
| `DB_USER`        | `root`                  | пользователь БД                         |
| `DB_PASSWORD`    | из `.env`               | пароль БД                               |
| `TOKEN_SECRET`   | из `.env`               | секрет подписи JWT (base64, ≥ 32 байта) |

> **Секреты — в `.env`.** `DB_PASSWORD` и `TOKEN_SECRET` читаются из `.env` (gitignored; шаблон — `.env.example`). `TOKEN_SECRET` **обязательно** в base64 (декодируется через `Decoders.BASE64`), сгенерировать: `openssl rand -base64 48`. В репозиторий секреты не попадают.

## API и маршруты

REST API в корне: `/articles`, `/articles/{slug}`, `/users`, `/users/login`, `/user`, `/profiles/{username}`, `/tags`.
SPA-роуты (`/login`, `/register`, `/editor`, `/article/:slug`, `/settings`, `/@username`) в bundled-режиме отдают `index.html` (`SpaController`); статика (`/static/**`, `/main.css`, `/ionicons/**`) — из `static/`.
Невалидный/просроченный JWT трактуется как «не аутентифицирован» (401), а не 500.

## Технологии

**Бэкенд:** Spring Boot 3, Spring Data JPA, Spring Security + JWT, Flyway, MySQL, ModelMapper, spring-arg-resolver, Lombok.
**Фронтенд:** React 16, Redux, React Router 4, react-router-redux, superagent, react-scripts (CRA 1.1.1 + `patch-package` под современный Node).
