--[[
    camera.lua — камера с мёртвой зоной в центре экрана (LuaPlayer YT, Lua 5.1)

      * персонаж идёт внутри прямоугольника — камера стоит;
      * персонаж дошёл до края — камера плавно едет за ним;
      * персонаж остановился — камера плавно возвращается в его центр.

    (x, y) — центр камеры в мире.
]]

local Camera = {}
Camera.__index = Camera

-- cfg: x, y (старт — ставьте позицию цели, тогда камера сразу по центру),
--      zoneW, zoneH (рамка, 100x60), smooth (следование, 5),
--      recenter (возврат в центр, 3), invert (если мир едет не в ту сторону)
function Camera.new(cfg)
    local c = setmetatable({}, Camera)
    c.x, c.y = cfg.x or 0, cfg.y or 0
    c.zoneW, c.zoneH = 30, 30
    c.smooth = cfg.smooth or 5
    c.recenter = cfg.recenter or 3
    c.sign = cfg.invert and -1 or 1
    return c
end

-- tx, ty — цель в мире, dt — секунды, moving — идёт ли цель
function Camera:update(tx, ty, dt, moving)
    local gx, gy, s = tx, ty, self.recenter   -- по умолчанию: вернуться к цели

    if moving then
        s = self.smooth
        local hw, hh = self.zoneW / 2, self.zoneH / 2
        gx, gy = self.x, self.y
        if tx < self.x - hw then gx = tx + hw elseif tx > self.x + hw then gx = tx - hw end
        if ty < self.y - hh then gy = ty + hh elseif ty > self.y + hh then gy = ty - hh end
    end

    local k = 1 - math.exp(-s * dt)           -- не зависит от FPS
    self.x = self.x + (gx - self.x) * k
    self.y = self.y + (gy - self.y) * k
end

-- Рисуем мир между apply() и release()
function Camera:apply()
    local l = math.floor(self.x - 240 + 0.5)
    local t = math.floor(self.y - 136 + 0.5)
    screen.setCamera(true, l * self.sign, t * self.sign)
end

function Camera:release()
    screen.setCamera(false)
end

return Camera
