--!nonstrict
--[[
	EnemyService
	Propósito: punto de entrada del sistema de enemigos. Recorre Workspace/Enemy,
	valida cada Model, crea un EnemyController por Model válido y conecta su limpieza.
	Dependencias: EnemySystem/EnemyController, EnemyConfig, Logger.
	Interfaz pública: EnemyService.Init() (llamado desde ServerInit).
	Fase 1: solo escanea al arrancar. Enemigos añadidos en runtime (ChildAdded)
	quedan fuera del MVP.
	Nota: el escaneo corre en task.spawn para no bloquear el arranque secuencial
	de ServerInit mientras espera la carpeta Workspace/Enemy.
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Logger"))
local EnemyConfig = require(Shared:WaitForChild("Config"):WaitForChild("EnemyConfig"))
local EnemyController = require(script.Parent.Parent:WaitForChild("EnemySystem"):WaitForChild("EnemyController"))

local LOG_CATEGORY = "Enemy"
local ENEMY_FOLDER_NAME = "Enemy"
local FOLDER_WAIT_TIMEOUT = 10
local ENEMY_TYPE_ATTRIBUTE = "EnemyType"

local EnemyService = {}

local initialized = false
-- registry[model] = { controller = ..., destroyingConnection = ... }
local registry = {}

--- Valida lo imprescindible. Devuelve (true) o (false, motivo).
local function validateModel(child)
	if not child:IsA("Model") then
		return false, "no es un Model (es " .. child.ClassName .. ")"
	end

	local humanoid = child:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false, "no tiene Humanoid"
	end

	local head = child:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return false, "no tiene Head"
	end

	local root = child:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false, "no tiene HumanoidRootPart"
	end

	-- Avisos no bloqueantes
	if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		Logger.Warn(LOG_CATEGORY, "El MVP asume R6 y este rig no lo es", { enemy = child.Name })
	end
	if not child:FindFirstChild("Torso") then
		Logger.Warn(LOG_CATEGORY, "No tiene Torso (se esperaba un rig R6)", { enemy = child.Name })
	end

	return true, nil
end

--- Obtiene el config del Model según su Attribute EnemyType, con respaldo al tipo por defecto.
local function resolveConfig(model)
	local typeName = model:GetAttribute(ENEMY_TYPE_ATTRIBUTE)

	if typeName == nil then
		Logger.Warn(LOG_CATEGORY, "Falta el Attribute 'EnemyType'; se usa el tipo por defecto", {
			enemy = model.Name,
			default = EnemyConfig.DEFAULT_TYPE,
		})
		typeName = EnemyConfig.DEFAULT_TYPE
	elseif type(typeName) ~= "string" then
		Logger.Warn(LOG_CATEGORY, "El Attribute 'EnemyType' debe ser string; se usa el tipo por defecto", {
			enemy = model.Name,
			default = EnemyConfig.DEFAULT_TYPE,
		})
		typeName = EnemyConfig.DEFAULT_TYPE
	end

	local config = EnemyConfig.get(typeName)
	if config == nil then
		Logger.Warn(LOG_CATEGORY, "El tipo no existe en EnemyConfig; se usa el tipo por defecto", {
			enemy = model.Name,
			requested = typeName,
			default = EnemyConfig.DEFAULT_TYPE,
		})
		config = EnemyConfig.get(EnemyConfig.DEFAULT_TYPE)
	end

	assert(config ~= nil, "EnemyConfig no tiene definido el tipo por defecto")
	return config
end

--- Destruye el controller y borra la entrada del registro. Seguro de llamar varias veces.
local function releaseEntry(model)
	local entry = registry[model]
	if not entry then
		return
	end
	registry[model] = nil
	entry.destroyingConnection:Disconnect()
	entry.controller:destroy()
end

--- Devuelve true si el enemigo quedó inicializado.
local function initializeEnemy(child)
	if registry[child] then
		Logger.Warn(LOG_CATEGORY, "Ya tiene un controller; se omite para no duplicar", { enemy = child.Name })
		return false
	end

	local isValid, reason = validateModel(child)
	if not isValid then
		Logger.Warn(LOG_CATEGORY, "Enemigo omitido: " .. reason, { enemy = child.Name })
		return false
	end

	local success, errorMessage = pcall(function()
		local config = resolveConfig(child)
		local controller = EnemyController.new(child, config)

		registry[child] = {
			controller = controller,
			destroyingConnection = child.Destroying:Connect(function()
				releaseEntry(child)
			end),
		}

		controller:start()
	end)

	if not success then
		Logger.Error(LOG_CATEGORY, "El enemigo falló al inicializarse", {
			enemy = child.Name,
			err = tostring(errorMessage),
		})
		pcall(releaseEntry, child)
		return false
	end

	return true
end

local function scanEnemies()
	local folder = Workspace:WaitForChild(ENEMY_FOLDER_NAME, FOLDER_WAIT_TIMEOUT)
	if not folder then
		Logger.Warn(LOG_CATEGORY, "No se encontró la carpeta Workspace/Enemy; no se inicializa ningún enemigo", {
			timeout = FOLDER_WAIT_TIMEOUT,
		})
		return
	end

	local children = folder:GetChildren()
	if #children == 0 then
		Logger.Warn(LOG_CATEGORY, "La carpeta Workspace/Enemy está vacía; no hay enemigos que inicializar")
		return
	end

	local initializedCount = 0
	for _, child in children do
		if initializeEnemy(child) then
			initializedCount += 1
		end
	end

	Logger.Info(LOG_CATEGORY, "Escaneo finalizado", {
		initialized = initializedCount,
		skipped = #children - initializedCount,
	})
end

function EnemyService.Init()
	if initialized then
		warn("[EnemyService] Init ya estaba activo.")
		return
	end
	initialized = true

	task.spawn(function()
		local ok, err = pcall(scanEnemies)
		if not ok then
			Logger.Error(LOG_CATEGORY, "Falló el escaneo de enemigos", { err = tostring(err) })
		end
	end)
end

return EnemyService