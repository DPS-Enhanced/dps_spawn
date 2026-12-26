-- dps_spawn, server side. The two lookups below are qbx_spawn's, unchanged in what they return.

lib.callback.register('qbx_spawn:server:getLastLocation', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    local queryResult = MySQL.single.await('SELECT position FROM players WHERE citizenid = ?', { player.PlayerData.citizenid })
    local position = queryResult and json.decode(queryResult.position)
    local currentPropertyId = player.PlayerData.metadata.currentPropertyId
    -- dps_housing keeps the house you logged out in under metadata.inside.property_id
    if GetResourceState('dps_housing') == 'started' then
        local inside = player.PlayerData.metadata.inside
        currentPropertyId = inside and inside.property_id or nil
    end

    return position, currentPropertyId
end)

---Every home you own in dps_housing (houses, MLO homes, apartments), shown at its front door.
---Picking one puts you inside it.
local function housingHomes(citizenid)
    local list = {}
    local rows = MySQL.query.await('SELECT property_id, street, shell, apartment FROM properties WHERE owner_citizenid = ?', { citizenid }) or {}
    for i = 1, #rows do
        local row, c = rows[i], nil
        if row.apartment then
            c = exports.dps_housing:getApartmentDoor(row.apartment)
        else
            local door = exports.dps_housing:getMainDoor(row.property_id, 1, row.shell ~= 'mlo')
            c = door and (door.objCoords or door.coords or (door.doors and door.doors[1] and (door.doors[1].coords or door.doors[1].objCoords)))
        end
        if c and c.x then
            list[#list + 1] = { label = row.apartment or row.street or ('Property ' .. row.property_id), coords = { x = c.x, y = c.y, z = c.z, w = c.w or c.h or 0.0 }, propertyId = row.property_id }
        end
    end
    return list
end

lib.callback.register('qbx_spawn:server:getProperties', function(source)
    if GetResourceState('dps_housing') == 'started' then
        return housingHomes(exports.qbx_core:GetPlayer(source).PlayerData.citizenid)
    end
    if not GetResourceState('qbx_properties'):find('start') then
        return {}
    end

    local player = exports.qbx_core:GetPlayer(source)
    local houseData = {}
    local properties = MySQL.query.await('SELECT id, property_name, coords FROM properties WHERE owner = ?', { player.PlayerData.citizenid })

    for i = 1, #properties do
        local property = properties[i]

        houseData[#houseData + 1] = {
            label = property.property_name,
            coords = json.decode(property.coords),
            propertyId = property.id,
        }
    end

    return houseData
end)

-- The character screen says how many photos it managed to take. A fault on the player's side
-- shows in no log, so on a test server (setr dps:log 1) this line is how we know. It changes
-- nothing, and the numbers are checked before they are printed.
RegisterNetEvent('dps_spawn:photoReport', function(taken, wanted, faults)
    if GetConvarInt('dps:log', 0) ~= 1 then return end
    if type(taken) ~= 'number' or type(wanted) ~= 'number' then return end
    print(('[dps_spawn] character photos for player %d: %d of %d'):format(source, math.floor(taken), math.floor(wanted)))
    if type(faults) ~= 'table' then return end
    for i = 1, math.min(#faults, 10) do
        if type(faults[i]) == 'string' then
            print(('[dps_spawn] photo of %s'):format(faults[i]:sub(1, 120):gsub('[%c^]', '')))
        end
    end
end)

-- Loading screen: hand the player's name to the page while they are still connecting, so it can
-- greet them. From bd_loadingscreen.
AddEventHandler('playerConnecting', function(_, _, deferrals)
    deferrals.handover({ name = GetPlayerName(source) })
end)

-- Boot self-check. qbx_core only opens the spawn screen if a resource called qbx_spawn reports
-- as started, so say plainly at boot whether our `provide 'qbx_spawn'` line is doing that job.
CreateThread(function()
    Wait(1000)
    local state = GetResourceState('qbx_spawn')
    local version = GetResourceMetadata(GetCurrentResourceName(), 'version', 0)

    if state:find('start') then
        print(('^2[dps_spawn]^7 v%s ready, answering as qbx_spawn (%s)'):format(version, state))
    else
        print(('^1[dps_spawn]^7 v%s started, but qbx_spawn reports "%s". qbx_core will not open the spawn screen.'):format(version, state))
    end

    -- The character screen draws only when qbx_core is told something else draws the characters.
    local ok, core = pcall(require, '@qbx_core.config.client')
    if not ok or not core or not core.characters then
        print('^3[dps_spawn]^7 could not read qbx_core/config/client.lua, so the character screen is off and qbx_core draws its own menu.')
    elseif core.characters.useExternalCharacters then
        print('^2[dps_spawn]^7 character screen: on (qbx_core useExternalCharacters = true)')
    else
        print('^3[dps_spawn]^7 character screen: off. qbx_core draws its own menu. Set characters.useExternalCharacters = true in qbx_core/config/client.lua to turn it on.')
    end
end)
