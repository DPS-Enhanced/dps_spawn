-- dps_spawn, the character screen.
--
-- qbx_core has its own character menu, drawn with a general menu box. This file takes its place
-- with a DPS screen: the twin of the spawn picker. qbx_core keeps doing the work behind it. Its
-- server side lists, loads, creates and deletes characters, and this file only asks it to.
--
-- It runs only when qbx_core is told that something else draws the characters:
--   qbx_core/config/client.lua  ->  characters.useExternalCharacters = true
-- With that setting false, qbx_core draws its own menu and this file does nothing. The two can
-- never run together.
--
-- The steps and their order are qbx_core's (client/character.lua), because the rest of the
-- server waits on the same events.

local config = require 'config.client'

local ok, core = pcall(require, '@qbx_core.config.client')
if not ok or not core or not core.characters or not core.characters.useExternalCharacters then return end

local settings = core.characters
local okShared, shared = pcall(require, '@qbx_core.config.shared')
local defaultSpawn = okShared and shared and shared.defaultSpawn or vec4(-540.58, -212.02, 37.65, 208.88)

local MONTHS <const> = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local MODELS <const> = { `mp_m_freemode_01`, `mp_f_freemode_01` }

local slots = {}      -- one for each card: { citizenid = ... } or { empty = true }
local active = false  -- the character screen is the thing on screen
local busy = false    -- a choice is being carried out
local previewCam
local place           -- where the character stands, and where the camera is

NetworkStartSoloTutorialSession()

-- The mask. From the moment this file loads until the character screen is drawn, the game is
-- black. Without it a player can see the stock start: the default character at the default
-- spot, faded in by spawnmanager when basic-gamemode switches its auto spawn on. That fade in
-- can come at any moment, so the mask looks every frame and goes black again at once.
-- If nothing moves forward for 20 seconds the mask lets go, so nobody is left on a black screen.
local masked = true
local maskBeat = GetGameTimer()

---Tells the mask that the way to the character screen is still moving.
local function beat()
    maskBeat = GetGameTimer()
end

DoScreenFadeOut(0)

CreateThread(function()
    local spawnOffAt = 0
    while masked do
        local now = GetGameTimer()
        if not NetworkIsSessionStarted() then beat() end
        if not IsScreenFadedOut() and not IsScreenFadingOut() then DoScreenFadeOut(0) end
        if now - spawnOffAt > 250 then
            spawnOffAt = now
            pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
        end
        if now - maskBeat > 20000 then
            masked = false
            Info.hide()
            DoScreenFadeIn(500)
        end
        Wait(0)
    end
end)

---"1990-04-12" becomes "Born 12 Apr 1990". Anything else is left out.
---@param date any
---@return string?
local function born(date)
    local year, month, day = tostring(date):match('^(%d%d%d%d)-(%d%d)-(%d%d)')
    if not year then return nil end
    return ('Born %d %s %s'):format(tonumber(day), MONTHS[tonumber(month)] or month, year)
end

local function setupPreviewCam()
    masked = false
    Info.hide()
    DoScreenFadeIn(1000)
    previewCam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', place.camCoords.x, place.camCoords.y, place.camCoords.z, -6.0, 0.0, place.camCoords.w, 40.0, false, 0)
    SetCamActive(previewCam, true)

    -- The character is what the player is here to look at, so the character is sharp. qbx_core
    -- blurred the whole scene, because its menu sat on top of it. Ours sits to the side. Only
    -- the room behind the character is left soft: the sharp range runs from just in front of
    -- the camera to a little way past where the character stands.
    local away = #(place.camCoords.xyz - place.pedCoords.xyz)
    SetCamUseShallowDofMode(previewCam, true)
    SetCamNearDof(previewCam, 0.3)
    SetCamFarDof(previewCam, away + 1.5)
    SetCamDofStrength(previewCam, 0.5)
    RenderScriptCams(true, false, 1, true, true)
    CreateThread(function()
        while previewCam and DoesCamExist(previewCam) do
            SetUseHiDof()
            Wait(0)
        end
    end)
end

