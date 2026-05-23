# 🔥 Price Checker v6.0

Умный чекер цен для игровых аккаунтов с Telegram уведомлениями.

## 🚀 Быстрый старт

### 1. Установи ZeroBrane Studio
Скачай бесплатно: [https://studio.zerobrane.com/](https://studio.zerobrane.com/)

### 2. Открой проект
- Запусти ZeroBrane → **Project → Open** → выбери папку с проектом
- Открой `main.lua`

### 3. Настрой
- Открой `setup.lua` → нажми **F5**
- Настрой платформы (FunPay, Playerok), игры и Telegram

### 4. Запусти
- Открой `main.lua` → нажми **F5**

## 🎮 Поддерживаемые игры

| Игра | Что проверяет |
|------|---------------|
| CS2 | PRIME статус, VAC бан, инвентарь, часы |
| Dota 2 | MMR, арканы, поведение, часы |
| Valorant | Скины, ранг, уровень |
| GTA 5 | Social club, почта, деньги |
| WoW | ilvl, класс, ачивки |
| Discord | Nitro, верификация, 2FA |
| Spotify | Страна премиум, месяцы, семейный план |
| Minecraft | Лицензия, Hypixel уровень, кейп |

## 📁 Структура проекта

- `main.lua` — главный движок сканирования
- `setup.lua` — интерактивная настройка
- `rules.lua` — правила парсинга
- `fetcher.lua` — HTTP запросы к FunPay/Playerok
- `notifier.lua` — Telegram уведомления
- `telegram_bot.lua` — настройка бота

## 📝 Лицензия

MIT