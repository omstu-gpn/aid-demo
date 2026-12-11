#!/usr/bin/env bash
# One-command launcher: MySQL + Spring Boot API + React dev server.
# Usage: ./dev.sh   (or `make dev`)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
mkdir -p logs

# Load local secrets (gitignored; copy from .env.example)
if [ -f .env ]; then set -a; . ./.env; set +a; fi

# --- JDK 23 (project needs 21+; JDK 23 is verified, system default is 27) ---
JAVA_23="$(/usr/libexec/java_home -v 23 2>/dev/null || true)"
if [ -n "$JAVA_23" ]; then export JAVA_HOME="$JAVA_23"; fi

# --- MySQL connection (compose exposes 3308) ---
export DB_HOST="${DB_HOST:-127.0.0.1}"
export DB_PORT="${DB_PORT:-3308}"
export SPRING_PROFILE="${SPRING_PROFILE:-dev}"

BACKEND_PID=""
FRONTEND_PID=""
STARTED_BACKEND=0
STARTED_FRONTEND=0

port_open() { (exec 3<>"/dev/tcp/127.0.0.1/$1") >/dev/null 2>&1; }
port_busy() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }

wait_for() { # url name tries
  local url="$1" name="$2" tries="${3:-180}" i
  for ((i = 1; i <= tries; i++)); do
    if curl -s -o /dev/null --max-time 2 "$url"; then
      echo "  ✓ $name готов: $url"
      return 0
    fi
    sleep 1
  done
  echo "  ✗ $name не поднялся за ${tries}s"
  return 1
}

cleanup() {
  echo
  echo "⏹  Останавливаю…"
  if [ "$STARTED_FRONTEND" = 1 ]; then
    kill "$FRONTEND_PID" 2>/dev/null || true
    lsof -ti:4100 2>/dev/null | xargs kill -9 2>/dev/null || true
  fi
  if [ "$STARTED_BACKEND" = 1 ]; then
    kill "$BACKEND_PID" 2>/dev/null || true
    lsof -ti:8080 2>/dev/null | xargs kill -9 2>/dev/null || true
  fi
  wait 2>/dev/null || true
  echo "Готово."
}
trap 'cleanup; exit 0' INT TERM

echo "──────────────────────────────────────────────"
echo " RealWorld fullstack — запуск всего проекта"
echo "──────────────────────────────────────────────"

# 1) MySQL
if port_open 3308; then
  echo "• MySQL уже доступен на :3308"
else
  echo "• Поднимаю MySQL (docker compose)…"
  docker compose up -d realworld-mysql
  printf "• Жду MySQL"
  for ((i = 1; i <= 60; i++)); do
    if port_open 3308; then break; fi
    printf "."; sleep 1
  done
  echo " ок"
fi

# 2) Backend
if port_busy 8080; then
  echo "• :8080 уже занят — использую запущенный бэкенд"
else
  echo "• Запускаю backend (JDK ${JAVA_HOME:-current})…"
  ./mvnw -q spring-boot:run > logs/backend.log 2>&1 &
  BACKEND_PID=$!
  STARTED_BACKEND=1
  if ! wait_for "http://localhost:8080/tags" backend 180; then
    echo "--- logs/backend.log ---"; tail -n 25 logs/backend.log
    cleanup; exit 1
  fi
fi

# 3) Frontend
if port_busy 4100; then
  echo "• :4100 уже занят — использую запущенный фронтенд"
else
  if [ ! -d frontend/node_modules ]; then
    echo "• node_modules нет — выполняю npm install (один раз)…"
    ( cd frontend && npm install --no-audit --no-fund ) || { cleanup; exit 1; }
  fi
  echo "• Запускаю frontend…"
  ( cd frontend && npm start ) > logs/frontend.log 2>&1 &
  FRONTEND_PID=$!
  STARTED_FRONTEND=1
  if ! wait_for "http://localhost:4100/" frontend 180; then
    echo "--- logs/frontend.log ---"; tail -n 25 logs/frontend.log
    cleanup; exit 1
  fi
fi

echo
echo "✅ Всё запущено →  http://localhost:4100"
echo "   API         →  http://localhost:8080/tags"
echo "   Логи        →  logs/backend.log, logs/frontend.log"
echo "   Ctrl+C — остановить."
echo

if [ "$STARTED_BACKEND" = 1 ] || [ "$STARTED_FRONTEND" = 1 ]; then
  wait
else
  echo "(Оба сервера уже были запущены — нечего ожидать.)"
fi