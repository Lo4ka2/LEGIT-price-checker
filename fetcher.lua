-- ============================================
--     FETCHER v1.0
--     Реальные HTTP запросы к маркетплейсам
-- ============================================

local http = require("socket.http")
local https = require("ssl.https")
local ltn12 = require("ltn12")

local fetcher = {}

-- Заголовки как у реального браузера Chrome
local headers = {
    ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36",
    ["Accept"] = "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8",
    ["Accept-Language"] = "ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7",
    ["Accept-Encoding"] = "gzip, deflate, br",
    ["Connection"] = "keep-alive",
    ["Upgrade-Insecure-Requests"] = "1",
    ["Sec-Fetch-Dest"] = "document",
    ["Sec-Fetch-Mode"] = "navigate",
    ["Sec-Fetch-Site"] = "none",
    ["Sec-Fetch-User"] = "?1",
    ["Cache-Control"] = "max-age=0"
}

-- ============ HTTP GET ЗАПРОС ============
function fetcher.get(url, use_proxy, proxy_url)
    local response_body = {}
    
    local request_params = {
        url = url,
        method = "GET",
        headers = headers,
        sink = ltn12.sink.table(response_body),
        timeout = 15,
        redirect = true
    }
    
    if use_proxy and proxy_url then
        request_params.proxy = proxy_url
    end
    
    local success, response_code, response_headers
    
    if url:match("^https") then
        success, response_code, response_headers = https.request(request_params)
    else
        success, response_code, response_headers = http.request(request_params)
    end
    
    if response_code ~= 200 then
        return nil, "HTTP error: " .. tostring(response_code)
    end
    
    return table.concat(response_body), nil
end

-- ============ ПАРСЕР FUNPAY ============
function fetcher.parse_funpay(html)
    local items = {}
    
    -- Ищем каждый блок товара на странице
    -- Структура FunPay: <div class="tc-item" data-id="123">...</div>
    local pattern = '<div class="tc-item"[^>]*data-id="([^"]+)"[^>]*>(.-)</div>'
    
    for id, block in string.gmatch(html, pattern) do
        -- Извлекаем цену
        local price_str = string.match(block, 'class="tc-price"%s*>(%d+)%s*₽')
        local price = nil
        if price_str then
            price = tonumber(price_str)
        end
        
        -- Извлекаем название товара
        local title = string.match(block, 'class="tc-title">(.-)<')
        if title then
            title = title:gsub("</?[^>]*>", "")
            title = title:gsub("%s+", " ")
            title = title:gsub("^%s*(.-)%s*$", "%1")
        end
        
        -- Извлекаем описание товара
        local description = string.match(block, 'class="tc-desc">(.-)<') or ""
        description = description:gsub("</?[^>]*>", "")
        description = description:gsub("%s+", " ")
        description = description:gsub("^%s*(.-)%s*$", "%1")
        
        if price and title then
            table.insert(items, {
                id = id,
                title = title,
                description = description,
                price = price,
                url = "https://funpay.com/offer/" .. id
            })
        end
    end
    
    return items
end

-- ============ ПАРСЕР PLAYEROK ============
function fetcher.parse_playerok(html)
    local items = {}
    
    -- Ищем каждый блок товара на странице
    local pattern = '<div class="product-item"[^>]*data-id="([^"]+)"[^>]*>(.-)</div>'
    
    for id, block in string.gmatch(html, pattern) do
        -- Извлекаем цену
        local price_str = string.match(block, "(%d+)%s*₽")
        local price = nil
        if price_str then
            price = tonumber(price_str)
        end
        
        -- Извлекаем название товара
        local title = string.match(block, 'class="product-title">(.-)<')
        if title then
            title = title:gsub("</?[^>]*>", "")
            title = title:gsub("%s+", " ")
            title = title:gsub("^%s*(.-)%s*$", "%1")
        end
        
        -- Извлекаем описание товара
        local description = string.match(block, 'class="product-desc">(.-)<') or ""
        description = description:gsub("</?[^>]*>", "")
        description = description:gsub("%s+", " ")
        description = description:gsub("^%s*(.-)%s*$", "%1")
        
        if price and title then
            table.insert(items, {
                id = id,
                title = title,
                description = description,
                price = price,
                url = "https://playerok.com/product/" .. id
            })
        end
    end
    
    return items
end

-- ============ ОБЩАЯ ФУНКЦИЯ ДЛЯ ЗАПРОСА К ПЛАТФОРМЕ ============
function fetcher.fetch_platform(platform_name, query_url, use_proxy, proxy_url)
    print("   🌐 Выполняю запрос к " .. platform_name .. "...")
    print("   📡 URL: " .. query_url)
    
    local html, error_msg = fetcher.get(query_url, use_proxy, proxy_url)
    
    if not html then
        print("   ❌ Ошибка запроса: " .. error_msg)
        return {}
    end
    
    print("   ✅ Получен ответ (" .. string.len(html) .. " байт)")
    
    local items = {}
    
    if platform_name == "funpay" then
        items = fetcher.parse_funpay(html)
    elseif platform_name == "playerok" then
        items = fetcher.parse_playerok(html)
    else
        print("   ⚠️ Платформа " .. platform_name .. " не поддерживается")
        return {}
    end
    
    print("   📦 Найдено товаров: " .. #items)
    
    return items
end

return fetcher