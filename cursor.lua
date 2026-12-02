--[[
    cursor.lua — зелёный курсор-перекрестие.

      * по умолчанию смотрит туда же, куда персонаж (идёт — курсор следует за направлением);
      * удерживая L, D-Pad меняет направление курсора БЕЗ движения персонажа
        (включая диагонали: две стрелки сразу);
      * как только персонаж снова пойдёт — курсор опять следует за его направлением.

    Курсор стоит на расстоянии DIST от центра тела игрока.
]]
local Cursor = {}
Cursor.__index = Cursor

Cursor.DIST = 24        -- расстояние от центра тела, пикс.
Cursor.SIZE = 3       -- маленький квадрат курсора
local GREEN = Color.new(0, 255, 0)

-- вектор по направлению игрока (Player.DIR: down=1, left=2, right=3, up=4)
local DIR_VEC = { {0, 1}, {-1, 0}, {1, 0}, {0, -1} }

function Cursor.new()
    local c = setmetatable({}, Cursor)
    c.dx, c.dy = 0, 1
    return c
end

-- Ручной выбор направления активен (L зажата)?
function Cursor.isAiming()
    return buttons.held(buttons.l)
end

function Cursor:update(player)
    -- При отклонённом стике курсор повторяет его направление.
    -- Как только стик отпущен, возвращается к направлению персонажа.
    local lx, ly = buttons.Lx(), buttons.Ly()
    if math.abs(lx) > player.deadzone or math.abs(ly) > player.deadzone then
        self.dx, self.dy = lx / 128, ly / 128
        return
    end

    local v = DIR_VEC[player.facing]
    self.dx, self.dy = v[1], v[2]
end

-- Позиция кончика курсора в мире
function Cursor:position(player)
    local dx, dy = self.dx, self.dy
    local len = math.sqrt(dx * dx + dy * dy)
    if len == 0 then dx, dy, len = 0, 1, 1 end
    local bodyY = player.y - player.h / 2
    return player.x + dx / len * Cursor.DIST, bodyY + dy / len * Cursor.DIST
end

-- Рисуется в мире (внутри cam:apply)
function Cursor:draw(player)
    local x, y = self:position(player)
    local size = Cursor.SIZE
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    screen.filledRect(x - math.floor(size / 2), y - math.floor(size / 2), size, size, GREEN)
end

return Cursor
