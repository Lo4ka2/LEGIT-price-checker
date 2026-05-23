-- ============================================
--     NOTIFIER v1.0
--     Отправка уведомлений в Telegram
-- ============================================

local https = require("ssl.https")
local ltn12 = require("ltn12")
local json = require("dkjson")

local notifier = {}

-- ============ ОТПРАВКА СООБЩЕНИЯ ============
function notifier.send_message(bot_token, chat_id, message)
    if not bot_token or bot_token == "" then
        return false, "Токен бота не задан"
    end
    
    if not chat_id or chat_id == "" then
        return false, "Chat ID не задан"
    end
    
    local url = "https://api.telegram.org/bot" .. bot_token .. "/sendMessage"
    
    local post_data = json.encode({
        chat_id = chat_id,
        text = message,
        parse_mode = "HTML",
        disable_web_page_preview = true
    })
    
    local response_body = {}
    local request_params = {
        url = url,
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json",
            ["Content-Length"] = tostring(#post_data)
        },
        source = ltn12.source.string(post_data),
        sink = ltn12.sink.table(response_body),
        timeout = 15
    }
    
    local success, response_code = https.request(request_params)
    
    if response_code ~= 200 then
        return false, "HTTP ошибка: " .. tostring(response_code)
    end
    
    return true, "OK"
end

-- ============ ФОРМАТИРОВАНИЕ СООБЩЕНИЯ О СДЕЛКЕ ============
function notifier.format_found_message(deal)
    local message = string.format([[
🔥🔥🔥 <b>ВЫГОДНАЯ СДЕЛКА НАЙДЕНА!</b> 🔥🔥🔥

🎮 <b>Игра:</b> %s
💰 <b>Цена:</b> %d RUB
📊 <b>Рынок:</b> %d RUB
📉 <b>Экономия:</b> %d RUB

📦 <b>Товар:</b> %s
🛒 <b>Платформа:</b> %s

✅ <b>Что внутри:</b>
%s

🔗 <b>Ссылка:</b> %s

⚡ Действуй быстро, пока не разобрали!
]], 
        string.upper(deal.game),
        deal.price,
        deal.avg_price,
        deal.avg_price - deal.price,
        deal.title,
        string.upper(deal.platform),
        table.concat(deal.matches or {}, "\n"),
        deal.url
    )
    
    return message
end

-- ============ ФОРМАТИРОВАНИЕ ОТЧЁТА ============
function notifier.format_report(cycle, total_found, deals)
    local message = string.format([[
📊 <b>ОТЧЁТ О СКАНИРОВАНИИ</b>

🔄 <b>Цикл:</b> #%d
⏰ <b>Время:</b> %s
🎯 <b>Найдено сделок:</b> %d

]], cycle, os.date("%Y-%m-%d %H:%M:%S"), total_found)
    
    for i, deal in ipairs(deals) do
        message = message .. string.format([

<b>%d. %s</b>
   💰 %d RUB | 📉 Экономия %d RUB
   🔗 %s
]], i, string.upper(deal.game), deal.price, deal.avg_price - deal.price, deal.url)
    end
    
    return message
end

return notifier