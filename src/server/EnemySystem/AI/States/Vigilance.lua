--!strict
--[[
	Vigilancia
	Propósito: enemigo alerta. Busca jugadores cercanos y evalúa visibilidad.
	Dependencias: Types.
	Interfaz: Types.State (stateless).
	Fase 2: esqueleto sin comportamiento (percepción en la Fase 3).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local Vigilance: Types.State = {
	transitions = { "Hunt", "Asleep" },
	enter = function() end,
	update = function() end,
	exit = function() end,
}

return Vigilance