--[[
    main.lua — игровая сцена. Game.run() блокирует до START и возвращает в меню.
]]

local Player = dofile('player.lua')
local Camera = dofile('camera.lua')
local Cursor = dofile('cursor.lua')
local Inventory = dofile('inventory.lua')
local Crates = dofile('crates.lua')

local Game = {}

-- Мир: стены-прямоугольники {x, y, w, h} в пикселях
local WORLD_W, WORLD_H = 960, 640
local walls = {
    { 0, 0, 960, 16 }, { 0, 624, 960, 16 }, { 0, 0, 16, 640 }, { 944, 0, 16, 640 }, -- рамка
    { 160, 128, 80, 48 }, { 400, 80, 32, 256 }, { 560, 400, 176, 16 },               -- блоки
}

local WALL  = Color.new(0,0,0)
local BACK = Color.new(69,69,69)

local crates   -- создаётся в Game.run

local function isBlocked(l, t, w, h)
    if crates and crates:isBlocked(l, t, w, h) then return true end
    for i = 1, #walls do
        local r = walls[i]
        if l < r[1] + r[3] and l + w > r[1] and t < r[2] + r[4] and t + h > r[2] then
            return true
        end
    end
    return false
end

local sheet = System.isFile('images/player.png') and Image.load('images/player.png') or nil

local function drawWorld()
    for i = 1, #walls do
        local r = walls[i]
        screen.filledRect(r[1], r[2], r[3], r[4], WALL)
    end
end

function Game.run()
    -- Старт в центре мира; камера сразу ставится в центр персонажа
    -- Ящики (tx, ty — в тайлах по 32 px) и их содержимое
    crates = Crates.new({
        { tx = 14, ty = 8,  items = { 'key', 'file', 'soap', 'cup', 'comb', 'spoon' } },
        { tx = 16, ty = 11, items = { 'spoon', 'soap', 'key' } },
        { tx = 5,  ty = 12, items = { 'cup', 'file' } },
    })
    local inv    = Inventory.new()
    local cursor = Cursor.new()

    local player = Player.new({
        x = WORLD_W / 2, y = WORLD_H / 2,
        speed = 90, image = sheet, frameW = 16, frameH = 16, scale = 2,
        hitW = 22, hitH = 26,
        isBlocked = isBlocked,
    })
    local bodyY = player.h / 2   -- камера смотрит на середину тела, не на ноги
    local cam = Camera.new({ x = player.x, y = player.y - bodyY })

    local clock = timer.create()
    timer.start(clock)
    local last = timer.time(clock)

    while true do
        buttons.read()
        if buttons.pressed(buttons.start) then break end

        local now = timer.time(clock)
        local dt = math.min(math.max((now - last) / 1000, 0), 0.05)
        last = now

        -- L/R переключают выбранный слот хотбара во время игры.
        -- В открытом ящике выбор слота также доступен для переноса предметов.
        if buttons.pressed(buttons.l) then inv:cycle(-1) end
        if buttons.pressed(buttons.r) then inv:cycle(1) end

        -- Ввод окна ящика (если открыто — персонаж стоит)
        crates:update(inv, dt)
        local uiOpen = crates:isOpen()

        -- L зажата: D-Pad двигает только курсор, персонаж не идёт
        local lock = uiOpen or Cursor.isAiming()
        player:update(dt, lock)
        cam:update(player.x, player.y - bodyY, dt, player.moving)

        local target
        if not uiOpen then
            cursor:update(player)
            local cx, cy = cursor:position(player)
            target = crates:at(cx, cy)
            -- X на ящике под курсором — открыть (X в этот же кадр не должен сразу забрать предмет)
            if target and buttons.pressed(buttons.cross) then
                crates:openCrate(target)
            end
        end

        screen.clear(BACK)
        cam:apply()
            drawWorld()
            crates:drawWorld(target, player.y, true)
            player:draw()
            crates:drawWorld(target, player.y, false)
            cursor:draw(player)
        cam:release()
        inv:draw()
        crates:drawUI()
        screen.flip()
    end

    timer.remove(clock)
end

return Game
