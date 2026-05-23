-- ============================================
--     RULES v2.0
--     Парсинг описаний и проверка требований
--     Поддерживает: CS2, Dota 2, Valorant, GTA5,
--     WoW, Discord, Spotify, Minecraft
-- ============================================

local rules = {}

-- ============ ИЗВЛЕЧЕНИЕ ИНФОРМАЦИИ ИЗ ОПИСАНИЯ ============
function rules.extract_info(description, target_type)
    local info = {}
    description = string.lower(description)
    
    if target_type == "cs2" then
        info.has_prime = string.find(description, "prime") ~= nil
        info.has_vac_ban = string.find(description, "vac") ~= nil
        info.inventory_value = nil
        info.hours = nil
        
        local inv_match = string.match(description, "инвентарь?%s*%$?(%d+)")
        if inv_match then
            info.inventory_value = tonumber(inv_match)
        end
        
        local hours_match = string.match(description, "(%d+)%s*часов")
        if hours_match then
            info.hours = tonumber(hours_match)
        end
        
    elseif target_type == "dota2" then
        info.mmr = nil
        info.arcanas = {}
        info.conduct_summary = nil
        info.hours = nil
        
        local mmr_match = string.match(description, "mmr%s*(%d+)")
        if mmr_match then
            info.mmr = tonumber(mmr_match)
        end
        
        local arcana_patterns = {"rubick", "pudge", "legion", "crystal", "zeus", "techies"}
        for _, arcana in ipairs(arcana_patterns) do
            if string.find(description, arcana) then
                table.insert(info.arcanas, arcana)
            end
        end
        
        local conduct_match = string.match(description, "поведение%s*(%d+)")
        if conduct_match then
            info.conduct_summary = tonumber(conduct_match)
        end
        
        local hours_match = string.match(description, "(%d+)%s*часов")
        if hours_match then
            info.hours = tonumber(hours_match)
        end
        
    elseif target_type == "valorant" then
        info.skins = {}
        info.rank = nil
        info.level = nil
        
        local skin_patterns = {"kerambit", "reaper", "prime", "oni", "reaver", "glitchpop", "sovereign"}
        for _, skin in ipairs(skin_patterns) do
            if string.find(description, skin) then
                table.insert(info.skins, skin)
            end
        end
        
        local ranks = {"iron", "bronze", "silver", "gold", "platinum", "diamond", "ascendant", "immortal", "radiant"}
        for _, rank in ipairs(ranks) do
            if string.find(description, rank) then
                info.rank = rank
                break
            end
        end
        
        local level_match = string.match(description, "level%s*(%d+)")
        if level_match then
            info.level = tonumber(level_match)
        end
        
    elseif target_type == "gta5" then
        info.money = nil
        info.level = nil
        info.has_social_club = string.find(description, "social club") ~= nil
        info.has_email = string.find(description, "email") ~= nil
        
        local money_match = string.match(description, "(%d+[%d,]*%s*[mмбb])")
        if money_match then
            if string.find(money_match, "[mмбb]") then
                info.money = tonumber(string.match(money_match, "(%d+)")) * 1000000
            else
                info.money = tonumber(string.match(money_match, "(%d+)"))
            end
        end
        
    elseif target_type == "wow" then
        info.item_level = nil
        info.class = nil
        info.achievements = nil
        
        local ilvl_match = string.match(description, "ilvl%s*(%d+)")
        if ilvl_match then
            info.item_level = tonumber(ilvl_match)
        end
        
        local classes = {"mage", "druid", "warrior", "rogue", "priest", "warlock", "paladin", "hunter", "shaman", "death knight", "demon hunter", "evoker"}
        for _, class in ipairs(classes) do
            if string.find(description, class) then
                info.class = class
                break
            end
        end
        
        local ach_match = string.match(description, "ачивок%s*(%d+)")
        if ach_match then
            info.achievements = tonumber(ach_match)
        end
        
    elseif target_type == "discord" then
        info.has_nitro = string.find(description, "nitro") ~= nil
        info.has_email_verified = string.find(description, "email verified") ~= nil
        info.has_phone = string.find(description, "phone") ~= nil
        info.has_2fa = string.find(description, "2fa") ~= nil
        
    elseif target_type == "spotify" then
        info.premium_country = nil
        info.premium_months = nil
        info.is_family = string.find(description, "family") ~= nil
        
        local country_match = string.match(description, "(%u%u)")
        if country_match then
            info.premium_country = country_match
        end
        
        local months_match = string.match(description, "(%d+)%s*month")
        if months_match then
            info.premium_months = tonumber(months_match)
        end
        
    elseif target_type == "minecraft" then
        info.is_premium = string.find(description, "premium") ~= nil and not string.find(description, "cracked")
        info.has_cape = string.find(description, "cape") ~= nil
        info.can_change_name = string.find(description, "name change") ~= nil
        info.hypixel_level = nil
        
        local hypixel_match = string.match(description, "hypixel%s*(%d+)")
        if hypixel_match then
            info.hypixel_level = tonumber(hypixel_match)
        end
    end
    
    return info
end

