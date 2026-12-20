-- hidutil replaces the entire list. Only round-trip known numeric pairs.
local caps, f18 = 0x700000039, 0x70000006D
local src, dst = "HIDKeyboardModifierMappingSrc", "HIDKeyboardModifierMappingDst"
local M = {}

local function read()
    local raw, ok = hs.execute("/usr/bin/hidutil property --get UserKeyMapping")
    if not ok then return nil end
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

local function update(enable)
    local current = read()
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
    local command = [[/usr/bin/hidutil property --set '{"UserKeyMapping":[%s]}']]
    local _, ok = hs.execute(command:format(table.concat(entries, ",")))
    if not ok then return false end
    local actual = read()
    if not actual or #actual ~= #wanted then return false end
    for i, pair in ipairs(actual) do
        if pair[1] ~= wanted[i][1] or pair[2] ~= wanted[i][2] then return false end
    end
    return true
end

function M.apply() return update(true) end
function M.remove() return update(false) end
return M
