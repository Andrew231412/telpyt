--[[
    player.lua — управление персонажем в стиле The Escapists
    Движок: LuaPlayer YT 0.5b4 (PSP), Lua 5.1

    Что умеет:
      * вид сверху, 4 направления анимации (вниз / влево / вправо / вверх)
      * ходьба по D-Pad и по аналоговому стику, диагонали без ускорения
      * анимация из 2 кадров на каждое направление
        (в стоячем положении анимация НЕ останавливается, просто идёт медленнее)
      * коллизии через вашу функцию isBlocked (необязательно)

    Позиция персонажа (x, y) — это точка "под ногами".
    Так удобно делать сортировку по глубине и коллизии.

    Раскладка спрайт-листа (по умолчанию), кадр = frameW x frameH:
              кадр 1   кадр 2
      ряд 0:  вниз     вниз
      ряд 1:  влево    влево
      ряд 2:  вправо   вправо
      ряд 3:  вверх    вверх
]]

local Player = {}
Player.__index = Player

-- Направления
Player.DIR = { down = 1, left = 2, right = 3, up = 4 }

-- Если окажется, что в вашей сборке Image.draw ждёт в srcw/srch не размер,
-- а КООРДИНАТУ конца области (так написано в доке), поставьте true.
Player.SRC_IS_END = false

local WHITE -- создаём лениво, чтобы модуль можно было загрузить до инициализации Color

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function floor(v) return math.floor(v) end

---@param cfg table
--  x, y            стартовая позиция (точка под ногами)
--  speed           скорость, пикс/сек                       [70]
--  image           Image.load(...) со спрайт-листом          [nil -> рисуется прямоугольник]
--  frameW, frameH  размер одного кадра в листе                [16, 32]
--  scale           целый масштаб при отрисовке (пиксель-перфект) [1]
--  rows            номера рядов {down=,left=,right=,up=}     [0,1,2,3]
--  frames          кадров в анимации                         [2]
--  walkFrameTime   сек на кадр при ходьбе                    [0.15]
--  idleFrameTime   сек на кадр в покое                       [0.55]
--  hitW, hitH      размер хитбокса у ног                     [10, 6]
--  deadzone        мёртвая зона стика (0..128)               [30]
--  isBlocked       function(left, top, w, h) -> boolean      [nil]
function Player.new(cfg)
    cfg = cfg or {}
    local p = setmetatable({}, Player)

    p.x = cfg.x or 0
    p.y = cfg.y or 0
    p.speed = 120

    p.image = cfg.image
    p.frameW = cfg.frameW or 16
    p.frameH = cfg.frameH or 32
    p.scale = cfg.scale or 1                       -- целое число: 1, 2, 3 ...
    p.w, p.h = p.frameW * p.scale, p.frameH * p.scale  -- размер на экране
    p.rows = cfg.rows or { down = 0, left = 1, right = 2, up = 3 }
    p.frames = cfg.frames or 2
    p.walkFrameTime = cfg.walkFrameTime or 0.15
    p.idleFrameTime = cfg.idleFrameTime or 0.30

    p.hitW = cfg.hitW or 10
    p.hitH = cfg.hitH or 15
    p.deadzone = cfg.deadzone or 30
    p.isBlocked = cfg.isBlocked

    p.facing = Player.DIR.down
    p.moving = false
    p.frame = 0          -- 0 .. frames-1
    p.frameTimer = 0
    p.vx, p.vy = 0, 0    -- последнее направление движения (-1..1)

    return p
end

----------------------------------------------------------------
-- Ввод
----------------------------------------------------------------

