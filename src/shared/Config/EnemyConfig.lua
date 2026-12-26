--!strict
--[[
	EnemyConfig
	Propósito: parámetros de cada tipo de enemigo. Solo datos.
	Dependencias: Types.
	Interfaz pública:
		EnemyConfig.DEFAULT_TYPE: string
		EnemyConfig.get(typeName: string): Types.EnemyConfig?
	Nota: get() devuelve una copia profunda, así que modificar el config de un
	enemigo nunca afecta a otro del mismo tipo.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local DEFAULT_TYPE = "Stalker"

local CONFIGS: { [string]: Types.EnemyConfig } = {
	Stalker = {
		Name = "Stalker",

		Detection = {
			WakeRange = 50,
			Range = 40,
			LoseRange = 60,
			VisionAngle = 120,
			Interval = 0.25,
			AlertDuration = 6,
			LoseSightTime = 2.5,
		},

		Movement = {
			WalkSpeed = 10,
			ChaseSpeed = 16,
			RepathDistance = 8,
			RepathInterval = 0.5,
			WaypointSpacing = 6,
			WaypointReachedDistance = 4,
			Agent = { Radius = 3, Height = 5, CanJump = true },
		},

		Combat = {
			AttackRange = 6,
			Damage = 12,
			Cooldown = 1.5,
			ImpactMarker = "Impact",
			FallbackImpactDelay = 0.4,
			RecoveryTime = 0.5,
			HitRangeTolerance = 1.25,
		},

		AI = { InitialState = "Asleep" },

		-- "" = sin animación asignada todavía (advertencia, no error).
		Animations = {
			Idle = "",
			Walk = "",
			Run = "",
			Attack = "",
			Hit = "",
			Death = "",
		},
	},
}

local function deepCopy(original: any): any
	if type(original) ~= "table" then
		return original
	end
	local copy: { [any]: any } = {}
	for key, value in pairs(original) do
		copy[key] = deepCopy(value)
	end
	return copy
end

local EnemyConfig = {}

EnemyConfig.DEFAULT_TYPE = DEFAULT_TYPE

--- Devuelve una copia independiente del config del tipo pedido, o nil si no existe.
function EnemyConfig.get(typeName: string): Types.EnemyConfig?
	local config = CONFIGS[typeName]
	if config == nil then
		return nil
	end
	return deepCopy(config) :: Types.EnemyConfig
end

return EnemyConfig