local function destroyPreviewCam()
    if not previewCam then return end

    SetTimecycleModifier('default')
    SetCamActive(previewCam, false)
    DestroyCam(previewCam, true)
    RenderScriptCams(false, false, 1, true, true)
    FreezeEntityPosition(PlayerPedId(), false)
    SetEntityInvincible(PlayerPedId(), false)
    DisplayRadar(true)
    previewCam = nil
end

---Loads a body. One that will not load must never stop the character screen, so this gives up
---after 10 seconds, well before the mask lets go, and says so.
---@param model integer
---@return boolean
local function loadModel(model)
    beat()
    local loaded = pcall(lib.requestModel, model, 10000)
    beat()
    return loaded
end

---A plain body, for an empty slot and for the new character form.
local function plainPed()
    local model = MODELS[math.random(1, #MODELS)]
    if not loadModel(model) then return end
    SetPlayerModel(PlayerId(), model)
    SetPedDefaultComponentVariation(PlayerPedId())
    SetModelAsNoLongerNeeded(model)
end

---Puts the body on its spot, facing the camera, held still and in view. Changing the model
---makes a new body, and a new body is not held, can be mid step, and keeps whatever "hidden"
---the last screen left on it. So this runs after every change.
local function stand()
    if not place then return end
    local ped = PlayerPedId()
    RequestCollisionAtCoord(place.pedCoords.x, place.pedCoords.y, place.pedCoords.z)
    -- The spot in qbx_core's list is where a standing body's middle is. SetEntityCoords treats the height as the ground and lifts the body about a metre, and a held body never drops back. This one puts the middle exactly on the spot, so the feet are on the floor and the camera, set for that height, has the head in view.
    SetEntityCoordsNoOffset(ped, place.pedCoords.x, place.pedCoords.y, place.pedCoords.z, false, false, false)
    SetEntityHeading(ped, place.pedCoords.w)
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, true, false)
    SetEntityInvincible(ped, true)
end

---Puts a saved look on the body on screen. The clothing script is asked by its own name first,
---then by the name of the script it stands in for.
---@param clothing string the saved look, as JSON
---@return string? why what went wrong, or nil when it is on
local function putOn(clothing)
    local read, look = pcall(json.decode, clothing)
    if not read or type(look) ~= 'table' then return 'the saved look cannot be read' end

    local why = 'no clothing script is running'
    for _, name in ipairs({ 'dps_appearance', 'illenium-appearance' }) do
        if GetResourceState(name) == 'started' then
            local done, fault = pcall(function() exports[name]:setPedAppearance(PlayerPedId(), look) end)
            if done then return nil end
            why = ('%s could not put the saved look on: %s'):format(name, fault)
        end
    end
    return why
end

---Changes the body on screen to one character, as they were last dressed. It waits on the
---server and on the model, so only one of these may run at a time. See previewPed.
---@param citizenId? string
---@return string? failed why the body on screen is not this character's own, or nil when it is
---@return string? worn the model and the clothes in words, to tell two characters apart
---@return string? note what went wrong with the clothes, for the log, when the face is still theirs
---@return integer? model the ped they wear
local function dress(citizenId)
    local clothing, model, failed, note
    if citizenId then
        clothing, model = lib.callback.await('qbx_core:server:getPreviewPedData', false, citizenId)
    end

    if not model or not clothing then
        failed = 'no saved look'
    elseif not loadModel(model) then
        failed = ('ped %s did not load'):format(model)
    end

    if failed then
        plainPed()
    else
        SetPlayerModel(PlayerId(), model)
        note = putOn(clothing)
        -- The two online bodies get their face from the saved look, so without it the face is not
        -- theirs. Any other ped has its own face, whatever happens to its clothes.
        local body = GetEntityModel(PlayerPedId())
        if note and (body == `mp_m_freemode_01` or body == `mp_f_freemode_01`) then failed = note end
        SetModelAsNoLongerNeeded(model)
    end

    stand()
    return failed, ('%s %s'):format(model, clothing), note, model
end

---Whether the body on screen is still this ped. spawnmanager can be half way through the stock
---start when it is told to stop. It then finishes, and puts its own ped on over the character.
---@param model integer
local function isBody(model)
    return GetEntityModel(PlayerPedId()) & 0xFFFFFFFF == model & 0xFFFFFFFF
end

local wanted       -- the character the player last asked to see: a citizen id, or false for none
local dressing = false

---Shows a character, for a player moving up and down the list. If they move on while one
---change is under way, the changes do not pile up: the one under way finishes, then the
---latest choice is shown.
---@param citizenId? string
local function previewPed(citizenId)
    wanted = citizenId or false
    if dressing then return end
    dressing = true

    while wanted ~= nil do
        local id = wanted
        wanted = nil
        dress(id or nil)
    end

    dressing = false
end

-- ---------- Photos ----------
-- The game can make a small picture of a character's face, the one it uses for its own contact
-- lists. The page reads it by the name the game gives it. A photo can only be taken of the body
-- that is on screen, so each character is put on for a moment to have theirs taken. That is
-- done once, and the photo is kept until the player leaves this screen.
--
-- The game says a photo is ready even when it is blank. So the page looks at each one, and
-- sends back a copy of it. A good copy is also kept on the player's own PC, for the next time
-- the game cannot make one.
--
-- The game has a few places for photos and gives a freed one to the next character at once. The
-- page could then still see the last face in it. So every photo keeps its place until all of them
-- are taken, and one that is the same picture as another character's is taken again.

local TRIES <const> = 3
local photos = {} -- citizen id -> { url = ..., worn = ..., handle = ... }. The handle only when the page could not copy it.
local held = {}   -- handle -> true, the places kept until every character has a photo
local asked = {}  -- question number -> the promise that waits for the page's answer
local questions = 0

-- 'face:' was the name up to 0.6.1 and 'face2:' up to 0.7.1. Those can hold another face, so they
-- are not used.
local function savedKey(citizenId) return 'face3:' .. citizenId end

local function letGo()
    for handle in pairs(held) do UnregisterPedheadshot(handle) end
    held = {}
end

---@param citizenId string
---@param url string
---@param worn string
---@return boolean true when another character, dressed differently, has this very picture
local function isAnothers(citizenId, url, worn)
    for id, photo in pairs(photos) do
        if id ~= citizenId and photo.url == url and photo.worn ~= worn then return true end
    end
    return false
end

---Waits until the body on screen is finished: the face blended and every part of the clothes
---streamed in. A photo taken before that fails, or shows a head that is not done. On a first
---join nothing is cached yet, so this can take a few seconds; a fixed wait was too short.
---@param ped integer
---@param ms integer the longest it waits
local function waitForBody(ped, ms)
    local giveUp = GetGameTimer() + ms
    Wait(200) -- a body that has just changed has not asked for its parts yet, and would pass as done
    while GetGameTimer() < giveUp do
        if HasPedHeadBlendFinished(ped) and HaveAllStreamingRequestsCompleted(ped) then return true end
        Wait(50)
    end
    return false
end

---Asks the page to look at a photo. It answers 'good' with a copy, 'blank', 'missing', or
---'unread' when the photo shows but the page may not copy it.
---@param url string
---@return string result, string? copy
local function look(url)
    questions = questions + 1
    local id, answer = questions, promise.new()
    asked[id] = answer
    SendNUIMessage({ action = 'photoCheck', id = id, url = url })
    SetTimeout(3000, function()
        if asked[id] then asked[id] = nil answer:resolve({ result = 'silent' }) end
    end)
    local said = Citizen.Await(answer)
    return said.result, said.copy
end

RegisterNUICallback('photoChecked', function(data, cb)
    cb(1)
    local answer = type(data) == 'table' and asked[data.id]
    if not answer then return end
    asked[data.id] = nil
    answer:resolve({ result = tostring(data.result), copy = type(data.copy) == 'string' and data.copy or nil })
end)

---@param citizenId string
---@param worn string
---@param model integer the ped that must be on screen from start to end
---@return string? why what went wrong, or nil when the photo is good
local function takeOnce(citizenId, worn, model)
    if not isBody(model) then return ('another script put ped %s on'):format(GetEntityModel(PlayerPedId())) end
    local handle = RegisterPedheadshot(PlayerPedId())
    local giveUp = GetGameTimer() + 4000

    -- A place that is still kept for an earlier character holds that character's face.
    if held[handle] then
        UnregisterPedheadshot(handle) -- asked for twice, so it is let go twice
        letGo()
        return 'the game gave back an earlier photo'
    end

    while not IsPedheadshotReady(handle) or not IsPedheadshotValid(handle) do
        if GetGameTimer() > giveUp then
            UnregisterPedheadshot(handle)
            return 'the game made no photo'
        end
        Wait(50)
    end

    local name = GetPedheadshotTxdString(handle)
    if not name or name == '' then
        UnregisterPedheadshot(handle)
        return 'the photo has no name'
    end

    -- The game uses the same few names again and again, and the page keeps what it has seen
    -- under a name. The number at the end makes it fetch this photo and not an older one.
    local url = ('https://nui-img/%s/%s?t=%d%d'):format(name, name, GetGameTimer(), questions)
    local result, copy = look(url)

    if not isBody(model) then
        UnregisterPedheadshot(handle)
        return ('another script put ped %s on during the photo'):format(GetEntityModel(PlayerPedId()))
    end

    if result == 'good' and copy then
        held[handle] = true
        if isAnothers(citizenId, copy, worn) then return ("%s still held another character's face"):format(name) end
        print(('[dps_spawn] photo of %s taken in %s, ped %s'):format(citizenId, name, GetEntityModel(PlayerPedId())))
        photos[citizenId] = { url = copy, worn = worn }
        SetResourceKvp(savedKey(citizenId), copy)
        return nil
    elseif result == 'unread' then
        photos[citizenId] = { url = url, worn = worn, handle = handle }
        return nil
    end

    UnregisterPedheadshot(handle)
    return result == 'silent' and 'the page did not answer' or ('the photo is %s'):format(result)
end

---Puts a character on screen and takes their photo once the body is finished. A bad one is taken
---again, and a character whose body was swapped is put back on first. A stand in is never
---photographed. If none is good, the last good one from this PC is used.
---@param citizenId string
---@return string? why what went wrong, for the log. Nil when the photo is new and good.
---@return string? note what went wrong with the clothes, for the log
local function takePhoto(citizenId)
    local failed, worn, note, model = dress(citizenId)
    local why = failed
    for try = 1, TRIES do
        if failed then why = failed break end
        beat()
        waitForBody(PlayerPedId(), 4000)
        why = takeOnce(citizenId, worn, model)
        if not why then return nil, note end
        print(('[dps_spawn] photo of %s, try %d: %s'):format(citizenId, try, why))
        if try < TRIES then
            Wait(300)
            if not isBody(model) then failed, worn, note, model = dress(citizenId) end
        end
    end
    beat()

    local saved = GetResourceKvpString(savedKey(citizenId))
    if saved then photos[citizenId] = { url = saved, worn = worn } end
    return why .. (saved and ', the saved one is used' or ', none saved'), note
end

---@param citizenId? string one character's photo, or every photo when left out
local function dropPhotos(citizenId)
    for id, photo in pairs(photos) do
        if not citizenId or id == citizenId then
            if photo.handle then UnregisterPedheadshot(photo.handle) end
            photos[id] = nil
        end
    end
end

local function hideList()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'charsClose' })
end

