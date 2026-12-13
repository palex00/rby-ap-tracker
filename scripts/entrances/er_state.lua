-- ER_LINKS[a] = b: going through a, you come out at door b.
-- Saved in a single LuaItem made at load, since PopTracker only restores into items that already exist.

-- ER_REVERSE[b]: the doors that lead to b, oldest first.
-- ER_ASSUMED[a]: a's link is only the assumed way back of another link.
ER_REVERSE = {}
ER_ASSUMED = {}

-- two exits can share a door, the seeds never have more than that
local MAX_SOURCES = 2

local function coupled()
    return ER_SETTINGS.door_shuffle ~= 5
end

local function setLink(from, to, assumed)
    ER_LINKS[from] = to
    ER_ASSUMED[from] = assumed
    ER_REVERSE[to] = ER_REVERSE[to] or {}
    table.insert(ER_REVERSE[to], from)
end

local function unlink(token)
    local to = ER_LINKS[token]
    if not to then
        return
    end
    ER_LINKS[token] = nil
    ER_ASSUMED[token] = nil
    for i, from in ipairs(ER_REVERSE[to]) do
        if from == token then
            table.remove(ER_REVERSE[to], i)
            break
        end
    end
end

-- doors that lead here, two-way partner first
function ErSources(token)
    local sources = {}
    for _, from in ipairs(ER_REVERSE[token] or {}) do
        if from == ER_LINKS[token] then
            table.insert(sources, 1, from)
        else
            table.insert(sources, from)
        end
    end
    return sources
end

function ErNavTargets(token)
    local targets = ErSources(token)
    if #targets == 0 and coupled() then
        targets[1] = ER_LINKS[token]
    end
    return targets
end

local function assumeWayBack(token, to)
    if not ER_LINKS[token] and #ErSources(to) < MAX_SOURCES then
        setLink(token, to, true)
    end
end

-- the door lost its way back, but another one may still lead here
local function refillWayBack(token)
    local sources = ErSources(token)
    if #sources == 1 then
        assumeWayBack(token, sources[1])
    end
end

local function makeRoom(token)
    local sources = ErSources(token)
    if #sources < MAX_SOURCES then
        return
    end
    local dropped = sources[1]
    if dropped == ER_LINKS[token] then
        dropped = sources[2]
    end
    unlink(dropped)
    refillWayBack(dropped)
end

local function linksChanged()
    UpdateEntranceBadges()
    ER_STATE:touch()
end

local function linkCoupled(a, b)
    local old = ER_LINKS[a]
    if old == b then
        ER_ASSUMED[a] = nil
    else
        unlink(a)
        if old and ER_LINKS[old] == a and ER_ASSUMED[old] then
            unlink(old)
            refillWayBack(old)
        end
        makeRoom(b)
        setLink(a, b)
    end
    assumeWayBack(b, a)
end

function ErLink(a, b)
    if coupled() then
        linkCoupled(a, b)
    else
        unlink(a)
        for _, from in ipairs(ErSources(b)) do
            unlink(from)
        end
        setLink(a, b)
    end
    linksChanged()
end

function ErUnlink(token)
    local to = ER_LINKS[token]
    unlink(token)
    if to and coupled() then
        if ER_LINKS[to] == token then
            unlink(to)
        end
        refillWayBack(to)
        refillWayBack(token)
    end
    linksChanged()
end

function ErClearAll()
    ER_LINKS = {}
    ER_REVERSE = {}
    ER_ASSUMED = {}
    linksChanged()
end

ErState = CustomItem:extend()

function ErState:init()
    self:createItem("Entrance Links", {"er_state", "er_linking_active"})
    self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/options/er.png")
    self.stamp = nil
    self.pending = nil
    self.rock_tunnel_seed = nil
    -- earlier slots by stamp, oldest first in slotOrder; the current slot lives in the tracker itself
    self.slots = {}
    self.slotOrder = {}
end

function ErState:canProvideCode(code)
    return code == "er_state" or code == "er_linking_active"
end

function ErState:providesCode(code)
    if code == "er_linking_active" and self.pending then
        return 1
    end
    return 0
end

-- makes PopTracker re-evaluate logic and visibility
function ErState:touch()
    self:setProperty("rev", (self:getProperty("rev") or 0) + 1)
end

function ErState:setPending(item)
    local old = self.pending
    if old == item then
        return
    end
    self.pending = item
    if old then
        old:refreshGlow()
    end
    if item then
        item:refreshGlow()
    end
    self:touch()
end

local SLOT_MEMORY = 10

function ErState:forgetSlot(stamp)
    self.slots[stamp] = nil
    for i, s in ipairs(self.slotOrder) do
        if s == stamp then
            table.remove(self.slotOrder, i)
            break
        end
    end
end

function ErState:rememberSlot(stamp, data)
    self:forgetSlot(stamp)
    self.slots[stamp] = data
    table.insert(self.slotOrder, stamp)
    while #self.slotOrder > SLOT_MEMORY do
        self.slots[table.remove(self.slotOrder, 1)] = nil
    end
end

-- saves from before ER_ASSUMED: both sides of a pair count as assumed
local function setLinks(links, assumed)
    links = links or {}
    ER_LINKS = {}
    ER_REVERSE = {}
    ER_ASSUMED = {}
    local tokens = {}
    for from in pairs(links) do
        table.insert(tokens, from)
    end
    table.sort(tokens)
    for _, from in ipairs(tokens) do
        local to = links[from]
        local guess
        if assumed then
            guess = assumed[from]
        else
            guess = links[to] == from or nil
        end
        setLink(from, to, guess)
    end
    linksChanged()
