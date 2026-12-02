--[[
    items.lua — описание предметов.
    Чтобы добавить предмет: положите иконку 16x16 в images/items/ и добавьте строку в defs.
]]
local Items = { defs = {}, _cache = {} }

local defs = {
    key   = { name = 'KEY',   icon = 'images/items/key.png'   },
    file  = { name = 'FILE',  icon = 'images/items/file.png'  },
    soap  = { name = 'SOAP',  icon = 'images/items/soap.png'  },
    cup   = { name = 'CUP',   icon = 'images/items/cup.png'   },
    comb  = { name = 'COMB',  icon = 'images/items/comb.png'  },
    spoon = { name = 'SPOON', icon = 'images/items/spoon.png' },
}
Items.defs = defs

-- Возвращает картинку предмета (грузится один раз) или nil
function Items.icon(id)
    local d = defs[id]
    if not d then return nil end
    if Items._cache[id] == nil then
        Items._cache[id] = System.isFile(d.icon) and Image.load(d.icon) or false
    end
    return Items._cache[id] or nil
end

function Items.name(id)
    return defs[id] and defs[id].name or tostring(id)
end

return Items
