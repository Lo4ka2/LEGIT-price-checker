-- ============================================
--     PRICE CHECKER SETUP v2.0
--     Интерактивная настройка + Telegram
--     Работает с dkjson (без установки cjson)
-- ============================================

os.execute("chcp 65001 > nul")

local ltn12 = require("ltn12")
local json = require("dkjson")

function sleep(seconds)
    local start = os.time()
    while os.time() - start < seconds do end
end

function clear_screen()
    os.execute("cls")
end

-- ============ ЗАГРУЗКА / СОХРАНЕНИЕ ============
function load_config()
    local file = io.open("config.json", "r")
    if file then
        local content = file:read("*all")
        file:close()
        local data = json.decode(content)
        if data then
            return data
        end
    end
    
    -- Дефолтная конфигурация
    return {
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
        targets = {
            cs2 = {
                enabled = true,
                min_price = 500,
                max_price = 5000,
                require_prime = true,
                require_no_vac = true,
                min_inventory = 20,
                min_hours = 500
            },
            dota2 = {
                enabled = true,
                min_price = 500,
                max_price = 10000,
                min_mmr = 5000,
                required_arcanas = {},
                min_conduct = 9000,
                min_hours = 500
            },
            valorant = {
                enabled = true,
                min_price = 500,
                max_price = 3000,
                required_skins = {"kerambit"},
                required_rank = "gold",
                min_level = 20
            },
            gta5 = {
                enabled = true,
                min_price = 800,
                max_price = 4000,
                required_features = {"social club", "email access"},
                min_money = 5000000
            },
            wow = {
                enabled = true,
                min_price = 1000,
                max_price = 10000,
                min_item_level = 450,
                min_achievements = 5000
            },
            discord = {
                enabled = true,
                min_price = 200,
                max_price = 1500,
                required_features = {"nitro", "email verified"}
            },
            spotify = {
                enabled = true,
                min_price = 100,
                max_price = 800,
                premium_country = {"US", "UK"},
                min_premium_months = 6
            },
            minecraft = {
                enabled = true,
                min_price = 300,
                max_price = 2500,
                license_type = "premium",
                min_hypixel_level = 50
            }
        }
    }
end

function save_config(config)
    local file = io.open("config.json", "w")
    if file then
        local str = json.encode(config, { indent = true })
        file:write(str)
        file:close()
        return true
    end
    return false
end

-- ============ ОБЩИЕ НАСТРОЙКИ ============
function setup_common(config)
    clear_screen()
    print("===========================================")
    print("           ОБЩИЕ НАСТРОЙКИ")
    print("===========================================")
    print("")
    print("1. Максимальная цена: " .. config.max_price .. " RUB")
    print("2. Интервал проверок: " .. config.check_interval .. " сек")
    print("3. Отклонение от средней: " .. config.price_deviation .. "% (чем ниже, тем строже)")
    print("4. Использовать прокси: " .. (config.use_proxy and "Да" or "Нет"))
    if config.use_proxy then
        print("   Прокси: " .. config.proxy_url)
    end
    print("")
    print("0. Назад")
    print("")
    io.write("Выберите параметр (0-4): ")
    local choice = io.read()
    
    if choice == "1" then
        io.write("Введите новую максимальную цену: ")
        local val = tonumber(io.read())
        if val and val > 0 then config.max_price = val end
    elseif choice == "2" then
        io.write("Введите интервал (секунд, минимум 10): ")
        local val = tonumber(io.read())
        if val and val >= 10 then config.check_interval = val end
    elseif choice == "3" then
        io.write("Введите отклонение (50-90%): ")
        local val = tonumber(io.read())
        if val and val >= 50 and val <= 90 then config.price_deviation = val end
    elseif choice == "4" then
        config.use_proxy = not config.use_proxy
        if config.use_proxy then
            io.write("Введите URL прокси (пример: http://user:pass@ip:port): ")
            config.proxy_url = io.read()
        end
    end
    return config
end

