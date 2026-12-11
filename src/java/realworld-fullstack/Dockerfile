# ---------- Stage 1: build the React frontend ----------
FROM node:20-alpine AS frontend
WORKDIR /app

COPY frontend/package.json frontend/package-lock.json ./
COPY frontend/patches ./patches
RUN npm install --no-audit --no-fund

COPY frontend/ ./
RUN npm run build

# ---------- Stage 2: build the Spring Boot jar with the SPA embedded ----------
FROM maven:3.9-eclipse-temurin-21 AS backend
WORKDIR /app

COPY pom.xml ./
COPY src ./src
# Compiled SPA -> Spring Boot static resources
COPY --from=frontend /app/build ./src/main/resources/static

# Frontend already built in stage 1, so skip the npm step inside Maven.
RUN mvn -B -DskipTests -Dskip.frontend.build=true package

# ---------- Stage 3: runtime ----------
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# bash is required by wait-for-it.sh
RUN apk add --no-cache bash

COPY wait-for-it.sh /wait-for-it.sh
RUN chmod +x /wait-for-it.sh

COPY --from=backend /app/target/realworld-0.0.1-SNAPSHOT.jar /app/realworld.jar

EXPOSE 8080
CMD ["java", "-jar", "/app/realworld.jar"]