local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
local Config = require(script.Parent:WaitForChild("Config"):WaitForChild("LoggerConfig"))

local LEVELS = { Debug = 1, Info = 2, Warn = 3, Error = 4 }
local SIDE = if RunService:IsServer() then "S" else "C"

local START = os.clock()
local Logger = {}
local buffer = {}
local head = 0
local stored = 0
local counters = {}
local lastLogAt = {}
local suppressed = {}
local initialized = false

local function minLevelFor(category)
	local name = Config.CategoryLevels[category] or Config.MinLevel
	return LEVELS[name] or LEVELS.Info
end

local function isEnabled(levelValue, category)
	if levelValue >= LEVELS.Warn then
		return true
	end
	if Config.DisabledCategories[category] then
		return false
	end
	return levelValue >= minLevelFor(category)
end

local function formatFields(fields)
	if typeof(fields) ~= "table" then
		return ""
	end
	local keys = {}
	for key in fields do
		table.insert(keys, key)
	end
	table.sort(keys)
	local parts = table.create(#keys)
	for _, key in keys do
		table.insert(parts, key .. "=" .. tostring(fields[key]))
	end
	return " | " .. table.concat(parts, " ")
end

local function write(level, category, message, fields, throttleKey, throttleSeconds)
	local levelValue = LEVELS[level]
	if not isEnabled(levelValue, category) then
		return
	end

	local now = os.clock()
	if throttleKey then
		local id = category .. ":" .. throttleKey
		local last = lastLogAt[id]
		if last and now - last < (throttleSeconds or Config.ThrottleSeconds) then
			suppressed[id] = (suppressed[id] or 0) + 1
			return
		end
		lastLogAt[id] = now
	end

	local entry = {
		Time = now - START,
		Level = level,
		Category = category,
		Message = message,
		Fields = fields,
	}
	head = head % Config.BufferSize + 1
	buffer[head] = entry
	stored = math.min(stored + 1, Config.BufferSize)

	if levelValue >= LEVELS.Warn then
		Logger.Count("Log", level)
	end

	local line = string.format(
		"[%s %7.2f][%s][%s] %s%s",
		SIDE, entry.Time, category, level, message, formatFields(fields)
	)
	if levelValue >= LEVELS.Warn then
		warn(line)
	else
		print(line)
	end
end

function Logger.Debug(category, message, fields, throttleKey, throttleSeconds)
	write("Debug", category, message, fields, throttleKey, throttleSeconds)
end

function Logger.Info(category, message, fields, throttleKey, throttleSeconds)
	write("Info", category, message, fields, throttleKey, throttleSeconds)
end

function Logger.Warn(category, message, fields, throttleKey, throttleSeconds)
	write("Warn", category, message, fields, throttleKey, throttleSeconds)
end

function Logger.Error(category, message, fields, throttleKey, throttleSeconds)
	write("Error", category, message, fields, throttleKey, throttleSeconds)
end

function Logger.IsEnabled(level, category)
	return isEnabled(LEVELS[level] or LEVELS.Info, category)
end

function Logger.Count(category, key, amount)
	local id = category .. "." .. key
	counters[id] = (counters[id] or 0) + (amount or 1)
end

function Logger.GetEntries(limit)
	local total = if limit then math.min(limit, stored) else stored
	local result = table.create(total)
	for i = total - 1, 0, -1 do
		table.insert(result, buffer[(head - i - 1) % Config.BufferSize + 1])
	end
	return result
end

function Logger.Report()
	local ids = {}
	for id in counters do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		if counters[a] ~= counters[b] then
			return counters[a] > counters[b]
		end
		return a < b
	end)

	local lines = { string.format("===== LOGGER REPORT [%s] t=%.1fs =====", SIDE, os.clock() - START) }
	if #ids == 0 then
		table.insert(lines, "(sin contadores)")
	end
	for _, id in ids do
		table.insert(lines, string.format("%6d  %s", counters[id], id))
	end
	local suppressedTotal = 0
	for _, amount in suppressed do
		suppressedTotal += amount
	end
	if suppressedTotal > 0 then
		table.insert(lines, string.format("%6d  (mensajes suprimidos por throttle)", suppressedTotal))
	end
	table.insert(lines, "=====")
	print(table.concat(lines, "\n"))
end

function Logger.Init()
	if initialized then
		return
	end
	initialized = true

	if Config.CaptureScriptErrors then
		ScriptContext.Error:Connect(function(message, stackTrace, source)
			write("Error", "Script", message, {
				script = if source then source:GetFullName() else "?",
				trace = stackTrace,
			})
		end)
	end

	if Config.SummaryInterval > 0 then
		task.spawn(function()
			while true do
				task.wait(Config.SummaryInterval)
				Logger.Report()
			end
		end)
	end

	if RunService:IsServer() and Config.PrintReportOnClose then
		game:BindToClose(Logger.Report)
	end
end

return Logger