--!strict
--[[
	Caza
	Propósito: persecución del objetivo con pathfinding.
	Dependencias: Types.
	Interfaz: Types.State (stateless).
	Fase 2: esqueleto sin comportamiento (movimiento en la Fase 4).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

local Hunt: Types.State = {
	transitions = { "Attack", "Vigilance" },
	enter = function() end,
	update = function() end,
	exit = function() end,
}

return Hunt