-- ============ НАСТРОЙКА ПЛАТФОРМ ============
function setup_platforms(config)
    while true do
        clear_screen()
        print("===========================================")
        print("           ВЫБОР ПЛАТФОРМ")
        print("===========================================")
        print("")
        
        local i = 1
        local platform_list = {}
        for platform, enabled in pairs(config.platforms) do
            local status = enabled and "[✓]" or "[ ]"
            print(string.format("   %s %d. %s", status, i, platform))
            platform_list[i] = platform
            i = i + 1
        end
        
        print("")
        print("0. Назад")
        print("")
        io.write("Введите номер платформы для включения/выключения: ")
        local choice = tonumber(io.read())
        
        if choice == 0 then
            break
        elseif choice and platform_list[choice] then
            local platform = platform_list[choice]
            config.platforms[platform] = not config.platforms[platform]
            local state = config.platforms[platform] and "включена" or "выключена"
            print("")
            print("✅ " .. platform .. " " .. state)
            sleep(1)
        end
    end
    return config
end

-- ============ НАСТРОЙКА TELEGRAM ============
function setup_telegram(config)
    while true do
        clear_screen()
        print("===========================================")
        print("          НАСТРОЙКА TELEGRAM")
        print("===========================================")
        print("")
        
        if not config.telegram then
            config.telegram = { enabled = false, bot_token = "", chat_id = "" }
        end
        
        local status = config.telegram.enabled and "✓ ВКЛЮЧЕНЫ" or "✗ ВЫКЛЮЧЕНЫ"
        print("1. Включить/Выключить уведомления: " .. status)
        print("2. Ввести токен бота: " .. (config.telegram.bot_token ~= "" and "✓ задан" or "✗ не задан"))
        print("3. Ввести chat_id: " .. (config.telegram.chat_id ~= "" and "✓ задан" or "✗ не задан"))
        print("4. Получить chat_id автоматически")
        print("")
        print("0. Назад")
        print("")
        io.write("Выберите действие: ")
        local choice = io.read()
        
        if choice == "1" then
            config.telegram.enabled = not config.telegram.enabled
            print("")
            print("✅ Telegram уведомления " .. (config.telegram.enabled and "включены" or "выключены"))
            sleep(1.5)
            
        elseif choice == "2" then
            io.write("Введите токен бота (получите у @BotFather): ")
            local token = io.read()
            if token and token ~= "" then
                config.telegram.bot_token = token
                print("")
                print("✅ Токен сохранён!")
            end
            sleep(1.5)
            
        elseif choice == "3" then
            io.write("Введите ваш chat_id: ")
            local chat_id = io.read()
            if chat_id and chat_id ~= "" then
                config.telegram.chat_id = chat_id
                print("")
                print("✅ Chat ID сохранён!")
            end
            sleep(1.5)
            
        elseif choice == "4" then
            print("")
            print("📡 Отправляю запрос к Telegram API...")
            if config.telegram.bot_token == "" then
                print("❌ Сначала введите токен бота (пункт 2)!")
                sleep(2)
            else
                local https = require("ssl.https")
                local url = "https://api.telegram.org/bot" .. config.telegram.bot_token .. "/getUpdates"
                local response_body = {}
                
                local success, code = https.request({
                    url = url,
                    method = "GET",
                    sink = ltn12.sink.table(response_body),
                    timeout = 10
                })
                
                if code == 200 then
                    local data = json.decode(table.concat(response_body))
                    if data and data.result and #data.result > 0 then
                        local chat_id = data.result[1].message.chat.id
                        config.telegram.chat_id = tostring(chat_id)
                        print("")
                        print("✅ Найден chat_id: " .. chat_id)
                        print("✅ Сохранён в конфиг!")
                    else
                        print("")
                        print("❌ Не найдено сообщений. Напишите боту любое сообщение и попробуйте снова.")
                    end
                else
                    print("")
                    print("❌ Ошибка подключения к Telegram API. Проверьте токен.")
                end
            end
            sleep(3)
        end
    end
    return config
end

