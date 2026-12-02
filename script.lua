dofile('system/asyncCycle.lua')
dofile('system/SAPI.lua')
dofile('system/text.lua')

-- Игровая сцена (main.lua возвращает таблицу с функцией run)
local Game = dofile('main.lua')

local bg    = Image.load('images/menu_bg.png')
local title = Image.load('images/title.png')

-- Музыка
sound.cloud("sounds/main.wav", sound.WAV_1, true)
sound.cloud("sounds/choice_effect.wav", sound.WAV_2, true)
sound.play(sound.WAV_1, true)

-- Анимация названия (подгоняйте под оригинал)
local TITLE_X, TITLE_Y = 90, 14 -- позиция названия в покое
local BOB_AMP,  BOB_SPEED  = 3, 0.05 -- покачивание вверх-вниз: размах (px) и скорость
local SWAY_AMP, SWAY_SPEED = 1.5, 0.031 -- лёгкий сдвиг в стороны: размах (px) и скорость
local frame = 0

local WHITE = Color.new(255, 255, 255)
local BLACK = Color.new(0, 0, 0)

-- Цвета кнопок
local BTN_FILL  = Color.new(51, 51, 51) -- заливка
local BTN_LIGHT = Color.new(98, 97, 95) -- светлая грань (сверху и слева)
local BTN_DARK  = Color.new(30, 28, 29) -- тёмная грань (снизу и справа)

-- Выбранная кнопка
local SEL_FILL  = Color.new(85, 85, 85)
local SEL_LIGHT = Color.new(150, 150, 148)


local function rect(x, y, w, h, color)
    screen.filledRect(x, y, w, h, color, 0, 255, Image.lUp)
end

local function button(x, y, w, h, fill, light, dark)
    rect(x, y, w, h, dark)                 -- вся кнопка тёмного цвета
    rect(x, y, w - 1, h - 1, light)        -- светлая грань сверху и слева
    rect(x + 1, y + 1, w - 2, h - 2, fill) -- заливка внутри
end

--------------   МЕНЮ.  ЫЫЫЫ ------------------

local menu = {
    { name = 'PLAY' },
    { name = 'OPTIONS' },
    { name = 'EXIT' }
}

local BTN_W, BTN_H, GAP = 113, 22, 24
local totalW = #menu * BTN_W + (#menu - 1) * GAP
local startX = math.floor((480 - totalW) / 2)
local btnY   = 218

local CHAR_W = 8

local selected = 1
local running = true

while running do
    frame = frame + 1
    buttons.read()

    if buttons.pressed(buttons.left) and selected > 1 then
        selected = selected - 1
        sound.play(sound.WAV_2, false)
    end
    if buttons.pressed(buttons.right) and selected < #menu then
        selected = selected + 1
        sound.play(sound.WAV_2, false)
    end
    if buttons.pressed(buttons.cross) then
        if selected == 1 then
            -- новая игра: музыку меню выключаем, запускаем сцену
            sound.stop(sound.WAV_1)
            Game.run()                -- вернётся сюда, когда игрок нажмёт START
            sound.play(sound.WAV_1, true)
        elseif selected == 2 then
            -- сюда код настроек
        elseif selected == 3 then
            running = false
        end
    end

    screen.clear(BLACK)
    if bg then
        Image.draweasy(bg, 0, 0, WHITE, 0, 255, Image.lUp)
    end

    -- название плавно качается; координаты целые, чтобы пиксели не мылились
    if title then
        local ty = TITLE_Y + math.floor(math.sin(frame * BOB_SPEED) * BOB_AMP + 0.5)
        local tx = TITLE_X + math.floor(math.sin(frame * SWAY_SPEED) * SWAY_AMP + 0.5)
        Image.draweasy(title, tx, ty, WHITE, 0, 255, Image.lUp)
    end

    for i, item in ipairs(menu) do
        local x = startX + (i - 1) * (BTN_W + GAP)
        if i == selected then
            button(x, btnY, BTN_W, BTN_H, SEL_FILL, SEL_LIGHT, BTN_DARK)
        else
            button(x, btnY, BTN_W, BTN_H, BTN_FILL, BTN_LIGHT, BTN_DARK)
        end

        local textX = x + math.floor((BTN_W - #item.name * CHAR_W) / 2)
        LUA.print(textX, btnY + 5, item.name)
    end

    screen.flip()
end

LUA.exit()
