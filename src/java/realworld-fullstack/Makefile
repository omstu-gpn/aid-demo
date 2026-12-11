SHELL := /bin/bash

# Load local secrets from .env (gitignored; copy from .env.example).
-include .env
export TOKEN_SECRET DB_USER DB_PASSWORD MYSQL_ROOT_PASSWORD

# --- Environment -----------------------------------------------------------
# Project needs JDK 21+. This Mac's default is 27; prefer 23 (verified).
JAVA_23 := $(shell /usr/libexec/java_home -v 23 2>/dev/null)
JAVA_ANY := $(shell /usr/libexec/java_home 2>/dev/null)
export JAVA_HOME := $(if $(JAVA_23),$(JAVA_23),$(JAVA_ANY))

# MySQL from docker-compose is exposed on host port 3308.
DB_HOST ?= 127.0.0.1
DB_PORT ?= 3308
export DB_HOST
export DB_PORT

MVN := ./mvnw

# --- Targets ---------------------------------------------------------------
.PHONY: help dev db backend frontend build bundle up down logs

help:
	@echo "RealWorld fullstack — команды:"
	@echo "  make dev       ✅ одной командой: MySQL + backend + frontend (:4100)"
	@echo "  make db        поднять MySQL (docker, :3308)"
	@echo "  make backend   запустить Spring Boot API (:8080)"
	@echo "  make frontend  запустить React dev-сервер (:4100, прокси на :8080)"
	@echo "  make build     собрать только бэкенд (jar без SPA)"
	@echo "  make bundle    собрать единый jar (API + SPA)"
	@echo "  make up        docker compose: MySQL + приложение (:8080); сначала make bundle"
	@echo "  make down      остановить docker compose"
	@echo ""
	@echo "Просто запустить всё: make dev  (Ctrl+C — остановить)."

dev:
	@bash ./dev.sh

db:
	docker compose up -d realworld-mysql

backend:
	@if [ -z "$(JAVA_23)" ]; then echo "WARN: JDK 23 не найден, использую $(JAVA_HOME)"; fi
	$(MVN) spring-boot:run

frontend:
	cd frontend && npm start

build:
	$(MVN) -DskipTests package

bundle:
	$(MVN) -DskipTests -Pbundled package

up:
	docker compose up --build

down:
	docker compose down

logs:
	docker compose logs -f