-- ============ НАСТРОЙКА ИГР ============
function setup_game_requirements(config, game)
    local target = config.targets[game]
    if not target then return config end
    
    while true do
        clear_screen()
        print("===========================================")
        print("        НАСТРОЙКА: " .. string.upper(game))
        print("===========================================")
        print("")
        print("1. Включить/Выключить: " .. (target.enabled and "ВКЛ" or "ВЫКЛ"))
        print("2. Минимальная цена: " .. (target.min_price or 0) .. " RUB")
        print("3. Максимальная цена: " .. (target.max_price or "∞") .. " RUB")
        
        if game == "cs2" then
            print("4. Требовать PRIME статус: " .. (target.require_prime and "Да" or "Нет"))
            print("5. Требовать отсутствие VAC бана: " .. (target.require_no_vac and "Да" or "Нет"))
            print("6. Мин. стоимость инвентаря ($): " .. (target.min_inventory or "не задано"))
            print("7. Мин. часов в игре: " .. (target.min_hours or "не задано"))
        elseif game == "dota2" then
            print("4. Мин. MMR: " .. (target.min_mmr or "не задано"))
            print("5. Мин. поведение: " .. (target.min_conduct or "не задано"))
            print("6. Мин. часов в игре: " .. (target.min_hours or "не задано"))
            print("7. Требуемые арканы: " .. table.concat(target.required_arcanas or {}, ", "))
        elseif game == "valorant" then
            print("4. Требуемые скины: " .. table.concat(target.required_skins or {}, ", "))
            print("5. Требуемый ранг: " .. (target.required_rank or "не задан"))
            print("6. Мин. уровень: " .. (target.min_level or "не задан"))
        elseif game == "gta5" then
            print("4. Требуемые функции: " .. table.concat(target.required_features or {}, ", "))
            print("5. Мин. денег: $" .. (target.min_money or "не задано"))
        elseif game == "wow" then
            print("4. Мин. ilvl: " .. (target.min_item_level or "не задан"))
            print("5. Мин. ачивок: " .. (target.min_achievements or "не задано"))
        elseif game == "discord" then
            print("4. Требуемые функции: " .. table.concat(target.required_features or {}, ", "))
        elseif game == "spotify" then
            print("4. Страны премиум: " .. table.concat(target.premium_country or {}, ", "))
            print("5. Мин. месяцев премиум: " .. (target.min_premium_months or "не задано"))
        elseif game == "minecraft" then
            print("4. Тип лицензии: " .. (target.license_type or "не задан"))
            print("5. Мин. Hypixel уровень: " .. (target.min_hypixel_level or "не задан"))
        end
        
        print("")
        print("0. Назад")
        print("")
        io.write("Выберите параметр (0-7): ")
        local choice = io.read()
        
        if choice == "0" then
            break
        elseif choice == "1" then
            target.enabled = not target.enabled
        elseif choice == "2" then
            io.write("Введите минимальную цену: ")
            local val = tonumber(io.read())
            if val then target.min_price = val end
        elseif choice == "3" then
            io.write("Введите максимальную цену: ")
            local val = tonumber(io.read())
            if val then target.max_price = val end
        elseif choice == "4" and game == "cs2" then
            target.require_prime = not target.require_prime
        elseif choice == "5" and game == "cs2" then
            target.require_no_vac = not target.require_no_vac
        elseif choice == "6" and game == "cs2" then
            io.write("Введите минимальную стоимость инвентаря ($): ")
            local val = tonumber(io.read())
            if val then target.min_inventory = val end
        elseif choice == "7" and game == "cs2" then
            io.write("Введите минимальное количество часов: ")
            local val = tonumber(io.read())
            if val then target.min_hours = val end
        elseif choice == "4" and game == "dota2" then
            io.write("Введите минимальный MMR: ")
            local val = tonumber(io.read())
            if val then target.min_mmr = val end
        elseif choice == "5" and game == "dota2" then
            io.write("Введите минимальный показатель поведения (0-10000): ")
            local val = tonumber(io.read())
            if val then target.min_conduct = val end
        elseif choice == "6" and game == "dota2" then
            io.write("Введите минимальное количество часов: ")
            local val = tonumber(io.read())
            if val then target.min_hours = val end
        elseif choice == "7" and game == "dota2" then
            io.write("Введите арканы через запятую (например: rubick, pudge): ")
            local input = io.read()
            target.required_arcanas = {}
            for arcana in string.gmatch(input, "[^,]+") do
                table.insert(target.required_arcanas, string.lower(string.gsub(arcana, "^%s*(.-)%s*$", "%1")))
            end
        elseif choice == "4" and game == "valorant" then
            io.write("Введите скины через запятую (например: kerambit, reaver): ")
            local input = io.read()
            target.required_skins = {}
            for skin in string.gmatch(input, "[^,]+") do
                table.insert(target.required_skins, string.lower(string.gsub(skin, "^%s*(.-)%s*$", "%1")))
            end
        elseif choice == "5" and game == "valorant" then
            io.write("Введите требуемый ранг (iron/bronze/silver/gold/platinum/diamond/ascendant/immortal/radiant): ")
            target.required_rank = io.read()
        elseif choice == "6" and game == "valorant" then
            io.write("Введите минимальный уровень: ")
            local val = tonumber(io.read())
            if val then target.min_level = val end
        end
    end
    return config
