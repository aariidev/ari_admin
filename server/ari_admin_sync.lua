CurrentWeather = Config.StartWeather or 'EXTRASUNNY'
local baseTime, timeOffset, freezeTime, blackout = Config.BaseTime or 8, 0, false, Config.Blackout or false
local newWeatherTimer = Config.NewWeatherTimer or 10

RegisterServerEvent('ari_admin:requestSync')
AddEventHandler('ari_admin:requestSync', function()
    TriggerClientEvent('ari_admin:updateWeather', -1, CurrentWeather, blackout)
    TriggerClientEvent('ari_admin:updateTime', -1, baseTime, timeOffset, freezeTime)
end)

function ShiftToMinute(minute)
    timeOffset = timeOffset - ( ( (baseTime+timeOffset) % 60 ) - minute )
end

function ShiftToHour(hour)
    timeOffset = timeOffset - ( ( ((baseTime+timeOffset)/60) % 24 ) - hour ) * 60
end

ari_admin.freezeTime = function(source)
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        local playerGroup = xPlayer.getGroup()
        if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanFreezeTime then
            freezeTime = not freezeTime
            local msg = freezeTime and 'Tiempo congelado' or 'Tiempo descongelado'
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = msg, type = 'success'})
        else
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Sin permisos', type = 'error'})
        end
    end
end

ari_admin.Time = function(source, args)
    if source == 0 then
        if tonumber(args[1]) ~= nil and tonumber(args[2]) ~= nil then
            local argh = tonumber(args[1])
            local argm = tonumber(args[2])
            if argh < 24 then
                ShiftToHour(argh)
            else
                ShiftToHour(0)
            end
            if argm < 60 then
                ShiftToMinute(argm)
            else
                ShiftToMinute(0)
            end
            print("time changed")
            TriggerEvent('ari_admin:requestSync')
        else
            print("invalid time")
        end
    elseif source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        local playerGroup = xPlayer.getGroup()
        if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanChangeTime then
            if tonumber(args[1]) ~= nil and tonumber(args[2]) ~= nil then
                local argh = tonumber(args[1])
                local argm = tonumber(args[2])
                if argh < 24 then
                    ShiftToHour(argh)
                else
                    ShiftToHour(0)
                end
                if argm < 60 then
                    ShiftToMinute(argm)
                else
                    ShiftToMinute(0)
                end
                local newtime = math.floor(((baseTime+timeOffset)/60)%24) .. ":"
                local minute = math.floor((baseTime+timeOffset)%60)
                if minute < 10 then
                    newtime = newtime .. "0" .. minute
                else
                    newtime = newtime .. minute
                end
                TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Hora cambiada a '..newtime, type = 'success'})
                TriggerEvent('ari_admin:requestSync')
            else
                TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Hora inválida', type = 'error'})
            end
        else
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Sin permisos', type = 'error'})
        end
    end
end

ari_admin.freezeWeather = function(source)
    if source ~= 0 then
        local xPlayer = ESX.GetPlayerFromId(source)
        local playerGroup = xPlayer.getGroup()
        if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanFreezeWeather then
            Config.DynamicWeather = not Config.DynamicWeather
            local msg = Config.DynamicWeather and 'Clima dinámico activado' or 'Clima dinámico desactivado'
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = msg, type = 'success'})
        else
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Sin permisos', type = 'error'})
        end
    end
end

ari_admin.Weather = function(source, args, invokeMethod)
    if source == 0 then
        local validWeatherType = false
        if args[1] == nil then
            print("invalid weather syntax")
            return
        else
            for i,wtype in ipairs(Config.AvailableWeatherTypes) do
                if wtype == string.upper(args[1]) then
                    validWeatherType = true
                end
            end
            if validWeatherType then
                print("weather updated")
                CurrentWeather = string.upper(args[1])
                newWeatherTimer = 10
                TriggerEvent('ari_admin:requestSync')
            else
                print("weather invalid")
            end
        end
    else
        local xPlayer = ESX.GetPlayerFromId(source)
        local playerGroup = xPlayer.getGroup()
        if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanChangeWeather then
            local validWeatherType = false
            if invokeMethod == "command" then
                if args[1] == nil then
                    TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Clima inválido', type = 'error'})
                else
                    TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Clima cambiado a '..string.lower(args[1]), type = 'success'})
                    CurrentWeather = string.upper(args[1])
                    newWeatherTimer = 10
                    TriggerEvent('ari_admin:requestSync')
                end
            elseif invokeMethod == "gui" then
                TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Clima cambiado a '..string.lower(args), type = 'success'})
                CurrentWeather = args
                newWeatherTimer = 10
                TriggerEvent('ari_admin:requestSync')
            end
        else
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = 'Sin permisos', type = 'error'})
        end
    end
