local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes")
local DialogueEvent = remotes:WaitForChild("DialogueEvent")
local ChoiceEvent = remotes:WaitForChild("ChoiceEvent")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TYPE_SPEED = 0.03
local currentToken = 0

-- GUI Principal
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DialogueUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

-- Contenedor Central
local mainFrame = Instance.new("Frame")
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.fromScale(0.5, 0.45) -- Centrado un poco hacia arriba
mainFrame.Size = UDim2.new(0.8, 0, 0, 0)
mainFrame.AutomaticSize = Enum.AutomaticSize.Y -- Hace que crezca hacia abajo según el texto
mainFrame.BackgroundTransparency = 1
mainFrame.Parent = screenGui

-- Layout vertical estricto
local mainLayout = Instance.new("UIListLayout")
mainLayout.SortOrder = Enum.SortOrder.LayoutOrder -- Fuerza el orden 1, 2, 3...
mainLayout.Padding = UDim.new(0, 15) -- Espacio entre texto y opciones
mainLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
mainLayout.Parent = mainFrame

-- Texto Principal
local textLabel = Instance.new("TextLabel")
textLabel.Name = "MainText"
textLabel.LayoutOrder = 1 -- SIEMPRE será el primero (arriba)
textLabel.Size = UDim2.new(1, 0, 0, 0)
textLabel.AutomaticSize = Enum.AutomaticSize.Y
textLabel.BackgroundTransparency = 1
textLabel.Font = Enum.Font.Garamond -- Fuente clásica
textLabel.TextSize = 30
textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
textLabel.TextStrokeTransparency = 0.3 -- Sombra para leer bien
textLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
textLabel.TextWrapped = true
textLabel.TextXAlignment = Enum.TextXAlignment.Center
textLabel.Parent = mainFrame

-- Contenedor de Opciones
local choicesFrame = Instance.new("Frame")
choicesFrame.LayoutOrder = 2 -- SIEMPRE será el segundo (abajo)
choicesFrame.Size = UDim2.new(1, 0, 0, 0)
choicesFrame.AutomaticSize = Enum.AutomaticSize.Y
choicesFrame.BackgroundTransparency = 1
choicesFrame.Parent = mainFrame

local choicesLayout = Instance.new("UIListLayout")
choicesLayout.SortOrder = Enum.SortOrder.LayoutOrder
choicesLayout.Padding = UDim.new(0, 8)
choicesLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
choicesLayout.Parent = choicesFrame

-- Flecha Indicadora (Usando fuente que soporte el símbolo)
local arrowLabel = Instance.new("TextLabel")
arrowLabel.Name = "SelectionArrow"
arrowLabel.AnchorPoint = Vector2.new(1, 0.5) -- Se ancla al lado derecho de la flecha
arrowLabel.Size = UDim2.fromOffset(50, 50)
arrowLabel.BackgroundTransparency = 1
arrowLabel.Font = Enum.Font.SourceSansBold -- Esta fuente SÍ tiene el símbolo
arrowLabel.TextSize = 42
arrowLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
arrowLabel.Text = "➤"
arrowLabel.Visible = false
arrowLabel.ZIndex = 10
arrowLabel.Parent = screenGui

-- Función para limpiar la UI
local function clearUI()
	for _, child in ipairs(choicesFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	arrowLabel.Visible = false
	textLabel.Text = ""
end

local function typewrite(label, text, choices)
	currentToken += 1
	local token = currentToken

	label.Text = text
	label.MaxVisibleGraphemes = 0

	local total = utf8.len(text) or #text
	for i = 1, total do
		if token ~= currentToken then return end
		label.MaxVisibleGraphemes = i
		task.wait(TYPE_SPEED)
	end

	if token == currentToken then
		if not choices then return end

		for index, choice in ipairs(choices) do
			-- Formato exacto: 1. ["Texto"]
			local formattedText = index .. '. ["' .. choice.text .. '"]'

			local button = Instance.new("TextButton")
			button.Size = UDim2.new(0, 0, 0, 0)
			button.AutomaticSize = Enum.AutomaticSize.XY
			button.BackgroundTransparency = 1
			button.Font = Enum.Font.Garamond
			button.TextSize = 26
			button.TextColor3 = Color3.fromRGB(255, 255, 255)
			button.TextStrokeTransparency = 0.3
			button.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			button.Text = formattedText
			button.LayoutOrder = index
			button.Parent = choicesFrame

			-- Efecto al pasar el mouse (Mueve la flecha)
			button.MouseEnter:Connect(function()
				arrowLabel.Visible = true
				-- Posiciona la flecha exactamente a la izquierda del botón
				arrowLabel.Position = UDim2.fromOffset(
					button.AbsolutePosition.X - 10, 
					button.AbsolutePosition.Y + (button.AbsoluteSize.Y / 2)
				)
				button.TextColor3 = Color3.fromRGB(255, 255, 150) -- Se ilumina un poco
			end)

			button.MouseLeave:Connect(function()
				arrowLabel.Visible = false
				button.TextColor3 = Color3.fromRGB(255, 255, 255)
			end)

			button.Activated:Connect(function()
				clearUI()
				ChoiceEvent:FireServer(index)
			end)
		end
	end
end

DialogueEvent.OnClientEvent:Connect(function(action, data)
	if action == "Show" then
		clearUI()
		task.spawn(typewrite, textLabel, data.Text, data.Choices)
	elseif action == "Close" then
		currentToken += 1
		clearUI()
	end
end)