end

-- ============ ВЫБОР ИГРЫ ДЛЯ НАСТРОЙКИ ============
function setup_targets(config)
    local games = {"cs2", "dota2", "valorant", "gta5", "wow", "discord", "spotify", "minecraft"}
    
    while true do
        clear_screen()
        print("===========================================")
        print("           НАСТРОЙКА ИГР")
        print("===========================================")
        print("")
        
        for i, game in ipairs(games) do
            local enabled = config.targets[game] and config.targets[game].enabled and "[✓]" or "[ ]"
            print(string.format("   %s %d. %s", enabled, i, string.upper(game)))
        end
        
        print("")
        print("0. Назад")
        print("")
        io.write("Выберите игру для настройки: ")
        local choice = tonumber(io.read())
        
        if choice == 0 then
            break
        elseif choice and games[choice] then
            config = setup_game_requirements(config, games[choice])
        end
    end
    return config
end

-- ============ ПОКАЗАТЬ КОНФИГУРАЦИЮ ============
function show_config(config)
    clear_screen()
    print("===========================================")
    print("         ТЕКУЩАЯ КОНФИГУРАЦИЯ")
    print("===========================================")
    print("")
    
    local config_copy = {}
    for k, v in pairs(config) do
        if k ~= "telegram" then
            config_copy[k] = v
        else
            config_copy[k] = {
                enabled = v.enabled,
                bot_token = v.bot_token ~= "" and "***" or "",
                chat_id = v.chat_id ~= "" and "***" or ""
            }
        end
    end
    
    print(json.encode(config_copy, { indent = true }))
    print("")
    io.write("Нажмите Enter для продолжения...")
    io.read()
end

-- ============ ГЛАВНОЕ МЕНЮ НАСТРОЙКИ ============
function setup_menu()
    local config = load_config()
    
    while true do
        clear_screen()
        print("===========================================")
        print("     PRICE CHECKER - НАСТРОЙКА v2.0")
        print("===========================================")
        print("")
        print("1. Общие настройки (цена, интервал, прокси)")
        print("2. Выбор платформ (FunPay, Playerok...)")
        print("3. Настройка игр (требования к аккаунтам)")
        print("4. Настройка Telegram уведомлений")
        print("5. Показать текущую конфигурацию")
        print("6. Сбросить настройки по умолчанию")
        print("")
        print("0. Сохранить и выйти")
        print("")
        io.write("Выберите действие: ")
        local choice = io.read()
        
        if choice == "1" then
            config = setup_common(config)
        elseif choice == "2" then
            config = setup_platforms(config)
        elseif choice == "3" then
            config = setup_targets(config)
        elseif choice == "4" then
            config = setup_telegram(config)
        elseif choice == "5" then
            show_config(config)
        elseif choice == "6" then
            print("")
            print("⚠️ Сброс настроек! Все изменения будут потеряны.")
            io.write("Вы уверены? (y/n): ")
            local confirm = io.read()
            if confirm == "y" then
                os.remove("config.json")
                config = load_config()
                print("")
                print("✅ Настройки сброшены!")
                sleep(1.5)
            end
        elseif choice == "0" then
            if save_config(config) then
                print("")
                print("✅ Настройки сохранены в config.json")
            else
                print("")
                print("❌ Ошибка сохранения!")
            end
            print("Нажмите Enter для выхода...")
            io.read()
            os.exit(0)
        end
    end
end

-- ЗАПУСК
setup_menu()