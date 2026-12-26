--!strict
--[[
	Ataque
	Propósito: ciclo de ataque (animación, ventana de impacto, daño, recuperación).
	Dependencias: Types.
	Interfaz: Types.State (stateless).
	Fase 2: esqueleto sin comportamiento (combate en la Fase 5).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local Attack: Types.State = {
	transitions = { "Hunt", "Vigilance" },
	enter = function() end,
	update = function() end,
	exit = function() end,
}

return Attack