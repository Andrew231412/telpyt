--[[
    inventory.lua — хотбар (5 слотов, внизу по центру экрана) + общие функции UI.

    Спрайт хотбара images/hotbar.png (120x32): клетки 18x18, зазор 4, отступ слева/сверху 7 —
    ровно те же клетки, что и в images/crate_ui.png.
    Рисуется в экранных координатах (камеру нужно отпустить: cam:release()).
]]
local Items = dofile('items.lua')

local Inventory = {}
Inventory.__index = Inventory

-- Геометрия клеток (должна совпадать со спрайтами)
Inventory.SCALE = 1
Inventory.CELL, Inventory.GAP, Inventory.PAD = 18, 4, 7
Inventory.SLOTS = 5
Inventory.SCREEN_W, Inventory.SCREEN_H = 480, 272

local WHITE = Color.new(255, 255, 255)
local SEL   = Color.new(255, 255, 255)

local sprite = System.isFile('images/hotbar.png') and Image.load('images/hotbar.png') or nil

function Inventory.new()
    local inv = setmetatable({}, Inventory)
    inv.slots = {}                       -- slots[1..5] = id предмета или nil
    inv.selected = 1
    inv.w = (sprite and Image.W(sprite) or 120) * Inventory.SCALE
    inv.h = (sprite and Image.H(sprite) or 32) * Inventory.SCALE
    inv.x = math.floor((Inventory.SCREEN_W - inv.w) / 2)
    inv.y = Inventory.SCREEN_H - inv.h - 4
    return inv
end

function Inventory:cycle(delta)
    self.selected = ((self.selected - 1 + delta) % Inventory.SLOTS) + 1
end

-- Первый свободный слот или nil
function Inventory:freeSlot()
    for i = 1, Inventory.SLOTS do
        if self.slots[i] == nil then return i end
    end
    return nil
end

-- Положить предмет в первый свободный слот. Возвращает номер слота или nil, если места нет
function Inventory:add(id)
    local i = self:freeSlot()
    if i then self.slots[i] = id end
    return i
end

-- Рисует иконку предмета в клетке (x, y — левый верхний угол клетки 18x18)
function Inventory.drawItem(id, x, y)
    local icon = Items.icon(id)
    if icon then
        local size = Inventory.CELL - 3
        Image.draw(icon, x + 1, y + 1, size, size, WHITE, 0, 0, 16, 16, 0, 255, Image.lUp, false, false)
    else
        screen.filledRect(x + 4, y + 4, 10, 10, Color.new(200, 80, 200))
    end
end

-- Рамка вокруг клетки
function Inventory.drawCellFrame(x, y, color)
    local c = Inventory.CELL
    screen.drawLine(x - 1, y - 1, x + c, y - 1, color)
    screen.drawLine(x + c, y - 1, x + c, y + c, color)
    screen.drawLine(x + c, y + c, x - 1, y + c, color)
    screen.drawLine(x - 1, y + c, x - 1, y - 1, color)
end

function Inventory:draw()
    if sprite then
        Image.draw(sprite, self.x, self.y, self.w, self.h, WHITE, 0, 0, Image.W(sprite), Image.H(sprite), 0, 255, Image.lUp, false, false)
    else
        screen.filledRect(self.x, self.y, self.w, self.h, Color.new(51, 51, 51))
    end
    local step = Inventory.CELL + Inventory.GAP
    for i = 1, Inventory.SLOTS do
        local id = self.slots[i]
        local sx = self.x + Inventory.PAD + (i - 1) * step
        local sy = self.y + Inventory.PAD
        if id then Inventory.drawItem(id, sx, sy) end
        if i == self.selected then Inventory.drawCellFrame(sx, sy, WHITE) end
    end
end

return Inventory
