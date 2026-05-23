-- ============================================
--     PRICE CHECKER v6.0 by Lo4ka2
--     Реальный парсинг FunPay/Playerok + Telegram
--     Работает с dkjson (без установки cjson)
-- ============================================

os.execute("chcp 65001 > nul")

-- Подключаем dkjson (чистый Lua, не требует компиляции)
local json = require("dkjson")
local rules = require("rules")
local fetcher = require("fetcher")
local notifier = require("notifier")

-- ============ ФУНКЦИИ ОЖИДАНИЯ И ОЧИСТКИ ============
function sleep(seconds)
    local start = os.time()
    while os.time() - start < seconds do end
end

function clear_screen()
    os.execute("cls")
end

-- ============ ЗАГРУЗКА / СОХРАНЕНИЕ JSON (dkjson версия) ============
function load_json(filename, default_value)
    local file = io.open(filename, "r")
    if file then
        local content = file:read("*all")
        file:close()
        local data = json.decode(content)
        if data then
            return data
        end
    end
    return default_value
end

function save_json(filename, data)
    local file = io.open(filename, "w")
    if file then
        local str = json.encode(data, { indent = true })
        file:write(str)
        file:close()
        return true
    end
    return false
end

-- ============ ЗАГРУЗКА КОНФИГУРАЦИИ ============
local config = load_json("config.json", {
    max_price = 5000,
    check_interval = 60,
    price_deviation = 70,
    use_proxy = false,
    proxy_url = "",
    platforms = {
        funpay = true,
        playerok = true,
        lolz = false,
        avito = false
    },
    telegram = {
        enabled = false,
        bot_token = "",
        chat_id = ""
    },
    targets = {}
})

local market_data = load_json("market_data.json", { avg_prices = {} })

-- ============ СОХРАНЕНИЕ НАЙДЕННЫХ СДЕЛОК ============
function save_found(target_type, platform, title, price, url, info, matches, avg_price)
    local file = io.open("found_items.txt", "a")
    if not file then
        print("❌ Не могу открыть found_items.txt для записи")
        return false
    end
    
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    local text = string.format([[
===========================================
[%s] 🔥 НАЙДЕНА ВЫГОДНАЯ СДЕЛКА!
===========================================
Время: %s
Платформа: %s
Тип: %s
Название: %s
Цена: %d RUB
Рыночная цена: %d RUB
Экономия: %d RUB
Ссылка: %s

✅ Что внутри соответствует требованиям:
%s

===========================================

]], target_type:upper(), timestamp, platform, target_type, title, price, avg_price, avg_price - price, url,
       table.concat(matches or {}, "\n"))
    file:write(text)
    file:close()
    
    -- Отправляем уведомление в Telegram, если включено
    if config.telegram and config.telegram.enabled and config.telegram.bot_token ~= "" and config.telegram.chat_id ~= "" then
        local deal = {
            game = target_type,
            price = price,
            avg_price = avg_price,
            title = title,
            platform = platform,
            matches = matches,
            url = url
        }
        local msg = notifier.format_found_message(deal)
        notifier.send_message(config.telegram.bot_token, config.telegram.chat_id, msg)
    end
    
    return true
end

-- ============ АНАЛИЗ ОДНОГО ТОВАРА ============
function analyze_item(target_type, target_config, item, platform, avg_price)
    -- Извлекаем информацию из описания
    local info = rules.extract_info(item.description, target_type)
    
    -- Проверяем соответствие требованиям
    local is_match, matches, missing = rules.check_match(info, target_config, target_type)
    
    -- Проверяем цену
    local threshold_price = avg_price * (config.price_deviation / 100)
    local is_price_good = (item.price <= config.max_price) and (item.price <= threshold_price)
    
    -- Выводим информацию в консоль
    print("")
    print("   📦 Название: " .. item.title)
    print("   💰 Цена: " .. item.price .. " RUB")
    print("   📊 Средняя рынка: " .. math.floor(avg_price) .. " RUB")
    
    if is_price_good then
        print("   🔥 Экономия: " .. math.floor(avg_price - item.price) .. " RUB!")
    end
    
    -- Выводим то, что нашлось внутри аккаунта
    print("")
    print("   🎯 Что внутри аккаунта:")
    for key, value in pairs(info) do
        if type(value) == "table" then
            if #value > 0 then
                print("      - " .. key .. ": " .. table.concat(value, ", "))
            end
        else
            print("      - " .. key .. ": " .. tostring(value))
        end
    end
    
    -- Выводим соответствие требованиям
    print("")
    print("   ✅ Соответствие требованиям:")
    if matches and #matches > 0 then
        for _, match in ipairs(matches) do
            print("      " .. match)
        end
    else
        print("      (нет совпадений)")
    end
    
    if missing and #missing > 0 then
        print("")
        print("   ❌ Не соответствует:")
        for _, miss in ipairs(missing) do
            print("      " .. miss)
        end
    end
    
    -- Если всё совпало и цена хорошая — сохраняем
    if is_match and is_price_good then
        print("")
        print("   🔔🔔🔔 ИДЕАЛЬНАЯ СДЕЛКА! 🔔🔔🔔")
        print("   🎮 " .. target_type:upper() .. " | " .. item.title)
        print("   💎 Цена: " .. item.price .. " RUB (рынок: " .. math.floor(avg_price) .. " RUB)")
        print("   🔗 Ссылка: " .. item.url)
        save_found(target_type, platform, item.title, item.price, item.url, info, matches, avg_price)
        return true
    elseif is_match then
        print("")
        print("   ✓ Аккаунт соответствует требованиям, но цена не самая низкая")
    elseif is_price_good then
        print("")
        print("   ⚠️ Цена хорошая, но аккаунт не полностью соответствует требованиям")
    else
        print("")
        print("   ○ Обычное предложение")
    end
    
    return false
