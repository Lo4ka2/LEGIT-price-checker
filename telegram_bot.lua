-- ============================================
--     TELEGRAM BOT SETUP
--     Автоматическое получение chat_id
-- ============================================

local https = require("ssl.https")
local ltn12 = require("ltn12")
local json = require("dkjson")

-- ============ ПОЛУЧЕНИЕ ОБНОВЛЕНИЙ ============
function get_updates(bot_token)
    local url = "https://api.telegram.org/bot" .. bot_token .. "/getUpdates"
    
    local response_body = {}
    local request_params = {
        url = url,
        method = "GET",
        sink = ltn12.sink.table(response_body),
        timeout = 10
    }
    
    local success, response_code = https.request(request_params)
    
    if response_code == 200 then
        local data = json.decode(table.concat(response_body))
        if data and data.result and #data.result > 0 then
            return data.result
        end
    end
    
    return {}
end

-- ============ НАСТРОЙКА ============
function setup_telegram()
    print("")
    print("===========================================")
    print("        НАСТРОЙКА TELEGRAM БОТА")
    print("===========================================")
    print("")
    print("1. Создай бота у @BotFather в Telegram")
    print("2. Получи токен (пример: 123456:ABCdefGHIjklmNOPqrstUVwxyz)")
    print("3. Напиши боту любое сообщение")
    print("4. Токен будет сохранён в config.json")
    print("")
    io.write("Введите токен бота: ")
    local token = io.read()
    
    if not token or token == "" then
        print("")
        print("❌ Токен не введён!")
        return nil
    end
    
    print("")
    print("📡 Проверяем токен...")
    
    local url = "https://api.telegram.org/bot" .. token .. "/getMe"
    local response_body = {}
    local request_params = {
        url = url,
        method = "GET",
        sink = ltn12.sink.table(response_body),
        timeout = 10
    }
    
    local success, response_code = https.request(request_params)
    
    if response_code ~= 200 then
        print("❌ Неверный токен или проблема с сетью!")
        return nil
    end
    
    local data = json.decode(table.concat(response_body))
    
    if not data or not data.ok then
        print("❌ Токен недействителен!")
        return nil
    end
    
    print("✅ Бот найден: @" .. (data.result.username or "unknown"))
    
    print("")
    print("📡 Получаем chat_id (напиши боту любое сообщение прямо сейчас)...")
    
    for i = 1, 10 do
        print("   Попытка " .. i .. "/10...")
        local updates = get_updates(token)
        
        if updates and #updates > 0 then
            local chat_id = updates[1].message.chat.id
            print("")
            print("✅ Найден chat_id: " .. chat_id)
            print("✅ Telegram настроен успешно!")
            return { bot_token = token, chat_id = chat_id }
        end
        
        os.execute("ping -n 2 127.0.0.1 > nul")
    end
    
    print("")
    print("❌ Не удалось получить chat_id!")
    print("   Убедись, что ты написал боту сообщение")
    return nil
end

return { setup = setup_telegram }