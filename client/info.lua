-- The information screen. It covers the dark gaps on the way in (before the character screen,
-- while a character loads, while the player is moved to their spot) with one plain line that
-- says what is happening. The page draws it over the faded game, so if the page fails the
-- player gets the plain dark screen, never a broken join.

local config = require 'config.client'

Info = {}

local shown = false

---@param key string a line from the locale file
---@param name? string a place or a person, shown large under the line
function Info.show(key, name)
    if config.infoScreen == false then return end
    shown = true
    SendNUIMessage({ action = 'info', serverName = config.serverName, line = locale(key), name = name, slow = locale('info_slow') })
end

function Info.hide()
    if not shown then return end
    shown = false
    SendNUIMessage({ action = 'infoClose' })
end

AddEventHandler('onResourceStop', function(resource)
    if resource == cache.resource then Info.hide() end
end)