---Asks the server for the characters and puts the list on screen. A card at rest is a name.
---The card that is pulled out adds the rank, the date of birth and the job, and no more.
local function showList()
    local characters, amount = lib.callback.await('qbx_core:server:getCharacters')
    characters = characters or {}

    slots = {}
    local cards = {}

    for i = 1, math.max(amount or 0, #characters) do
        local character = characters[i]

        if character then
            local info, job = character.charinfo, character.job
            local parts = {}
            if job and job.name ~= 'unemployed' and job.grade and job.grade.name then parts[#parts + 1] = job.grade.name end
            parts[#parts + 1] = born(info.birthdate)

            slots[i] = { citizenid = character.citizenid, name = ('%s %s'):format(info.firstname, info.lastname) }
            cards[i] = { name = slots[i].name, job = job and job.label, line = table.concat(parts, ' · ') }
        else
            slots[i] = { empty = true }
            cards[i] = { empty = true }
        end
    end

    -- Take the photo of any character who does not have one yet. The first time, this happens
    -- behind the fade.
    local taken, wanted, faults = 0, 0, {}
    for i = 1, #slots do
        local id = slots[i].citizenid
        if id then
            wanted = wanted + 1
            local why
            if not photos[id] then
                DeleteResourceKvp('face:' .. id)
                DeleteResourceKvp('face2:' .. id)
                beat()
                local note
                why, note = takePhoto(id)
                if note then faults[#faults + 1] = ('%s: clothes: %s'):format(id, note) end
            end
            if why then faults[#faults + 1] = ('%s: %s'):format(id, why) else taken = taken + 1 end
            if photos[id] then cards[i].photo = photos[id].url end
        end
    end
    letGo()

    -- Tells the server how the photos went, because a fault here shows in no log otherwise.
    -- The server only prints it on a test server.
    TriggerServerEvent('dps_spawn:photoReport', taken, wanted, faults)

    dress(slots[1] and slots[1].citizenid)

    busy = false
    SendNUIMessage({ action = 'chars', serverName = config.serverName, characters = cards, canDelete = settings.enableDeleteButton and true or false })
    SetNuiFocus(true, true)
end

---Opens the character screen: a quiet room, the character standing in it, the list beside.
local function enter()
    if active then return end
    active = true
    busy = true

    place = settings.locations[math.random(1, #settings.locations)]
    SetFollowPedCamViewMode(2)
    DisplayRadar(false)

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end

    FreezeEntityPosition(PlayerPedId(), true)
    Wait(1000)
    SetEntityCoordsNoOffset(PlayerPedId(), place.pedCoords.x, place.pedCoords.y, place.pedCoords.z, false, false, false)
    SetEntityHeading(PlayerPedId(), place.pedCoords.w)

    NetworkStartSoloTutorialSession()
    while not NetworkIsInTutorialSession() do Wait(0) end
    beat()

    Wait(1500)
    Info.show('info_characters')   -- up before the loading screen goes, so there is no dark gap
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()

    beat()
    showList()
    setupPreviewCam()
end

---Loads the character and hands over to the spawn picker in client/main.lua.
---@param slot table
local function play(slot)
    busy = true
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end

    hideList()
    Info.show('info_character')
    lib.callback.await('qbx_core:server:loadCharacter', false, slot.citizenid)
    destroyPreviewCam()
    dropPhotos()

    active = false
    busy = false
    TriggerEvent('qb-spawn:client:setupSpawns', slot.citizenid)
end

---The form for a new character. Drawn by dps_lib, so it wears the same look.
---@return string[]?
local function characterForm()
    local nationality = { type = 'input', required = true, icon = 'user-shield', label = locale('char_nationality') }

    if settings.limitNationalities then
        local okList, list = pcall(require, '@qbx_core.data.nationalities')
        if okList and type(list) == 'table' then
            local options = {}
            for i = 1, #list do options[i] = { value = list[i] } end
            nationality = { type = 'select', required = true, icon = 'user-shield', label = locale('char_nationality'), default = 'American', searchable = true, options = options }
        end
    end

    return lib.inputDialog(locale('char_new_title'), {
        { type = 'input', required = true, icon = 'user-pen', label = locale('char_first_name') },
        { type = 'input', required = true, icon = 'user-pen', label = locale('char_last_name') },
        nationality,
        { type = 'select', required = true, icon = 'circle-user', label = locale('char_gender'), options = { { value = locale('char_male') }, { value = locale('char_female') } } },
        {
            type = 'date', required = true, icon = 'calendar-days', label = locale('char_birth_date'),
            format = settings.dateFormat, returnString = true, min = settings.dateMin, max = settings.dateMax, default = settings.dateMax,
        },
    })
end

---True when a name holds no word from qbx_core's list of words that are not allowed.
---@param text string
---@return boolean
local function clean(text)
    local banned = settings.profanityWords or {}
    if banned[text:lower()] then return false end

    local words = { string.strsplit(' ', text) }
    if #words > 5 then return false end

    for i = 1, #words do
        if banned[words[i]:lower()] then return false end
    end

    return true
end

---"hank JORDAN" becomes "Hank Jordan".
---@param text string
---@return string
local function capitals(text)
    return (text:gsub("(%w)([%w']*)", function(first, rest) return first:upper() .. rest:lower() end))
end

---Where a brand new character starts: qbx_core's default spawn, then the clothing screen.
---The same steps as qbx_core's 'spawnNoApartments'.
local function startNewCharacter()
    DoScreenFadeOut(500)
    Wait(500)
    Info.show('info_new_character')
    Wait(1500)
    SetEntityCoords(PlayerPedId(), defaultSpawn.x, defaultSpawn.y, defaultSpawn.z, false, false, false, false)
    SetEntityHeading(PlayerPedId(), defaultSpawn.w)
    Wait(500)
    destroyPreviewCam()
    SetEntityVisible(PlayerPedId(), true, false)
    Wait(500)
    Info.hide()
    DoScreenFadeIn(250)
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false)
    TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false)
    TriggerEvent('qb-weathersync:client:EnableSync')
    TriggerEvent('qb-clothes:client:CreateFirstCharacter')
end

---@param index integer the slot the new character goes in
local function create(index)
    busy = true
    hideList()
    dress(nil)

    local answers
    while true do
        answers = characterForm()
        if not answers then break end
        if clean(answers[1]) and clean(answers[2]) and clean(answers[3]) then break end
        lib.notify({ type = 'error', description = locale('char_name_refused'), duration = 10000 })
    end

    if not answers then showList() return end

    DoScreenFadeOut(150)
    local newData = lib.callback.await('qbx_core:server:createCharacter', false, {
        firstname = capitals(answers[1]),
        lastname = capitals(answers[2]),
        nationality = capitals(answers[3]),
        gender = answers[4] == locale('char_male') and 0 or 1,
        birthdate = answers[5],
        cid = index,
    })

    if not newData then
        DoScreenFadeIn(250)
        lib.notify({ type = 'error', description = locale('char_create_failed') })
        showList()
        return
    end

    active = false
    busy = false
    dropPhotos()
    startNewCharacter()
end

---Asks first. A deleted character does not come back.
---@param slot table
local function delete(slot)
    busy = true
    hideList()

    local answer = lib.alertDialog({
        header = locale('char_delete_title'),
        content = locale('char_delete_sure', slot.name),
        centered = true,
        cancel = true,
    })

    if answer == 'confirm' then
        local success = lib.callback.await('qbx_core:server:deleteCharacter', false, slot.citizenid)
        if success then
            dropPhotos(slot.citizenid)
            DeleteResourceKvp(savedKey(slot.citizenid))
        end
        lib.notify({ type = success and 'success' or 'error', description = locale(success and 'char_deleted' or 'char_delete_failed') })
    end

    showList()
end

-- The page counts from 0 and Lua lists start at 1, so add one.
---@param data table
---@return table? slot, integer index
local function slotFrom(data)
    local index = (tonumber(data and data.index) or 0) + 1
    return slots[index], index
end

RegisterNUICallback('charLook', function(data, cb)
    cb(1)
    if not active or busy then return end
    local slot = slotFrom(data)
    if slot then CreateThread(function() previewPed(slot.citizenid) end) end
end)

RegisterNUICallback('charPlay', function(data, cb)
    cb(1)
    if not active or busy then return end
    local slot = slotFrom(data)
    if slot and slot.citizenid then CreateThread(function() play(slot) end) end
end)

RegisterNUICallback('charNew', function(data, cb)
    cb(1)
    if not active or busy then return end
    local slot, index = slotFrom(data)
    if slot and slot.empty then CreateThread(function() create(index) end) end
end)

RegisterNUICallback('charDelete', function(data, cb)
    cb(1)
    if not active or busy or not settings.enableDeleteButton then return end
    local slot = slotFrom(data)
    if slot and slot.citizenid then CreateThread(function() delete(slot) end) end
end)

-- The server sends this when a player logs out to the character screen.
RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    if GetInvokingResource() then return end -- only the server may send it
    enter()
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(0) end

    pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
    Wait(250)
    enter()

    -- A player can be hurt while choosing. Keep them safe until they are in the world.
    while NetworkIsInTutorialSession() do
        SetEntityInvincible(PlayerPedId(), true)
        Wait(250)
    end
    SetEntityInvincible(PlayerPedId(), false)
end)

-- If this resource is restarted while the screen is up, do not leave the player stuck in it.
AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end
    if masked and not active then DoScreenFadeIn(0) end
    if not active then return end
    dropPhotos()
    hideList()
    destroyPreviewCam()
    DoScreenFadeIn(0)
end)
