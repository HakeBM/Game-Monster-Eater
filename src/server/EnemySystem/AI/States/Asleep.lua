--!strict
--[[
	Dormido
	Propósito: enemigo inactivo. Sin pathfinding ni raycasts.
	Dependencias: Types.
	Interfaz: Types.State (stateless).
	Fase 2: esqueleto sin comportamiento. En la Fase 3 añade solo el chequeo
	barato de estímulo por distancia.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local Asleep: Types.State = {
	transitions = { "Vigilance" },
	enter = function() end,
	update = function() end,
	exit = function() end,
}

return Asleep