-- Randomize Rock Tunnel: works out which ladders and checks share a room, from slot_data's rock_tunnel_seed.
-- Port of the apworld's rock_tunnel.py. Every random call has to happen in the same order as there.

-- ladder/exit region or check -> the room it is in
ROCK_TUNNEL_ROOMS = {}

local VANILLA_ROOMS = {
    ["Rock Tunnel 1F-NE"] = {
        "Rock Tunnel 1F-NE 1", "Rock Tunnel 1F-NE 2",
        "Rock Tunnel 1F - PokeManiac",
    },
    ["Rock Tunnel 1F-NW"] = {
        "Rock Tunnel 1F-NW 1", "Rock Tunnel 1F-NW 2",
        "Rock Tunnel 1F - Hiker 1", "Rock Tunnel 1F - Hiker 2", "Rock Tunnel 1F - Hiker 3",
    },
    ["Rock Tunnel 1F-S"] = {
        "Rock Tunnel 1F-S 1", "Rock Tunnel 1F-S 2",
        "Rock Tunnel 1F - Jr. Trainer F 1", "Rock Tunnel 1F - Jr. Trainer F 2", "Rock Tunnel 1F - Jr. Trainer F 3",
    },
    ["Rock Tunnel B1F-E"] = {
        "Rock Tunnel B1F-E 1", "Rock Tunnel B1F-E 2",
        "Rock Tunnel B1F - PokeManiac 1", "Rock Tunnel B1F - PokeManiac 2", "Rock Tunnel B1F - Jr. Trainer F 1",
        "Rock Tunnel B1F - Hiker 1", "Rock Tunnel B1F - Hiker 2", "Rock Tunnel B1F - Southwest Item",
    },
    ["Rock Tunnel B1F-W"] = {
        "Rock Tunnel B1F-W 1", "Rock Tunnel B1F-W 2",
        "Rock Tunnel B1F - PokeManiac 3", "Rock Tunnel B1F - Jr. Trainer F 2", "Rock Tunnel B1F - Hiker 3",
        "Rock Tunnel B1F - North Item", "Rock Tunnel B1F - Northwest Item", "Rock Tunnel B1F - West Item",
    },
}

local ROOM_NAMES_1F = { "Rock Tunnel 1F-NE", "Rock Tunnel 1F-S", "Rock Tunnel 1F-NW" }
local ROOM_NAMES_B1F = { "Rock Tunnel B1F-W", "Rock Tunnel B1F-E" }

local LAYOUT_1F = {
    { 20, 22, 32, 34, 20, 25, 22, 32, 34, 20, 25, 25, 25, 22, 20, 25, 22, 2, 2, 2 },
    { 24, 26, 40, 1, 24, 25, 26, 62, 1, 28, 29, 29, 29, 30, 28, 29, 30, 1, 40, 2 },
    { 28, 30, 1, 1, 28, 29, 30, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 23 },
    { 23, 1, 1, 1, 1, 1, 23, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 31 },
    { 31, 1, 1, 1, 1, 1, 31, 32, 34, 2, 1, 1, 2, 32, 34, 32, 34, 1, 1, 23 },
    { 23, 1, 1, 23, 1, 1, 23, 1, 40, 23, 1, 1, 1, 1, 1, 1, 1, 1, 1, 31 },
    { 31, 1, 1, 31, 1, 1, 31, 1, 1, 31, 1, 1, 1, 1, 1, 1, 1, 1, 1, 23 },
    { 23, 1, 1, 23, 1, 1, 1, 1, 1, 2, 32, 34, 32, 34, 32, 34, 32, 34, 2, 31 },
    { 31, 1, 1, 31, 1, 1, 1, 1, 1, 1, 1, 23, 1, 1, 1, 23, 1, 1, 40, 23 },
    { 23, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 31, 1, 1, 1, 31, 1, 1, 1, 31 },
    { 31, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 23, 1, 1, 1, 23, 1, 1, 1, 23 },
    { 23, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 31, 1, 1, 1, 31, 1, 1, 1, 31 },
    { 31, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 23, 1, 1, 1, 23 },
    { 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 31, 1, 1, 1, 31 },
    { 20, 21, 21, 21, 22, 42, 1, 1, 1, 1, 20, 21, 22, 1, 1, 1, 1, 1, 1, 23 },
    { 24, 25, 25, 25, 26, 1, 1, 1, 1, 1, 24, 25, 26, 1, 1, 1, 1, 1, 1, 31 },
    { 24, 25, 25, 25, 26, 1, 1, 62, 1, 1, 24, 25, 26, 20, 21, 21, 21, 21, 21, 22 },
    { 28, 29, 29, 29, 30, 78, 81, 82, 77, 78, 28, 29, 30, 28, 29, 29, 29, 29, 29, 30 },
}

