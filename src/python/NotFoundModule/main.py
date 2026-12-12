import sys

print("[APP] Старт выполнения сервиса...")

# Контролируемая точка сбоя: библиотека не установлена
import loguru

logger = loguru.logger
logger.info("Сервис успешно запущен")
