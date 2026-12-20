-- hidutil replaces the entire list. Only round-trip known numeric pairs.
local caps, f18 = 0x700000039, 0x70000006D
local src, dst = "HIDKeyboardModifierMappingSrc", "HIDKeyboardModifierMappingDst"
local M = {}

local function parseList(raw)
    if raw:match("^%s*%(null%)%s*$") then return {} end
    local rest = raw:match("^%s*%(%s*(.-)%)%s*$")
    if not rest then return nil end
    local pairs = {}
    while rest ~= "" do
        local a, x, b, y, tail = rest:match(
            "^%{%s*(%w+)%s*=%s*(%d+);%s*(%w+)%s*=%s*(%d+);%s*%}%s*(.*)$")
        if not a then return nil end
        if a == dst then a, x, b, y = b, y, a, x end
        if a ~= src or b ~= dst or not math.tointeger(x) or not math.tointeger(y) then return nil end
        table.insert(pairs, {math.tointeger(x), math.tointeger(y)})
        rest = tail == "" and "" or tail:match("^,%s*(.+)$")
        if not rest then return nil end
    end
    return pairs
end

local function same(a, b)
    if not a or not b or #a ~= #b then return false end
    for i, pair in ipairs(a) do
        if pair[1] ~= b[i][1] or pair[2] ~= b[i][2] then return false end
    end
    return true
end

local base = "/usr/bin/hidutil property"
local keyboards = base .. [[ --matching '{"PrimaryUsagePage":1,"PrimaryUsage":6}']]
local header = "^%s*RegistryID%s+Key%s+Value%s+"

local function read(command)
    local raw, ok = hs.execute(command .. " --get UserKeyMapping")
    if not ok then return nil end
    local _, pos = raw:find(header)
    if not pos then return parseList(raw), command end
    -- The unfiltered table includes non-keyboard services. Scope both reads
    -- and writes to keyboards, and never flatten different device mappings.
    if command == base then return read(keyboards) end
    local common
    while pos < #raw do
        local _, last, value = raw:find("^%x+%s+UserKeyMapping%s+(%b())%s*", pos + 1)
        if not last then return nil end
        local entries = parseList(value)
        if not entries or (common and not same(common, entries)) then return nil end
        common, pos = entries, last
    end
    return common, command
end

local function update(enable)
    local current, command = read(base)
    if not current then return false end
    local found, wanted = false, {}
    for _, pair in ipairs(current) do
        local from, to = table.unpack(pair)
        if from == caps and to == f18 then
            found = true
        elseif enable and (from == caps or from == f18 or to == f18) then
            return false
        else
            table.insert(wanted, pair)
        end
    end
    if found == enable then return true end
    if enable then table.insert(wanted, {caps, f18}) end
    local entries = {}
    for i, pair in ipairs(wanted) do
        entries[i] = string.format('{"%s":%d,"%s":%d}', src, pair[1], dst, pair[2])
    end
    local set = command .. [[ --set '{"UserKeyMapping":[%s]}']]
    local _, ok = hs.execute(set:format(table.concat(entries, ",")))
    return ok and same(read(command), wanted) or false
end

function M.apply() return update(true) end
function M.remove() return update(false) end
return M
