local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Logger"))
Logger.Init()

for _, module in script.Parent:WaitForChild("Services"):GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if not ok then
			Logger.Warn("Boot", "Error al cargar el modulo", {
				module = module:GetFullName(),
				err = tostring(result),
			})
		end
	end
end

local function startServer()
	local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
	local configFolder = sharedFolder:WaitForChild("Config")
	local GameConfig = require(configFolder:WaitForChild("GameConfig"))

	local servicesFolder = script.Parent:WaitForChild("Services")
	local PlayerService = require(servicesFolder:WaitForChild("PlayerService"))
	local PlayerDataService = require(servicesFolder:WaitForChild("PlayerDataService"))
	local ProgressionService = require(servicesFolder:WaitForChild("ProgressionService"))
	local MovementService = require(servicesFolder:WaitForChild("MovementService"))
	local CombatService = require(servicesFolder:WaitForChild("CombatService"))
	local QuestService = require(servicesFolder:WaitForChild("QuestService"))
	local RewardService = require(servicesFolder:WaitForChild("RewardService"))
	local DialogueService = require(servicesFolder:WaitForChild("DialogueService"))
	local DayNightService = require(servicesFolder:WaitForChild("DayNightService"))
	local EnemyService = require(servicesFolder:WaitForChild("EnemyService"))

	print("================================")
	print(string.format("   %s", GameConfig.Name))
	print(string.format("   Versión %s", GameConfig.Version))
	print("   Sistema de servidor activo")
	print("================================")

	local startupSteps = {
		{ Name = "PlayerService", Init = PlayerService.Init },
		{ Name = "PlayerDataService", Init = PlayerDataService.Init },
		{ Name = "ProgressionService", Init = ProgressionService.Init },
		{ Name = "MovementService", Init = MovementService.Init },
		{ Name = "CombatService", Init = CombatService.Init },
		{ Name = "QuestService", Init = QuestService.Init },
		{ Name = "RewardService", Init = RewardService.Init },
		{ Name = "DialogueService", Init = DialogueService.Init },
		{ Name = "DayNightService", Init = DayNightService.Init },
		{ Name = "EnemyService", Init = EnemyService.Init },
	}

	for _, step in ipairs(startupSteps) do
		local startedAt = os.clock()
		local initOk, initErr = pcall(step.Init)
		if not initOk then
			Logger.Error("Boot", "Falló el Init de un servicio", {
				service = step.Name,
				err = tostring(initErr),
			})
			error(string.format("%s: %s", step.Name, tostring(initErr)))
		end
		Logger.Info("Boot", "Servicio iniciado", {
			service = step.Name,
			ms = math.floor((os.clock() - startedAt) * 1000),
		})
	end
end

local ok, err = pcall(startServer)

if not ok then
	Logger.Error("Boot", "Error al inicializar el servidor", { err = tostring(err) })
end