local LAYOUT_B1F = {
    { 23, 2, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34 },
    { 31, 62, 1, 23, 1, 1, 23, 1, 1, 1, 1, 1, 23, 62, 1, 1, 1, 1, 1, 2 },
    { 23, 1, 1, 31, 1, 1, 31, 1, 1, 1, 1, 1, 31, 1, 1, 1, 1, 1, 1, 23 },
    { 31, 1, 1, 23, 1, 1, 23, 1, 1, 23, 1, 1, 23, 1, 1, 23, 23, 1, 1, 31 },
    { 23, 1, 1, 31, 1, 1, 31, 1, 1, 31, 2, 2, 31, 1, 1, 31, 31, 1, 1, 23 },
    { 31, 1, 1, 1, 1, 1, 23, 1, 1, 1, 1, 62, 23, 1, 1, 1, 1, 1, 1, 31 },
    { 23, 1, 1, 1, 1, 1, 31, 1, 1, 1, 1, 1, 31, 1, 1, 1, 1, 1, 1, 23 },
    { 31, 1, 1, 23, 1, 1, 1, 1, 1, 23, 32, 34, 32, 34, 32, 34, 1, 1, 1, 31 },
    { 23, 1, 1, 31, 1, 1, 1, 1, 1, 31, 1, 1, 1, 1, 1, 1, 1, 1, 1, 23 },
    { 31, 1, 1, 23, 1, 1, 2, 1, 1, 23, 1, 1, 1, 1, 1, 1, 1, 1, 1, 31 },
    { 23, 1, 1, 31, 1, 1, 2, 1, 1, 31, 1, 1, 1, 32, 34, 32, 34, 32, 34, 23 },
    { 31, 2, 2, 2, 1, 1, 32, 34, 32, 34, 1, 1, 1, 23, 1, 1, 1, 1, 1, 31 },
    { 23, 1, 1, 1, 1, 1, 23, 1, 1, 1, 1, 1, 1, 31, 1, 1, 62, 1, 1, 23 },
    { 31, 1, 1, 1, 1, 1, 31, 1, 1, 1, 1, 1, 1, 23, 1, 1, 1, 1, 1, 31 },
    { 23, 32, 34, 32, 34, 32, 34, 1, 1, 32, 34, 32, 34, 31, 1, 1, 1, 1, 1, 23 },
    { 31, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 31 },
    { 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 23 },
    { 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 32, 34, 2, 31 },
}

-- x, y, name
local WARPS_1F = {
    { 7, 1, "Rock Tunnel 1F-NE 1" },
    { 7, 16, "Rock Tunnel 1F-S 1" },
    { 2, 1, "Rock Tunnel 1F-NW 1" },
    { 8, 5, "Rock Tunnel 1F-NW 2" },
    { 18, 1, "Rock Tunnel 1F-NE 2" },
    { 18, 8, "Rock Tunnel 1F-S 2" },
}

local OBJECTS_1F = {
    { 3, 2, "Rock Tunnel 1F - Hiker 1" },
    { 2, 8, "Rock Tunnel 1F - Hiker 2" },
    { 8, 7, "Rock Tunnel 1F - Hiker 3" },
    { 11, 4, "Rock Tunnel 1F - PokeManiac" },
    { 18, 10, "Rock Tunnel 1F - Jr. Trainer F 1" },
    { 11, 12, "Rock Tunnel 1F - Jr. Trainer F 2" },
    { 16, 12, "Rock Tunnel 1F - Jr. Trainer F 3" },
}

local WARPS_B1F = {
    { 11, 5, "Rock Tunnel B1F-W 1" },
    { 1, 1, "Rock Tunnel B1F-W 2" },
    { 13, 1, "Rock Tunnel B1F-E 2" },
    { 16, 12, "Rock Tunnel B1F-E 1" },
}