-- ============ ПРОВЕРКА СООТВЕТСТВИЯ ТРЕБОВАНИЯМ ============
function rules.check_match(info, target_config, target_type)
    local matches = {}
    local missing = {}
    
    if target_type == "cs2" then
        if target_config.require_prime and info.has_prime then
            table.insert(matches, "✓ Есть PRIME статус")
        elseif target_config.require_prime then
            table.insert(missing, "✗ Нет PRIME статуса")
        end
        
        if target_config.require_no_vac and not info.has_vac_ban then
            table.insert(matches, "✓ Нет VAC бана")
        elseif target_config.require_no_vac and info.has_vac_ban then
            table.insert(missing, "✗ Есть VAC бан")
        end
        
        if target_config.min_inventory and info.inventory_value and info.inventory_value >= target_config.min_inventory then
            table.insert(matches, "✓ Инвентарь: $" .. info.inventory_value .. " (>= $" .. target_config.min_inventory .. ")")
        elseif target_config.min_inventory then
            table.insert(missing, "✗ Инвентарь: нужно >= $" .. target_config.min_inventory)
        end
        
        if target_config.min_hours and info.hours and info.hours >= target_config.min_hours then
            table.insert(matches, "✓ Часов в игре: " .. info.hours .. " (>= " .. target_config.min_hours .. ")")
        elseif target_config.min_hours then
            table.insert(missing, "✗ Часов в игре: нужно >= " .. target_config.min_hours)
        end
        
    elseif target_type == "dota2" then
        if target_config.min_mmr and info.mmr and info.mmr >= target_config.min_mmr then
            table.insert(matches, "✓ MMR: " .. info.mmr .. " (>= " .. target_config.min_mmr .. ")")
        elseif target_config.min_mmr then
            table.insert(missing, "✗ MMR: нужно >= " .. target_config.min_mmr)
        end
        
        for _, required_arcana in ipairs(target_config.required_arcanas or {}) do
            local found = false
            for _, arcana in ipairs(info.arcanas or {}) do
                if string.find(arcana, required_arcana) then
                    found = true
                    break
                end
            end
            if found then
                table.insert(matches, "✓ Аркана: " .. required_arcana)
            else
                table.insert(missing, "✗ Аркана: " .. required_arcana)
            end
        end
        
        if target_config.min_conduct and info.conduct_summary and info.conduct_summary >= target_config.min_conduct then
            table.insert(matches, "✓ Поведение: " .. info.conduct_summary .. " (>= " .. target_config.min_conduct .. ")")
        elseif target_config.min_conduct then
            table.insert(missing, "✗ Поведение: нужно >= " .. target_config.min_conduct)
        end
        
        if target_config.min_hours and info.hours and info.hours >= target_config.min_hours then
            table.insert(matches, "✓ Часов в игре: " .. info.hours .. " (>= " .. target_config.min_hours .. ")")
        elseif target_config.min_hours then
            table.insert(missing, "✗ Часов в игре: нужно >= " .. target_config.min_hours)
        end
        
    elseif target_type == "valorant" then
        for _, required_skin in ipairs(target_config.required_skins or {}) do
            local found = false
            for _, skin in ipairs(info.skins or {}) do
                if string.find(skin, required_skin) then
                    found = true
                    break
                end
            end
            if found then
                table.insert(matches, "✓ Скин: " .. required_skin)
            else
                table.insert(missing, "✗ Скин: " .. required_skin)
            end
        end
        
        if target_config.required_rank and info.rank then
            local rank_order = {"iron", "bronze", "silver", "gold", "platinum", "diamond", "ascendant", "immortal", "radiant"}
            local required_idx = nil
            local current_idx = nil
            for i, r in ipairs(rank_order) do
                if r == target_config.required_rank then required_idx = i end
                if r == info.rank then current_idx = i end
            end
            if current_idx and required_idx and current_idx >= required_idx then
                table.insert(matches, "✓ Ранг: " .. info.rank .. " (>= " .. target_config.required_rank .. ")")
            else
                table.insert(missing, "✗ Ранг: нужен " .. target_config.required_rank .. ", имеется " .. (info.rank or "неизвестно"))
            end
        end
        
        if target_config.min_level and info.level and info.level >= target_config.min_level then
            table.insert(matches, "✓ Уровень: " .. info.level .. " (>= " .. target_config.min_level .. ")")
        elseif target_config.min_level then
            table.insert(missing, "✗ Уровень: нужен >= " .. target_config.min_level)
        end
        
    elseif target_type == "gta5" then
        if target_config.required_features then
            for _, feature in ipairs(target_config.required_features) do
                local key = "has_" .. string.gsub(feature, " ", "_")
                if info[key] == true then
                    table.insert(matches, "✓ " .. feature)
                else
                    table.insert(missing, "✗ " .. feature)
                end
            end
        end
        
        if target_config.min_money and info.money and info.money >= target_config.min_money then
            table.insert(matches, "✓ Деньги: $" .. info.money .. " (>= $" .. target_config.min_money .. ")")
        elseif target_config.min_money then
            table.insert(missing, "✗ Деньги: нужно >= $" .. target_config.min_money)
        end
        
    elseif target_type == "discord" then
        if target_config.required_features then
            for _, feature in ipairs(target_config.required_features) do
                local key = "has_" .. string.gsub(feature, " ", "_")
                if info[key] == true then
                    table.insert(matches, "✓ " .. feature)
                else
                    table.insert(missing, "✗ " .. feature)
                end
            end
        end
    end
    
    local is_match = (#missing == 0)
    return is_match, matches, missing
end

return rules