end

-- ============ ОБНОВЛЕНИЕ РЫНОЧНОЙ ЦЕНЫ ============
function update_market_price(target_type, price)
    if not market_data.avg_prices[target_type] then
        market_data.avg_prices[target_type] = {}
    end
    
    local prices = market_data.avg_prices[target_type]
    table.insert(prices, price)
    
    while #prices > 50 do
        table.remove(prices, 1)
    end
    
    local sum = 0
    for _, p in ipairs(prices) do
        sum = sum + p
    end
    local avg = sum / #prices
    market_data.avg_prices[target_type] = avg
    
    save_json("market_data.json", market_data)
    return avg
end

-- ============ ГЛАВНЫЙ ЦИКЛ СКАНА ============
function run_checker()
    local cycle = 0
    local total_found = 0
    
    while true do
        cycle = cycle + 1
        clear_screen()
        print("===========================================")
        print("ЦИКЛ #" .. cycle .. " | " .. os.date("%Y-%m-%d %H:%M:%S"))
        print("===========================================")
        
        local active_platforms = {}
        for platform, enabled in pairs(config.platforms) do
            if enabled then
                table.insert(active_platforms, platform)
            end
        end
        
        if #active_platforms == 0 then
            print("")
            print("⚠️ Нет активных платформ!")
            print("   Запусти setup.bat и включи хотя бы одну платформу")
            break
        end
        
        local cycle_found = 0
        local game_list = {"cs2", "dota2", "valorant", "gta5", "wow", "discord", "spotify", "minecraft"}
        
        for _, target_type in ipairs(game_list) do
            local target_config = config.targets[target_type]
            if target_config and target_config.enabled then
                print("")
                print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
                print("🎯 Ищем: " .. string.upper(target_type))
                print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
                
                for _, platform in ipairs(active_platforms) do
                    print("")
                    print("🛒 Платформа: " .. string.upper(platform))
                    
                    local search_url = ""
                    if platform == "funpay" then
                        search_url = "https://funpay.com/accounts/?q=" .. target_type
                    elseif platform == "playerok" then
                        search_url = "https://playerok.com/market/" .. target_type
                    else
                        search_url = "https://" .. platform .. ".com/search?q=" .. target_type
                    end
                    
                    local items = fetcher.fetch_platform(platform, search_url)
                    
                    for _, item in ipairs(items) do
                        local current_avg = market_data.avg_prices[target_type]
                        if not current_avg then
                            current_avg = item.price
                        end
                        
                        local is_found = analyze_item(target_type, target_config, item, platform, current_avg)
                        if is_found then
                            cycle_found = cycle_found + 1
                            total_found = total_found + 1
                        end
                        
                        update_market_price(target_type, item.price)
                        sleep(1)
                    end
                end
            end
        end
        
        print("")
        print("===========================================")
        print("📊 ИТОГИ ЦИКЛА #" .. cycle)
        print("   Найдено выгодных сделок: " .. cycle_found)
        print("   Всего с начала работы: " .. total_found)
        print("===========================================")
        
        print("")
        print("⏳ Ожидание " .. config.check_interval .. " секунд перед следующим циклом...")
        print("   (медленно, чтобы не забанили)")
        sleep(config.check_interval)
    end
end