local OBJECTS_B1F = {
    { 5, 6, "Rock Tunnel B1F - Jr. Trainer F 2" },
    { 3, 5, "Rock Tunnel B1F - Hiker 3" },
    { 1, 2, "Rock Tunnel B1F - PokeManiac 3" },
    { 10, 10, "Rock Tunnel B1F - PokeManiac 2" },
    { 15, 5, "Rock Tunnel B1F - Hiker 2" },
    { 7, 14, "Rock Tunnel B1F - Jr. Trainer F 1" },
    { 16, 2, "Rock Tunnel B1F - Hiker 1" },
    { 13, 15, "Rock Tunnel B1F - PokeManiac 1" },
    { 1, 15, "Rock Tunnel B1F - Southwest Item" },
    { 1, 12, "Rock Tunnel B1F - West Item" },
    { 1, 10, "Rock Tunnel B1F - Northwest Item" },
    { 11, 1, "Rock Tunnel B1F - North Item" },
}

-- Python's random.Random (MT19937), seeded with an int
local Random = {}
Random.__index = Random

function Random.new(seed)
    local key = {}
    repeat
        key[#key + 1] = seed & 0xffffffff
        seed = seed >> 32
    until seed == 0

    local mt = { [0] = 19650218 }
    for i = 1, 623 do
        mt[i] = (1812433253 * (mt[i - 1] ~ (mt[i - 1] >> 30)) + i) & 0xffffffff
    end
    local i, j = 1, 0
    for _ = 1, 624 do
        mt[i] = ((mt[i] ~ ((mt[i - 1] ~ (mt[i - 1] >> 30)) * 1664525)) + key[j + 1] + j) & 0xffffffff
        i, j = i + 1, (j + 1) % #key
        if i >= 624 then
            mt[0] = mt[623]
            i = 1
        end
    end
    for _ = 1, 623 do
        mt[i] = ((mt[i] ~ ((mt[i - 1] ~ (mt[i - 1] >> 30)) * 1566083941)) - i) & 0xffffffff
        i = i + 1
        if i >= 624 then
            mt[0] = mt[623]
            i = 1
        end
    end
    mt[0] = 0x80000000
    return setmetatable({ mt = mt, index = 624 }, Random)
end

function Random:next32()
    local mt = self.mt
    if self.index >= 624 then
        for k = 0, 623 do
            local y = (mt[k] & 0x80000000) | (mt[(k + 1) % 624] & 0x7fffffff)
            mt[k] = mt[(k + 397) % 624] ~ (y >> 1) ~ ((y & 1) * 0x9908b0df)
        end
        self.index = 0
    end
    local y = mt[self.index]
    self.index = self.index + 1
    y = y ~ (y >> 11)
    y = y ~ ((y << 7) & 0x9d2c5680)
    y = y ~ ((y << 15) & 0xefc60000)
    return y ~ (y >> 18)
end

function Random:below(n)
    local bits = 0
    while n >> bits > 0 do
        bits = bits + 1
    end
    local r
    repeat
        r = self:next32() >> (32 - bits)
    until r < n
    return r
end

function Random:randint(a, b)
    return a + self:below(b - a + 1)
end

function Random:choice(list)
    return list[self:below(#list) + 1]
end

function Random:sample(list, k)
    local pool = { table.unpack(list) }
    local result = {}
    for i = 1, k do
        local j = self:below(#list - i + 1) + 1
        result[i] = pool[j]
        pool[j] = pool[#list - i + 1]
    end
    return result
end

-- round(random.triangular(0, 3, 0))
function Random:triangular3()
    local a, b = self:next32() >> 5, self:next32() >> 6
    local u = (a * 67108864 + b) / 9007199254740992
    return math.floor(3 - 3 * math.sqrt(1 - u) + 0.5)
end

local function contains(list, value)
    for _, v in ipairs(list) do
        if v == value then
            return true
        end
    end
    return false
end

-- 0-based [y][x], like the Python lists
local function copyMap(layout)
    local map = {}
    for y, row in ipairs(layout) do
        map[y - 1] = {}
        for x, block in ipairs(row) do
            map[y - 1][x - 1] = block
        end
    end
    return map
end

local function generate(seed)
    local random = Random.new(seed)
    local function randint(a, b) return random:randint(a, b) end
    local function choice(...) return random:choice({ ... }) end

    local map1f, mapb1f = copyMap(LAYOUT_1F), copyMap(LAYOUT_B1F)
    local map = map1f

    local function floor(x, y) map[y][x] = 1 end
    local function single(x, y) map[y][x] = 2 end
    local function wide(x, y)
        map[y][x] = 32
        map[y][x + 1] = 34
    end
    local function tall(x, y)
        map[y][x] = 23
        map[y + 1][x] = 31
    end

    -- 0 = top left, 1 = middle, 2 = top right, 3 = bottom right
    local entrance = choice(0, 1, 2)
    local exits = {}
    for _, c in ipairs({ 0, 1, 3 }) do
        if c ~= (entrance == 2 and 1 or entrance) then
            exits[#exits + 1] = c
        end
    end
    local exit = random:choice(exits)
    local remaining = {}
    for c = 0, 3 do
        if c ~= entrance and c ~= exit then
            remaining[#remaining + 1] = c
        end
    end
    local function left(a, b) return remaining[1] == a and remaining[2] == b end

    if entrance == 0 then
        floor(6, 3)
        floor(6, 4)
        tall(randint(8, 10), 2)
        wide(4, randint(5, 7))
        wide(1, choice(5, 6, 7, 9))
    elseif entrance == 1 then
        if left(0, 2) or randint(0, 1) > 0 then
            tall(randint(8, 10), 2)
            floor(7, 4)
            floor(8, 4)
        else
            tall(randint(11, 12), 5)
            floor(9, 5)
            floor(9, 6)
        end
    else
        floor(16, 2)
        floor(16, 3)
        if left(1, 3) then
            wide(17, 4)
        else
            tall(randint(11, 17), choice(2, 5))
        end
    end

    if exit == 0 then
        for _, r in ipairs(random:sample({ 0, 1, 2 }, 2)) do
            floor(1 + r * 2, 11)
            floor(2 + r * 2, 11)
        end
    elseif exit == 1 or (exit == 3 and entrance == 0) then
        for _, x in ipairs(random:sample({ 1, 3, 5, 7 }, randint(1, 2))) do
            floor(x, 11)
            floor(x + 1, 11)
        end
    end
    if exit ~= 3 then
        tall(choice(9, 10, 12), 12)
    end

    if remaining[1] == 1 then
        floor(9, 5)
        floor(9, 6)
    end
    if left(0, 2) then
        if randint(0, 1) > 0 then
            tall(9, 4)
            floor(9, 6)
            floor(9, 7)
        else
            floor(10, 7)
            floor(11, 7)
        end
    end
    if left(1, 2) then
        floor(16, 2)
        floor(16, 3)
        tall(randint(11, 17), choice(2, 5))
    end
    if left(1, 3) or left(2, 3) then
        local r = random:triangular3()
        floor(12 + r * 2, 7)
        if r < 3 then
            floor(13 + r * 2, 7)
        end
    end
    if left(1, 3) then
        wide(10, choice(3, 5))
    end
    if not left(0, 1) and exit ~= 1 then
        wide(7, 6)
    end
    if entrance ~= 0 then
        if randint(0, 1) > 0 then
            wide(4, randint(4, 7))
        else
            wide(1, choice(5, 6, 7, 9))
        end
    end

    map = mapb1f

    -- 0 = top right, 1 = middle, 2 = bottom right, 3 = top left
    local c
    if contains(remaining, 3) then
        c = choice(entrance, exit)
    else
        c = random:choice(remaining)
    end

    if c == 0 or c == 1 then
        if randint(0, 2) > 0 then
            tall(choice(2, 4), 5)
            local r = choice(1, 3, 7, 9, 11)
            floor(r < 11 and 3 or randint(1, 2), r)
            floor(r < 11 and 3 or randint(1, 2), r + 1)
        end
        if randint(0, 2) > 0 then
            tall(randint(6, 7), 7)
            local r = choice(1, 3, 5, 9)
            floor(6, r)
            floor(6, r + 1)
        end
        if randint(0, 2) > 0 then
            wide(7, 15)
            local r = randint(0, 4)
            if r == 0 then
                floor(9, 14)
                floor(10, 14)
            elseif r == 1 then
                floor(11, 14)
                floor(12, 14)
            elseif r == 2 then
                floor(13, 13)
                floor(13, 14)
            elseif r == 3 then
                floor(13, 11)
                floor(13, 12)
            else
                floor(13, 10)
                floor(14, 10)
            end
        end
    end
    if c == 0 then
        tall(randint(9, 10), 5)
        if randint(0, 1) > 0 then
            floor(10, 7)
            floor(11, 7)
            tall(randint(map[10][13] == 1 and 14 or 12, 16), 8)
        else
            floor(12, 5)
            floor(12, 6)
            wide(13, randint(4, 5))
            wide(17, randint(3, 5))
        end
        local r = choice(1, 3)
        floor(12, r)
        floor(12, r + 1)
        if map[4][12] + map[5][12] == 2 then
            wide(11, 4)
        end
    elseif c == 2 then
        local r = randint(0, 6)
        if r == 0 then
            floor(12, 1)
            floor(12, 2)
        elseif r == 1 then
            floor(12, 3)
            floor(12, 4)
        elseif r == 2 then
            floor(12, 5)
            floor(12, 6)
        elseif r == 3 then
            floor(10, 7)
            floor(11, 7)
        elseif r == 4 then
            floor(9, 7)
            floor(9, 8)
        elseif r == 5 then
            floor(9, 9)
            floor(9, 10)
        else
            floor(8, 11)
            floor(9, 11)
        end
        if r < 2 or (r <= 3 and randint(0, 1) > 0) then
            wide(7, randint(6, 7))
        elseif r == 2 or r == 3 then
            tall(randint(9, 10), 5)
        else
            tall(randint(6, 7), 7)
        end

        r = randint(r, 6)
        if r == 0 then
            wide(13, randint(2, 5))
            tall(randint(14, 15), 1)
            if map[1][14] ~= 1 and map[2][13] ~= 1 then
                single(13, 2)
            end
        elseif r == 1 then
            if randint(0, 1) > 0 then
                tall(16, 5)
                tall(choice(14, 15, 17), 1)
            else
                wide(16, randint(6, 8))
                single(18, 7)
            end
        elseif r == 2 then
            tall(randint(12, 16), 8)
        elseif r == 3 then
            wide(10, 9)
            single(12, 9)
        elseif r == 4 then
            wide(10, randint(11, 12))
            single(12, randint(11, 12))
        elseif r == 5 then
            tall(randint(8, 10), 12)
        else
            wide(7, 15)
        end

        r = randint(r, 6)
        if r == 6 then
            if randint(0, 1) > 0 then
                floor(1, 14)
                floor(2, 14)
            else
                floor(3, 14)
                floor(4, 14)
            end
        elseif r == 5 then
            if randint(0, 1) > 0 then
                floor(6, 12)
                floor(6, 13)
            else
                floor(5, 14)
                floor(6, 14)
            end
        elseif r == 4 then
            if randint(0, 1) > 0 then
                floor(6, 11)
                floor(7, 11)
            else
                floor(8, 11)
                if map[12][10] == 32 then
                    single(9, 11)
                else
                    floor(9, 11)
                end
            end
            if map[8][6] == 31 or map[8][7] == 31 then
                floor(6, 10)
                wide(7, 9)
            end
        elseif r == 3 then
            floor(9, 9)
            floor(9, 10)
        else
            single(9, 7)
            floor(9, 8)
        end
    end

    -- the apworld also drops in lone rocks from here on, but those can never close a path
    return map1f, mapb1f
end

local WALKABLE = { [1] = true, [40] = true, [62] = true } -- floor and ladders

local function assignRooms(map, warps, objects, names)
    local at = {}
    for _, list in ipairs({ warps, objects }) do
        for _, spot in ipairs(list) do
            at[spot[2] * 100 + spot[1]] = spot[3]
        end
    end
    local next_room = 1
    for _, warp in ipairs(warps) do
        if not ROCK_TUNNEL_ROOMS[warp[3]] then
            local room = names[next_room]
            next_room = next_room + 1
            local seen = {}
            local stack = { { warp[1], warp[2] } }
            while #stack > 0 do
                local x, y = table.unpack(table.remove(stack))
                local key = y * 100 + x
                if not seen[key] and map[y] and WALKABLE[map[y][x]] then
                    seen[key] = true
                    if at[key] then
                        ROCK_TUNNEL_ROOMS[at[key]] = room
                    end
                    for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
                        stack[#stack + 1] = { x + d[1], y + d[2] }
                    end
                end
            end
        end
    end
end

function SetRockTunnelRooms(seed)
    ROCK_TUNNEL_ROOMS = {}
    if seed then
        local map1f, mapb1f = generate(seed)
        assignRooms(map1f, WARPS_1F, OBJECTS_1F, ROOM_NAMES_1F)
        assignRooms(mapb1f, WARPS_B1F, OBJECTS_B1F, ROOM_NAMES_B1F)
        return
    end
    for room, contents in pairs(VANILLA_ROOMS) do
        for _, name in ipairs(contents) do
            ROCK_TUNNEL_ROOMS[name] = room
        end
    end
end

-- access rule for the checks inside, e.g. "^$RockTunnelCheck|Rock Tunnel 1F - Hiker 1"
function RockTunnelCheck(name)
    return CanReach(ROCK_TUNNEL_ROOMS[name])
end

SetRockTunnelRooms()