end

ari_admin.Blackout = function(source)
    if source == 0 then
        blackout = not blackout
        if blackout then
            print('blackout enabled')
        else
            print('blackout disabled')
        end
    else
        local xPlayer = ESX.GetPlayerFromId(source)
        local playerGroup = xPlayer.getGroup()
        if Config.Perms[playerGroup] and Config.Perms[playerGroup].CanBlackout then
            blackout = not blackout
            local msg = blackout and 'Apagón activado' or 'Apagón desactivado'
            TriggerClientEvent('ox_lib:notify', source, {title = 'Admin', description = msg, type = 'info'})
            TriggerEvent('ari_admin:requestSync')
        end
    end
end

RegisterNetEvent('ari_admin:freezeWeather')
AddEventHandler('ari_admin:freezeWeather', function(weather)
    ari_admin.freezeWeather(source)
end)

RegisterCommand('freezeweather', function(source, args)
    ari_admin.freezeWeather(source)
end)

RegisterNetEvent('ari_admin:Weather')
AddEventHandler('ari_admin:Weather', function(weather)
    ari_admin.Weather(source, weather, "gui")
end)

RegisterCommand('weather', function(source, args)
    ari_admin.Weather(source, args, "command")
end)

RegisterNetEvent('ari_admin:Blackout')
AddEventHandler('ari_admin:Blackout', function()
    ari_admin.Blackout(source)
end)

RegisterCommand('blackout', function(source)
    ari_admin.Blackout(source)
end)

RegisterNetEvent('ari_admin:freezeTime')
AddEventHandler('ari_admin:freezeTime', function()
    ari_admin.freezeTime(source)
end)

RegisterCommand('freezetime', function(source, args)
    ari_admin.freezeTime(source)
end)

RegisterNetEvent('ari_admin:Time')
AddEventHandler('ari_admin:Time', function(args)
    args = split(args, ':')
    ari_admin.Time(source, args)
end)

RegisterCommand('time', function(source, args, rawCommand)
    ari_admin.Time(source, args)
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local newBaseTime = os.time(os.date("!*t"))/2 + 360
        if freezeTime then
            timeOffset = timeOffset + baseTime - newBaseTime            
        end
        baseTime = newBaseTime
    end
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(5000)
        TriggerClientEvent('ari_admin:updateTime', -1, baseTime, timeOffset, freezeTime)
    end
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(300000)
        TriggerClientEvent('ari_admin:updateWeather', -1, CurrentWeather, blackout)
    end
end)

Citizen.CreateThread(function()
    while true do
        newWeatherTimer = newWeatherTimer - 1
        Citizen.Wait(60000)
        if newWeatherTimer == 0 then
            if Config.DynamicWeather then
                NextWeatherStage()
            end
            newWeatherTimer = 10
        end
    end
end)

function NextWeatherStage()
    if CurrentWeather == "CLEAR" or CurrentWeather == "CLOUDS" or CurrentWeather == "EXTRASUNNY"  then
        local new = math.random(1,2)
        if new == 1 then
            CurrentWeather = "CLEARING"
        else
            CurrentWeather = "OVERCAST"
        end
    elseif CurrentWeather == "CLEARING" or CurrentWeather == "OVERCAST" then
        local new = math.random(1,6)
        if new == 1 then
            if CurrentWeather == "CLEARING" then CurrentWeather = "FOGGY" else CurrentWeather = "RAIN" end
        elseif new == 2 then
            CurrentWeather = "CLOUDS"
        elseif new == 3 then
            CurrentWeather = "CLEAR"
        elseif new == 4 then
            CurrentWeather = "EXTRASUNNY"
        elseif new == 5 then
            CurrentWeather = "SMOG"
        else
            CurrentWeather = "FOGGY"
        end
    elseif CurrentWeather == "THUNDER" or CurrentWeather == "RAIN" then
        CurrentWeather = "CLEARING"
    elseif CurrentWeather == "SMOG" or CurrentWeather == "FOGGY" then
        CurrentWeather = "CLEAR"
    end
    TriggerEvent("ari_admin:requestSync")
end

local function split(s, delimiter)
    local result = {}
    for match in (s..delimiter):gmatch("(.-)"..delimiter) do
        table.insert(result, match)
    end
    return result
end