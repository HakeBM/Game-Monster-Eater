--!strict
--[[
	EnemyController
	Propósito: dueño del ciclo de vida de UN enemigo. Guarda model y config,
	crea la StateMachine y el ÚNICO Heartbeat del enemigo, rastrea conexiones y
	las libera en destroy().
	Dependencias: Types, Logger, AI/StateMachine.
	Interfaz pública (ver Types.EnemyController):
		EnemyController.new(model, config) -> EnemyController
		:start() / :destroy() (idempotente) / :isDestroyed()
		:getModel() / :getConfig()
		:getState() / :getStateMachine()
		:getTarget() / :setTarget(player?)
		:getLastKnownPosition() / :setLastKnownPosition(position?)
	Debug (solo Studio), Attributes en el Model:
		DebugState: "Caza" = transición validada, "!Caza" = forzada. Se limpia sola.
		DebugUpdatesPerSecond: updates del último segundo (1 escritura por segundo).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Types = require(ReplicatedStorage.Shared.Types)
local Logger = require(ReplicatedStorage.Shared.Logger)

local StateMachine = require(script.Parent.AI.StateMachine)

local LOG_CATEGORY = "Enemy"
local IS_STUDIO = RunService:IsStudio()
local DEBUG_STATE_ATTRIBUTE = "DebugState"
local DEBUG_RATE_ATTRIBUTE = "DebugUpdatesPerSecond"
local DEBUG_RATE_INTERVAL = 1

local EnemyController = {}
EnemyController.__index = EnemyController

-- Estado interno (no forma parte del contrato público).
type Self = {
	_model: Model,
	_humanoid: Humanoid,
	_root: BasePart,
	_config: Types.EnemyConfig,
	_machine: Types.StateMachine?,
	_target: Player?,
	_lastKnownPosition: Vector3?,
	_tracked: { Types.Trackable },
	_started: boolean,
	_destroyed: boolean,
}

type ControllerImpl = typeof(setmetatable({} :: Self, EnemyController))

local function release(item: Types.Trackable)
	if type(item) == "thread" then
		-- pcall: cancelar el hilo que está corriendo puede fallar.
		pcall(task.cancel, item)
	else
		item:Disconnect()
	end
end

--- Crea el controller. Precondición: el Model tiene Humanoid y HumanoidRootPart
--- (EnemyService ya lo validó; aquí se afirma como defensa).
function EnemyController.new(model: Model, config: Types.EnemyConfig): Types.EnemyController
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	assert(humanoid ~= nil, "EnemyController.new: el Model no tiene Humanoid")
	assert(root ~= nil and root:IsA("BasePart"), "EnemyController.new: el Model no tiene HumanoidRootPart")

	local self: Self = {
		_model = model,
		_humanoid = humanoid,
		_root = root :: BasePart,
		_config = config,
		_machine = nil,
		_target = nil,
		_lastKnownPosition = nil,
		_tracked = {},
		_started = false,
		_destroyed = false,
	}
	return setmetatable(self, EnemyController) :: any
end

--- Registra una conexión o tarea para liberarla en destroy().
function EnemyController._track(self: ControllerImpl, item: Types.Trackable)
	if self._destroyed then
		release(item)
		return
	end
	table.insert(self._tracked, item)
end

--- Quita el control de red al servidor para evitar física errática (§12).
function EnemyController._applyNetworkOwnership(self: ControllerImpl)
	local canSet, reason = self._root:CanSetNetworkOwnership()
	if canSet then
		self._root:SetNetworkOwner(nil)
	else
		Logger.Warn(LOG_CATEGORY, "No se pudo fijar el network owner", {
			enemy = self._model.Name,
			reason = reason or "sin motivo",
		})
	end
end

--- Solo Studio: permite forzar states desde el Attribute DebugState del Model.
function EnemyController._setupDebug(self: ControllerImpl, machine: Types.StateMachine)
	local model = self._model
	if model:GetAttribute(DEBUG_STATE_ATTRIBUTE) == nil then
		model:SetAttribute(DEBUG_STATE_ATTRIBUTE, "") -- visible en Properties
	end

	self:_track(model:GetAttributeChangedSignal(DEBUG_STATE_ATTRIBUTE):Connect(function()
		local value = model:GetAttribute(DEBUG_STATE_ATTRIBUTE)
		if type(value) ~= "string" or value == "" then
			return
		end
		-- Se limpia antes de actuar para poder repetir el mismo valor.
		model:SetAttribute(DEBUG_STATE_ATTRIBUTE, "")
		if string.sub(value, 1, 1) == "!" then
			machine:_debugSetState(string.sub(value, 2))
		else
			machine:setState(value)
		end
	end))
end

--- Crea la máquina, entra al state inicial y abre el ÚNICO Heartbeat (§6).
function EnemyController._startAI(self: ControllerImpl)
	local machine: Types.StateMachine = StateMachine.new(self :: any)

	local initialState = self._config.AI.InitialState
	if not machine:hasState(initialState) then
		machine:destroy()
		error(
			`{self._model.Name}: AI.InitialState '{initialState}' no existe o no se cargó correctamente (revisa EnemyConfig y las advertencias de AI/States)`
		)
	end

	self._machine = machine
	machine:setState(initialState)

	if IS_STUDIO then
		self:_setupDebug(machine)
	end

	local frames, elapsed = 0, 0
	self:_track(RunService.Heartbeat:Connect(function(dt: number)
		machine:update(dt)
		if IS_STUDIO then
			frames += 1
			elapsed += dt
			if elapsed >= DEBUG_RATE_INTERVAL then
				self._model:SetAttribute(DEBUG_RATE_ATTRIBUTE, math.floor(frames / elapsed + 0.5))
				frames, elapsed = 0, 0
			end
		end
	end))
end

function EnemyController.start(self: ControllerImpl)
	if self._destroyed or self._started then
		return
	end
	self._started = true

	if self._humanoid.Health <= 0 then
		Logger.Warn(LOG_CATEGORY, "El enemigo ya está muerto al iniciar; no se activa el controller", {
			enemy = self._model.Name,
		})
		self:destroy()
		return
	end

	self:_track(self._humanoid.Died:Connect(function()
		self:destroy()
	end))

	self:_applyNetworkOwnership()
	self:_startAI()

	Logger.Count(LOG_CATEGORY, "Initialized")
	Logger.Info(LOG_CATEGORY, "EnemyController initialized: " .. self._model.Name)
end

--- Libera todo. Idempotente. La limpieza se completa aunque falle el exit del
--- state; el error se relanza al final.
function EnemyController.destroy(self: ControllerImpl)
	if self._destroyed then
		return
	end
	self._destroyed = true

	local machineOk = true
	local machineError: any = nil
	local machine = self._machine
	if machine ~= nil then
		machineOk, machineError = pcall(machine.destroy, machine)
	end
	self._machine = nil

	local tracked = self._tracked
	self._tracked = {}
	for index = #tracked, 1, -1 do -- orden inverso al de registro
		release(tracked[index])
	end

	self._target = nil
	self._lastKnownPosition = nil

	Logger.Count(LOG_CATEGORY, "Destroyed")
	Logger.Info(LOG_CATEGORY, "EnemyController destruido: " .. self._model.Name)

	if not machineOk then
		error(machineError, 0)
	end
end

function EnemyController.isDestroyed(self: ControllerImpl): boolean
	return self._destroyed
end

function EnemyController.getModel(self: ControllerImpl): Model
	return self._model
end

function EnemyController.getConfig(self: ControllerImpl): Types.EnemyConfig
	return self._config
end

function EnemyController.getState(self: ControllerImpl): string?
	local machine = self._machine
	if machine == nil then
		return nil
	end
	return machine:getCurrent()
end

function EnemyController.getStateMachine(self: ControllerImpl): Types.StateMachine?
	return self._machine
end

function EnemyController.getTarget(self: ControllerImpl): Player?
	return self._target
end

function EnemyController.setTarget(self: ControllerImpl, player: Player?)
	self._target = player
end

function EnemyController.getLastKnownPosition(self: ControllerImpl): Vector3?
	return self._lastKnownPosition
end

function EnemyController.setLastKnownPosition(self: ControllerImpl, position: Vector3?)
	self._lastKnownPosition = position
end

return EnemyController