local DayNightClock = {}

DayNightClock.Config = {
	DaySeconds = 30,   -- de 6:00 a 18:00
	NightSeconds = 15,  -- de 18:00 a 6:00
	GeographicLatitude = 45,
}

local function getCycleTime(): number
	local cfg = DayNightClock.Config
	return workspace:GetServerTimeNow() % (cfg.DaySeconds + cfg.NightSeconds)
end

function DayNightClock.GetClockTime(): number
	local cfg = DayNightClock.Config
	local t = getCycleTime()
	if t < cfg.DaySeconds then
		return 6 + (t / cfg.DaySeconds) * 12
	end
	return (18 + ((t - cfg.DaySeconds) / cfg.NightSeconds) * 12) % 24
end

function DayNightClock.IsNight(): boolean
	return getCycleTime() >= DayNightClock.Config.DaySeconds
end

return DayNightClock