-- Возвращает dx, dy в диапазоне -1..1 (длина вектора не больше 1).
-- buttons.read() нужно вызывать в главном цикле до Player:update.
function Player:readInput()
    local dx, dy = 0, 0

    if buttons.held(buttons.left)  then dx = dx - 1 end
    if buttons.held(buttons.right) then dx = dx + 1 end
    if buttons.held(buttons.up)    then dy = dy - 1 end
    if buttons.held(buttons.down)  then dy = dy + 1 end

    -- Стик работает, только если D-Pad не нажат
    if dx == 0 and dy == 0 then
        local lx, ly = buttons.Lx(), buttons.Ly()
        if math.abs(lx) > self.deadzone then dx = lx / 128 end
        if math.abs(ly) > self.deadzone then dy = ly / 128 end
    end

    -- Диагональ не должна быть быстрее прямой ходьбы
    local len = math.sqrt(dx * dx + dy * dy)
    if len > 1 then
        dx, dy = dx / len, dy / len
    end

    return dx, dy
end

----------------------------------------------------------------
-- Движение
----------------------------------------------------------------

function Player:blockedAt(x, y)
    if not self.isBlocked then return false end
    return self.isBlocked(x - self.hitW / 2, y - self.hitH, self.hitW, self.hitH)
end

-- Движение по осям раздельно — так персонаж скользит вдоль стен, а не залипает
function Player:move(dx, dy)
    local nx = self.x + dx
    if not self:blockedAt(nx, self.y) then self.x = nx end

    local ny = self.y + dy
    if not self:blockedAt(self.x, ny) then self.y = ny end
end

function Player:updateFacing(dx, dy)
    local D = Player.DIR
    local ax, ay = math.abs(dx), math.abs(dy)

    if ax > ay then
        self.facing = (dx < 0) and D.left or D.right
    elseif ay > ax then
        self.facing = (dy < 0) and D.up or D.down
    else
        -- Ровная диагональ: если уже смотрим вдоль одной из осей движения — не меняем,
        -- иначе выбираем горизонталь (как в The Escapists)
        local f = self.facing
        local keepH = (f == D.left and dx < 0) or (f == D.right and dx > 0)
        local keepV = (f == D.up and dy < 0) or (f == D.down and dy > 0)
        if not (keepH or keepV) then
            self.facing = (dx < 0) and D.left or D.right
        end
    end
end

----------------------------------------------------------------
-- Анимация
----------------------------------------------------------------

function Player:updateAnimation(dt)
    -- Таймер НЕ останавливается в покое — меняется только скорость смены кадров
    local interval = self.moving and self.walkFrameTime or self.idleFrameTime

    self.frameTimer = self.frameTimer + dt
    while self.frameTimer >= interval do
        self.frameTimer = self.frameTimer - interval
        self.frame = (self.frame + 1) % self.frames
    end
end

----------------------------------------------------------------
-- Главный update
----------------------------------------------------------------

-- dt — в секундах
-- lock = true: персонаж не ходит (окно ящика открыто / L зажата для наведения курсора),
-- анимация при этом продолжается
function Player:update(dt, lock)
    local dx, dy = 0, 0
    if not lock then dx, dy = self:readInput() end

    self.moving = (dx ~= 0 or dy ~= 0)
    self.vx, self.vy = dx, dy

    if self.moving then
        self:updateFacing(dx, dy)
        self:move(dx * self.speed * dt, dy * self.speed * dt)
    end

    self:updateAnimation(dt)
end

----------------------------------------------------------------
-- Отрисовка
----------------------------------------------------------------

local ROW_BY_DIR = { "down", "left", "right", "up" }

function Player:draw()
    local fw, fh = self.frameW, self.frameH
    local w, h = self.w, self.h
    local dx = floor(self.x - w / 2 + 0.5)
    local dy = floor(self.y - h + 0.5)

    if self.image then
        if not WHITE then WHITE = Color.new(255, 255, 255, 255) end

        local sx = self.frame * fw
        local sy = self.rows[ROW_BY_DIR[self.facing]] * fh
        local sw, sh = fw, fh
        if Player.SRC_IS_END then sw, sh = sx + fw, sy + fh end

        -- NEAREST (GU_LINEAR=false) + целый масштаб = чёткие пиксели без размытия
        Image.draw(self.image, dx, dy, w, h, WHITE, sx, sy, sw, sh, 0, 255, Image.lUp, false, false)
    else
        -- Заглушка без картинки
        screen.filledRect(dx, dy, w, h, Color.new(230, 170, 60))
    end
end

return Player
