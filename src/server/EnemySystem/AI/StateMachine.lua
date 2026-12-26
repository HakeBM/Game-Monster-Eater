--!strict
--[[
	StateMachine
	Propósito: guarda el state actual de UN enemigo, valida transiciones y llama
	a enter/update/exit de los States.
	Dependencias: Types, Logger, carpeta hermana States/ (un ModuleScript por state).
	Interfaz pública (ver Types.StateMachine):
		StateMachine.new(controller) -> StateMachine
		:setState(name) / :update(dt) / :getCurrent() / :hasState(name) / :destroy()
		:_debugSetState(name)  -- solo Studio
	Reglas:
	- Los States son stateless; se cargan una vez y se comparten entre enemigos.
	- setState durante enter/exit/update se encola (gana la última) y se aplica al
	  terminar. El tope de 8 transiciones es por cascada.
	- Tras destroy(), setState es no-op silencioso.
	- Un error en enter/exit se registra y se relanza (no se silencia).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Types = require(ReplicatedStorage.Shared.Types)
local Logger = require(ReplicatedStorage.Shared.Logger)

local LOG_CATEGORY = "Enemy"
local MAX_CASCADE = 8
local STATE_METHODS = { "enter", "update", "exit" }

type LoadedState = {
	state: Types.State,
	allowed: { [string]: boolean },
}

local StateMachine = {}
StateMachine.__index = StateMachine

type Self = {
	_controller: Types.EnemyController,
	_states: { [string]: LoadedState },
	_current: string?,
	_pending: string?,
	_processing: boolean,
	_destroyed: boolean,
	_warnedNoState: boolean,
}

type MachineImpl = typeof(setmetatable({} :: Self, StateMachine))

-- Caché de States (stateless): se cargan una sola vez por servidor.
local sharedStates: { [string]: LoadedState }? = nil

--- Devuelve los nombres de métodos/campos que le faltan al módulo de un State.
local function findMissing(value: any): { string }
	if type(value) ~= "table" then
		return { "enter", "update", "exit", "transitions" }
	end
	local missing: { string } = {}
	for _, methodName in STATE_METHODS do
		if type(value[methodName]) ~= "function" then
			table.insert(missing, methodName)
		end
	end
	if type(value.transitions) ~= "table" then
		table.insert(missing, "transitions")
	end
	return missing
end

local function loadStates(): { [string]: LoadedState }
	local loaded: { [string]: LoadedState } = {}
	local folder = (script.Parent :: Instance):FindFirstChild("States")
	if folder == nil then
		Logger.Warn(LOG_CATEGORY, "No existe la carpeta AI/States; no se cargó ningún state")
		return loaded
	end

	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			local requireOk, value = pcall(require, child)
			if not requireOk then
				Logger.Warn(LOG_CATEGORY, `State {child.Name} no se pudo cargar: {tostring(value)}`)
			else
				local missing = findMissing(value)
				if #missing > 0 then
					Logger.Warn(LOG_CATEGORY, `State {child.Name} tiene métodos faltantes: {table.concat(missing, ", ")}`)
				else
					local allowed: { [string]: boolean } = {}
					for _, target in value.transitions do
						allowed[target] = true
					end
					loaded[child.Name] = { state = value, allowed = allowed }
				end
			end
		end
	end
	return loaded
end

local function enemyName(self: MachineImpl): string
	return self._controller:getModel().Name
end

function StateMachine.new(controller: Types.EnemyController): Types.StateMachine
	local states = sharedStates or loadStates()
	sharedStates = states

	local self: Self = {
		_controller = controller,
		_states = states,
		_current = nil,
		_pending = nil,
		_processing = false,
		_destroyed = false,
		_warnedNoState = false,
	}
	return setmetatable(self, StateMachine) :: any
end

function StateMachine.hasState(self: MachineImpl, name: string): boolean
	return self._states[name] ~= nil
end

function StateMachine.getCurrent(self: MachineImpl): string?
	return self._current
end

--- Ejecuta enter/exit. Si falla: lo registra con contexto y relanza el error.
function StateMachine._callHook(
	self: MachineImpl,
	stateName: string,
	hookName: string,
	hook: (Types.EnemyController) -> ()
)
	local ok, err = pcall(hook, self._controller)
	if not ok then
		Logger.Error(LOG_CATEGORY, `{enemyName(self)}: error en {hookName} de {stateName}: {tostring(err)}`)
		error(err, 0)
	end
end

--- Aplica UNA transición. Valida salvo que sea forzada (debug).
function StateMachine._apply(self: MachineImpl, name: string, forced: boolean)
	local target = self._states[name]
	if target == nil then
		Logger.Warn(LOG_CATEGORY, `{enemyName(self)}: estado desconocido '{name}'`)
		return
	end

	local current = self._current
	if current == name then
		return
	end

	if current ~= nil then
		local from = self._states[current]
		if from ~= nil then
			if not forced and not from.allowed[name] then
				Logger.Warn(LOG_CATEGORY, `{enemyName(self)}: transición no permitida: {current} -> {name}`)
				return
			end
			self:_callHook(current, "exit", from.state.exit)
		end
	end

	self._current = name
	local suffix = if forced then " (forzado)" else ""
	Logger.Info(LOG_CATEGORY, `{enemyName(self)}: {current or "(inicio)"} -> {name}{suffix}`)
	self:_callHook(name, "enter", target.state.enter)
end

--- Procesa una cascada: la transición pedida más las que se encolen. Tope por cascada.
function StateMachine._run(self: MachineImpl, first: string, forced: boolean)
	self._processing = true
	local ok, err = pcall(function()
		local name: string? = first
		local isForced = forced
		local applied = 0
		while name ~= nil and not self._destroyed do
			if applied >= MAX_CASCADE then
				Logger.Warn(
					LOG_CATEGORY,
					`{enemyName(self)}: tope de {MAX_CASCADE} transiciones encadenadas alcanzado; se descartan las pendientes`
				)
				break
			end
			applied += 1
			self:_apply(name, isForced)
			isForced = false
			name = self._pending
			self._pending = nil
		end
	end)
	-- Se restablece siempre, incluso si un enter/exit falló, para no dejar la máquina bloqueada.
	self._processing = false
	self._pending = nil
	if not ok then
		error(err, 0)
	end
end

function StateMachine.setState(self: MachineImpl, name: string)
	if self._destroyed then
		return
	end
	if self._processing then
		self._pending = name
		return
	end
	self:_run(name, false)
end

--- Solo debug. Salta la validación de transiciones. Falla fuera de Studio.
function StateMachine._debugSetState(self: MachineImpl, name: string)
	assert(RunService:IsStudio(), "StateMachine._debugSetState solo se permite en Studio")
	if self._destroyed then
		return
	end
	if self._processing then
		Logger.Warn(LOG_CATEGORY, `{enemyName(self)}: _debugSetState ignorado durante una transición`)
		return
	end
	self:_run(name, true)
end

function StateMachine.update(self: MachineImpl, dt: number)
	if self._destroyed then
		return
	end

	local current = self._current
	local loaded = if current ~= nil then self._states[current] else nil
	if loaded == nil then
		if not self._warnedNoState then
			self._warnedNoState = true
			Logger.Warn(LOG_CATEGORY, `{enemyName(self)}: update sin state actual; no se hace nada`)
		end
		return
	end

	-- setState dentro del update se encola; se aplica al terminar.
	self._processing = true
	local ok, err = pcall(loaded.state.update, dt, self._controller)
	self._processing = false

	local pending = self._pending
	self._pending = nil
	if not ok then
		error(err, 0)
	end
	if pending ~= nil then
		self:_run(pending, false)
	end
end

--- Idempotente. Ejecuta el exit del state actual y descarta lo encolado.
function StateMachine.destroy(self: MachineImpl)
	if self._destroyed then
		return
	end
	self._destroyed = true
	self._pending = nil

	local current = self._current
	self._current = nil
	if current == nil then
		return
	end
	local loaded = self._states[current]
	if loaded == nil then
		return
	end

	Logger.Info(LOG_CATEGORY, `{enemyName(self)}: {current} -> (fin)`)
	self:_callHook(current, "exit", loaded.state.exit)
end

return StateMachine