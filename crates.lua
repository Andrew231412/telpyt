--[[
    crates.lua — ящики как тайлы карты + окно содержимого (5x4 клеток).

    Ящик занимает один тайл (16x16 спрайта * TILE_SCALE), твёрдый (блокирует игрока).
    Спрайт окна images/crate_ui.png (120x110): клетки 18x18, зазор 4,
    первая клетка в (7, 19).

    Управление: D-Pad — выбор клетки; X — взять/обменять с выбранным слотом хотбара; квадрат — положить из хотбара; O — закрыть.
]]
local Items = dofile('items.lua')
local Inventory = dofile('inventory.lua')

local Crates = {}
Crates.__index = Crates

Crates.TILE_SCALE = 2                   -- как и у игрока (scale = 2)
Crates.COLS, Crates.ROWS = 5, 4
Crates.GRID_X, Crates.GRID_Y = 5, 14    -- положение первой клетки внутри crate_ui.png

local WHITE  = Color.new(255, 255, 255)

local tileImg = System.isFile('images/crate.png') and Image.load('images/crate.png') or nil
local uiImg   = System.isFile('images/crate_ui.png') and Image.load('images/crate_ui.png') or nil
local UI_W = uiImg and Image.W(uiImg) or 120
local UI_H = uiImg and Image.H(uiImg) or 110
local UI_X = math.floor((Inventory.SCREEN_W - UI_W) / 2)
local UI_Y = 70                              -- хотбар ниже (y = 236), не пересекаются

Crates.TILE = 16 * Crates.TILE_SCALE

function Crates.new(list)
    local self = setmetatable({}, Crates)
    self.list = {}
    -- list: { {tx=, ty=, items={'key','file',...}}, ... }; tx, ty — координаты в тайлах
    for _, c in ipairs(list or {}) do
        local crate = {
            x = c.tx * Crates.TILE, y = c.ty * Crates.TILE,
            w = Crates.TILE, h = Crates.TILE,
            slots = {},
        }
        for i, id in ipairs(c.items or {}) do
            if i <= Crates.COLS * Crates.ROWS then crate.slots[i] = id end
        end
        self.list[#self.list + 1] = crate
    end
    self.open = nil      -- открытый ящик
    self.sel = 1         -- выбранная клетка 1..20
    self.message = nil
    self.messageTime = 0
    return self
end

-- Твёрдость для коллизий игрока: пересекается ли прямоугольник с каким-нибудь ящиком
function Crates:isBlocked(l, t, w, h)
    for i = 1, #self.list do
        local r = self.list[i]
        if l < r.x + r.w and l + w > r.x and t < r.y + r.h and t + h > r.y then
            return true
        end
    end
    return false
end

-- Ящик под точкой мира (x, y) или nil
function Crates:at(x, y)
    for i = 1, #self.list do
        local r = self.list[i]
        if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
            return r
        end
    end
    return nil
end

function Crates:openCrate(crate)
    self.open = crate
    self.sel = 1
    self.message = nil
end

function Crates:close()
    self.open = nil
end

function Crates:isOpen() return self.open ~= nil end

-- Рисует один ящик в мире (внутри cam:apply)
function Crates:drawCrate(r, highlighted)
    if tileImg then
        Image.draw(tileImg, r.x, r.y, r.w, r.h, WHITE, 0, 0, Image.W(tileImg), Image.H(tileImg), 0, 255, Image.lUp, false, false)
    else
        screen.filledRect(r.x, r.y, r.w, r.h, Color.new(139, 63, 43))
    end
end

-- Для сортировки по глубине: ящики, у которых низ <= y (рисуются до игрока) или > y (после)
function Crates:drawWorld(target, playerY, before)
    for i = 1, #self.list do
        local r = self.list[i]
        local isBefore = (r.y + r.h) <= playerY
        if isBefore == before then
            self:drawCrate(r, r == target)
        end
    end
end

-- Ввод окна. Возвращает true, если ввод обработан (окно открыто)
-- inv — хотбар игрока
function Crates:update(inv, dt)
    if self.messageTime > 0 then
        self.messageTime = self.messageTime - dt
        if self.messageTime <= 0 then self.message = nil end
    end
    if not self.open then return false end

    local col = (self.sel - 1) % Crates.COLS
    local row = math.floor((self.sel - 1) / Crates.COLS)

    if buttons.pressed(buttons.left)  and col > 0 then col = col - 1 end
    if buttons.pressed(buttons.right) and col < Crates.COLS - 1 then col = col + 1 end
    if buttons.pressed(buttons.up)    and row > 0 then row = row - 1 end
    if buttons.pressed(buttons.down)  and row < Crates.ROWS - 1 then row = row + 1 end
    self.sel = row * Crates.COLS + col + 1

    if buttons.pressed(buttons.circle) then
        self:close()
        return true
    end

    -- X: обмен выбранной клетки ящика с выбранным слотом хотбара.
    if buttons.pressed(buttons.cross) then
        local crateId = self.open.slots[self.sel]
        local hotbarId = inv.slots[inv.selected]
        if crateId then
            self.open.slots[self.sel] = hotbarId
            inv.slots[inv.selected] = crateId
        elseif hotbarId then
            self.open.slots[self.sel] = hotbarId
            inv.slots[inv.selected] = nil
        end
    end
    -- Квадрат: переложить предмет из выбранного слота хотбара в ящик.
    if buttons.pressed(buttons.square) then
        local hotbarId = inv.slots[inv.selected]
        if hotbarId then
            local crateId = self.open.slots[self.sel]
            self.open.slots[self.sel] = hotbarId
            inv.slots[inv.selected] = crateId
        end
    end
    return true
end

-- Рисует окно ящика (экранные координаты, камера отпущена)
function Crates:drawUI()
    if not self.open then return end
    if uiImg then
        Image.draw(uiImg, UI_X, UI_Y, UI_W, UI_H, WHITE, 0, 0, UI_W, UI_H, 0, 255, Image.lUp, false, false)
    else
        screen.filledRect(UI_X, UI_Y, UI_W, UI_H, Color.new(51, 51, 51))
    end

    local CELL, GAP = 15, 3
    local step = CELL + GAP
    for i = 1, Crates.COLS * Crates.ROWS do
        local col = (i - 1) % Crates.COLS
        local row = math.floor((i - 1) / Crates.COLS)
        local cx = UI_X + Crates.GRID_X + col * step
        local cy = UI_Y + Crates.GRID_Y + row * step
        local id = self.open.slots[i]
        if id then
            local icon = Items.icon(id)
            if icon then Image.draw(icon, cx + 1, cy + 1, 13, 13, WHITE, 0, 0, 16, 16, 0, 255, Image.lUp, false, false) end
        end
        if i == self.sel then
            screen.drawLine(cx - 1, cy - 1, cx + CELL, cy - 1, WHITE)
            screen.drawLine(cx + CELL, cy - 1, cx + CELL, cy + CELL, WHITE)
            screen.drawLine(cx + CELL, cy + CELL, cx - 1, cy + CELL, WHITE)
            screen.drawLine(cx - 1, cy + CELL, cx - 1, cy - 1, WHITE)
        end
    end

    -- Название выбранного предмета в шапке окна / сообщение
    local id = self.open.slots[self.sel]
    if self.message then
        LUA.print(UI_X + 8, UI_Y + 3, self.message)
    elseif id then
        LUA.print(UI_X + 8, UI_Y + 3, Items.name(id))
    end
end

return Crates