end

-- returns "first", "same" or "switched", plus the extra data stored for a switched-to slot.
-- links made before the first connect are kept; on a switch the old slot's links and extra are stored.
function ErState:adoptSeed(stamp, extra)
    local old = self.stamp
    self.stamp = stamp
    if old == nil then
        return "first"
    elseif old == stamp then
        return "same"
    end
    self:setPending(nil)
    self:rememberSlot(old, { links = ER_LINKS, assumed = ER_ASSUMED, extra = extra })
    local stored = self.slots[stamp]
    self:forgetSlot(stamp)
    setLinks(stored and stored.links, stored and stored.assumed)
    return "switched", stored and stored.extra
end

function ErState:setRockTunnelSeed(seed)
    self.rock_tunnel_seed = seed
    RefreshRockTunnel()
    self:touch()
end

function ErState:save()
    return { stamp = self.stamp, rock_tunnel_seed = self.rock_tunnel_seed, links = ER_LINKS, assumed = ER_ASSUMED, slots = self.slots, slotOrder = self.slotOrder }
end

function ErState:load(data)
    self:setPending(nil)
    self.stamp = data.stamp
    self.slots = data.slots or {}
    self.slotOrder = data.slotOrder or {}
    self:setRockTunnelSeed(data.rock_tunnel_seed)
    setLinks(data.links, data.assumed)
    -- section highlights get restored after the items, clear any left from a pending link
    ScriptHost:AddOnFrameHandler("er stale glow", function()
        ScriptHost:RemoveOnFrameHandler("er stale glow")
        for _, row in pairs(ENTRANCE_REGISTRY) do
            Tracker:FindObjectForCode(row.section).Highlight = Highlight.None
        end
    end)
    return true
end

function ErClickEntrance(item)
    local pending = ER_STATE.pending
    if pending == nil then
        StopRouting()
        ER_STATE:setPending(item)
    elseif pending == item then
        ER_STATE:setPending(nil)
    else
        ER_STATE:setPending(nil)
        ErLink(pending.token, item.token)
    end
end

local function onlyEntrance(map)
    local only = nil
    for token, item in pairs(ENTRANCE_ITEMS) do
        if mapOf(NAMED_NODES[item.node]) == map and er_shown(token) then
            if only then
                return nil
            end
            only = item
        end
    end
    return only
end

-- going through the pending door finishes the link if the new map has a single entrance
function ErMapEntered(map)
    local pending = ER_STATE.pending
    local item = pending and onlyEntrance(map)
    if item and item ~= pending then
        ErClickEntrance(item)
    end
end

ErAction = CustomItem:extend()

function ErAction:init(name, code, icon, action)
    self:createItem(name, {code})
    self.ItemInstance.Icon = ImageReference:FromPackRelativePath(icon)
    self.code = code
    self.action = action
end

function ErAction:canProvideCode(code)
    return code == self.code
end

function ErAction:onLeftClick()
    self.action()
end

local ER_CLEAR_SECONDS = 5
ErClearButton = CustomItem:extend()

function ErClearButton:init()
    self:createItem("Clear ER connections (click twice)", {"er_clear_all"})
    self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/entrances/full_reset.png")
    self.ItemInstance.IconMods = "@disabled"
    self.ItemInstance.BadgeTextColor = "#ff4040"
    self.armedAt = nil
end

function ErClearButton:canProvideCode(code)
    return code == "er_clear_all"
end

function ErClearButton:disarm()
    self.armedAt = nil
    self.ItemInstance.IconMods = "@disabled"
    self.ItemInstance.BadgeText = ""
    ScriptHost:RemoveOnFrameHandler("er clear disarm")
end

function ErClearButton:onLeftClick()
    if self.armedAt then
        self:disarm()
        ER_STATE:setPending(nil)
        ErClearAll()
        return
    end
    self.armedAt = os.time()
    self.ItemInstance.IconMods = ""
    self.ItemInstance.BadgeText = "Sure?"
    ScriptHost:AddOnFrameHandler("er clear disarm", function()
        if os.time() - self.armedAt >= ER_CLEAR_SECONDS then
            self:disarm()
        end
    end)
end

function ErClearButton:onRightClick()
    self:disarm()
end

-- er_doors stage -> door_shuffle, Full also covers Insanity and Insanity Mapped
local DOOR_SHUFFLE_BY_STAGE = { [0] = 0, 1, 2, 3, 5, 6 }

function RefreshERSettings()
    ER_SETTINGS.door_shuffle = DOOR_SHUFFLE_BY_STAGE[Tracker:FindObjectForCode("er_doors").CurrentStage]
    ER_SETTINGS.warp_tiles = Tracker:ProviderCountForCode("er_warp_tiles_on") > 0
    CreateShuffledEntrances()
    UpdateEntranceBadges()
    InvalidateCanReach()
end

function RefreshRockTunnel()
    local random = Tracker:ProviderCountForCode("opt_rock_tunnel_random") > 0
    SetRockTunnelRooms(random and ER_STATE.rock_tunnel_seed or nil)
    InvalidateCanReach()
end

ER_STATE = ErState()
ER_ABORT_ITEM = ErAction("Abort ER Linking", "er_abort", "images/entrances/abort_linking.png", function()
    ER_STATE:setPending(nil)
end)
ER_CLEAR_LINK_ITEM = ErAction("Clear this mapping", "er_clear_link", "images/entrances/abort_linking.png", function()
    local pending = ER_STATE.pending
    if pending then
        ER_STATE:setPending(nil)
        ErUnlink(pending.token)
    end
end)
ER_CLEAR_ALL_ITEM = ErClearButton()
