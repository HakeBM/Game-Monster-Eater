local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local velocidadNormal = 16
local velocidadRapida = 150


local velocidadActual = velocidadNormal

local function configurarPersonaje(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.WalkSpeed = velocidadActual
end

player.CharacterAdded:Connect(configurarPersonaje)

if player.Character then
	configurarPersonaje(player.Character)
end

UserInputService.InputBegan:Connect(function(input, procesado)
	if procesado then return end

	if input.KeyCode == Enum.KeyCode.V then
		velocidadActual = velocidadActual == velocidadNormal
			and velocidadRapida
			or velocidadNormal

		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = velocidadActual
			end
		end

		print("Velocidad actual:", velocidadActual)
	end
end)