-- ============ ПОКАЗАТЬ ТЕКУЩИЕ НАСТРОЙКИ ============
function show_settings()
    clear_screen()
    print("===========================================")
    print("           ТЕКУЩИЕ НАСТРОЙКИ")
    print("===========================================")
    print("")
    print("💰 Максимальная цена: " .. config.max_price .. " RUB")
    print("📉 Отклонение от средней: " .. config.price_deviation .. "%")
    print("⏱️ Интервал проверок: " .. config.check_interval .. " сек")
    print("🛡️ Использовать прокси: " .. (config.use_proxy and "Да" or "Нет"))
    if config.use_proxy then
        print("   Прокси: " .. config.proxy_url)
    end
    print("")
    print("🌐 Telegram уведомления: " .. (config.telegram.enabled and "✅ Включены" or "❌ Выключены"))
    if config.telegram.enabled then
        print("   Токен бота: " .. (config.telegram.bot_token ~= "" and "✅ задан" or "❌ не задан"))
        print("   Chat ID: " .. (config.telegram.chat_id ~= "" and "✅ задан" or "❌ не задан"))
    end
    print("")
    print("🌐 Активные платформы:")
    for platform, enabled in pairs(config.platforms) do
        if enabled then
            print("   - " .. platform)
        end
    end
    print("")
    print("🎮 Активные игры:")
    for target, cfg in pairs(config.targets) do
        if cfg and cfg.enabled then
            print("   - " .. target)
        end
    end
    print("")
    print("📊 Рыночные данные (средние цены):")
    for target, avg in pairs(market_data.avg_prices) do
        if type(avg) == "number" then
            print("   - " .. target .. ": " .. math.floor(avg) .. " RUB")
        end
    end
    print("")
    print("💾 Файлы данных:")
    print("   - config.json (настройки)")
    print("   - market_data.json (аналитика рынка)")
    print("   - found_items.txt (найденные сделки)")
    print("")
    io.write("Нажмите Enter для продолжения...")
    io.read()
end

-- ============ ОЧИСТКА ИСТОРИИ ============
function clear_history()
    local file = io.open("found_items.txt", "w")
    if file then
        file:write("-- Price Checker v6.0 История найденных сделок --\n")
        file:write("-- Создано: " .. os.date("%Y-%m-%d %H:%M:%S") .. " --\n\n")
        file:close()
        print("")
        print("✅ История очищена!")
    else
        print("")
        print("❌ Ошибка очистки истории!")
    end
    sleep(1.5)
end

-- ============ ГЛАВНОЕ МЕНЮ ============
function show_menu()
    clear_screen()
    print("===========================================")
    print("     PRICE CHECKER v6.0 by Lo4ka2")
    print("     Реальный парсинг | Telegram уведомления")
    print("===========================================")
    print("")
    print("   [1] 🔍 Запустить сканирование")
    print("   [2] ⚙️  Показать текущие настройки")
    print("   [3] 🗑️  Очистить историю (found_items.txt)")
    print("   [4] 📊 Показать рыночную аналитику")
    print("   [0] 🚪 Выход")
    print("")
    io.write("Выберите действие: ")
    local choice = io.read()
    return choice
end

-- ============ ПОКАЗАТЬ АНАЛИТИКУ ============
function show_analytics()
    clear_screen()
    print("===========================================")
    print("           РЫНОЧНАЯ АНАЛИТИКА")
    print("===========================================")
    print("")
    
    local has_data = false
    for target, avg in pairs(market_data.avg_prices) do
        if type(avg) == "number" then
            has_data = true
            print("📈 " .. string.upper(target))
            print("   Средняя цена: " .. math.floor(avg) .. " RUB")
            print("")
        end
    end
    
    if not has_data then
        print("📊 Данных пока нет.")
        print("   Запусти сканирование (пункт 1), чтобы собрать информацию о рынке.")
        print("")
    end
    
    io.write("Нажмите Enter для продолжения...")
    io.read()
end

-- ============ ЗАПУСК ПРОГРАММЫ ============
function main()
    clear_history()
    
    while true do
        local choice = show_menu()
        
        if choice == "1" or choice == "1." then
            run_checker()
        elseif choice == "2" or choice == "2." then
            show_settings()
        elseif choice == "3" or choice == "3." then
            clear_history()
        elseif choice == "4" or choice == "4." then
            show_analytics()
        elseif choice == "0" or choice == "0." then
            print("")
            print("👋 До свидания!")
            print("Найденные сделки сохранены в found_items.txt")
            os.exit(0)
        else
            print("")
            print("❌ Неверный выбор! Пожалуйста, выбери 0-4")
            sleep(1)
        end
    end
end

-- Запускаем программу
main()