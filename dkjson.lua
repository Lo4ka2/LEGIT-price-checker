-- dkjson.lua
-- JSON encoder/decoder for Lua
-- Version 2.5

local string = string
local math = math
local table = table
local error = error
local tonumber = tonumber
local tostring = tostring
local type = type
local setmetatable = setmetatable
local getmetatable = getmetatable
local pcall = pcall

module("dkjson")

local function escape_char(c)
    if c == '"' then return '\\"' end
    if c == '\\' then return '\\\\' end
    if c == '/' then return '\\/' end
    if c == '\b' then return '\\b' end
    if c == '\f' then return '\\f' end
    if c == '\n' then return '\\n' end
    if c == '\r' then return '\\r' end
    if c == '\t' then return '\\t' end
    return string.format("\\u%04x", string.byte(c))
end

local function encode_string(s)
    return '"' .. string.gsub(s, '[%c\\/"]', escape_char) .. '"'
end

local function encode_value(value, indent, level, buffer, key_order)
    local t = type(value)
    if t == "string" then
        buffer[#buffer + 1] = encode_string(value)
    elseif t == "number" then
        buffer[#buffer + 1] = tostring(value)
    elseif t == "boolean" then
        buffer[#buffer + 1] = value and "true" or "false"
    elseif t == "table" then
        local n = #value
        if n > 0 then
            buffer[#buffer + 1] = "["
            for i = 1, n do
                if i > 1 then buffer[#buffer + 1] = "," end
                encode_value(value[i], indent, level + 1, buffer, key_order)
            end
            buffer[#buffer + 1] = "]"
        else
            buffer[#buffer + 1] = "{"
            local first = true
            for k, v in pairs(value) do
                if not first then buffer[#buffer + 1] = "," end
                first = false
                buffer[#buffer + 1] = encode_string(k)
                buffer[#buffer + 1] = ":"
                encode_value(v, indent, level + 1, buffer, key_order)
            end
            buffer[#buffer + 1] = "}"
        end
    elseif t == "nil" then
        buffer[#buffer + 1] = "null"
    else
        error("Unsupported type: " .. t)
    end
end

function encode(value, options)
    local buffer = {}
    local indent = nil
    local key_order = nil
    if options then
        indent = options.indent
        key_order = options.key_order
    end
    encode_value(value, indent, 0, buffer, key_order)
    return table.concat(buffer)
end

local function decode_string(s, i)
    local result = {}
    local j = i + 1
    while j <= #s do
        local c = s:sub(j, j)
        if c == '"' then
            j = j + 1
            break
        elseif c == '\\' then
            j = j + 1
            c = s:sub(j, j)
            if c == '"' or c == '\\' or c == '/' then
                result[#result + 1] = c
            elseif c == 'b' then
                result[#result + 1] = '\b'
            elseif c == 'f' then
                result[#result + 1] = '\f'
            elseif c == 'n' then
                result[#result + 1] = '\n'
            elseif c == 'r' then
                result[#result + 1] = '\r'
            elseif c == 't' then
                result[#result + 1] = '\t'
            elseif c == 'u' then
                local code = s:sub(j + 1, j + 4)
                j = j + 4
                result[#result + 1] = string.char(tonumber(code, 16))
            end
            j = j + 1
        else
            result[#result + 1] = c
            j = j + 1
        end
    end
    return table.concat(result), j
end

local function decode_value(s, i)
    i = i or 1
    while i <= #s and s:sub(i, i):match("%s") do i = i + 1 end
    local c = s:sub(i, i)
    if c == '"' then
        local str, new_i = decode_string(s, i)
        return str, new_i
    elseif c == '{' then
        local result = {}
        local new_i = i + 1
        while new_i <= #s do
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            if s:sub(new_i, new_i) == '}' then
                new_i = new_i + 1
                break
            end
            local key, next_i = decode_value(s, new_i)
            new_i = next_i
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            if s:sub(new_i, new_i) ~= ':' then
                error("Expected ':'")
            end
            new_i = new_i + 1
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            local value, next_i = decode_value(s, new_i)
            new_i = next_i
            result[key] = value
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            if s:sub(new_i, new_i) == '}' then
                new_i = new_i + 1
                break
            elseif s:sub(new_i, new_i) == ',' then
                new_i = new_i + 1
            else
                error("Expected ',' or '}'")
            end
        end
        return result, new_i
    elseif c == '[' then
        local result = {}
        local new_i = i + 1
        local idx = 1
        while new_i <= #s do
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            if s:sub(new_i, new_i) == ']' then
                new_i = new_i + 1
                break
            end
            local value, next_i = decode_value(s, new_i)
            new_i = next_i
            result[idx] = value
            idx = idx + 1
            while new_i <= #s and s:sub(new_i, new_i):match("%s") do new_i = new_i + 1 end
            if s:sub(new_i, new_i) == ']' then
                new_i = new_i + 1
                break
            elseif s:sub(new_i, new_i) == ',' then
                new_i = new_i + 1
            else
                error("Expected ',' or ']'")
            end
        end
        return result, new_i
    elseif c == 't' then
        if s:sub(i, i + 3) == 'true' then
            return true, i + 4
        end
        error("Expected 'true'")
    elseif c == 'f' then
        if s:sub(i, i + 4) == 'false' then
            return false, i + 5
        end
        error("Expected 'false'")
    elseif c == 'n' then
        if s:sub(i, i + 3) == 'null' then
            return nil, i + 4
        end
        error("Expected 'null'")
    elseif c == '-' or (c >= '0' and c <= '9') then
        local j = i
        while j <= #s and (s:sub(j, j):match('[%d%.eE+-]')) do j = j + 1 end
        local num = tonumber(s:sub(i, j - 1))
        if num == nil then
            error("Invalid number")
        end
        return num, j
    end
    error("Unexpected character: " .. c)
end

function decode(s)
    local value, i = decode_value(s, 1)
    while i <= #s and s:sub(i, i):match("%s") do i = i + 1 end
    if i <= #s then
        error("Trailing garbage")
    end
    return value
end

return _M