local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local DayNightClock = require(
    ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DayNightClock")
)

local DayNightService = {}
local initialized = false

function DayNightService.Init()
    if initialized then
        return
    end

    initialized = true

    Lighting.GeographicLatitude = DayNightClock.Config.GeographicLatitude
    Lighting.ClockTime = DayNightClock.GetClockTime()

    task.spawn(function()
        while true do
            Lighting.ClockTime = DayNightClock.GetClockTime()

            local isNight = DayNightClock.IsNight()

            if workspace:GetAttribute("IsNight") ~= isNight then
                workspace:SetAttribute("IsNight", isNight)
            end

            task.wait(1)
        end
    end)

    print("[DayNightService] Inicializado.")
end

return DayNightService