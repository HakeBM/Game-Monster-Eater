 
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local remotesFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes")
local DialogueEvent = remotesFolder:WaitForChild("DialogueEvent")
local ChoiceEvent = remotesFolder:WaitForChild("ChoiceEvent")
local configFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local DialogueConfig = require(configFolder:WaitForChild("DialogueConfig"))
local NPCFolder = Workspace:WaitForChild("NPCs")

local DialogueService = {}
local initialized = false
local activeDialogues = {}

local function getNode(dialogueId, nodeId)
    local dialogue = DialogueConfig.Dialogues[dialogueId]

    if not dialogue then
        return nil
    end

    return dialogue.nodes[nodeId]
end

local function isNearNPC(player, npc)
    local character = player.Character

    if not character then
        return false
    end

    local playerRoot = character:FindFirstChild("HumanoidRootPart")
    local npcRoot = npc:FindFirstChild("HumanoidRootPart")

    if not playerRoot or not npcRoot then
        return false
    end

    local distance = (playerRoot.Position - npcRoot.Position).Magnitude

    return distance <= 15
end

local function sendNode(player, dialogueId, nodeId)
    local node = getNode(dialogueId, nodeId)

    if not node then
        warn("[DialogueService] No se pudo encontrar el nodo:", dialogueId, nodeId)
        activeDialogues[player] = nil
        DialogueEvent:FireClient(player, "Close")
        return
    end

    activeDialogues[player].nodeId = nodeId

    print("[DialogueService] Se envió el Dialogo:", node.speaker, node.text)

    DialogueEvent:FireClient(player, "Show", {
        DialogueId = dialogueId,
        Npc = activeDialogues[player].npc,
        Speaker = node.speaker,
        Text = node.text,
        Choices = node.choices,
    })

    if not node.choices or #node.choices == 0 then
        local session = activeDialogues[player]
        task.delay(2.5 + #node.text * 0.03, function()
            if activeDialogues[player] == session then
                activeDialogues[player] = nil
                DialogueEvent:FireClient(player, "Close")
            end
        end)
    end
end


local function startDialogue(player, npc)
    print("[DialogueService] " .. player.Name .. " está hablando con " .. npc.Name)
    if not isNearNPC(player, npc) then
        return
    end

    local dialogueId = npc:GetAttribute("DialogueId") or "Hake_start"
    local dialogue = DialogueConfig.Dialogues[dialogueId]

    if not dialogue then
        warn("[DialogueService] No se pudo encontrar el diálogo:", dialogueId)
        return
    end

    activeDialogues[player] = {
        npc = npc,
        dialogueId = dialogueId,
        nodeId = dialogue.startNode,
    }

    sendNode(player, dialogueId, dialogue.startNode)
end

local function onChoiceReceived(player, choiceIndex)
    local session = activeDialogues[player]

    if not session then
        return
    end

    if not isNearNPC(player, session.npc) then
        activeDialogues[player] = nil
        DialogueEvent:FireClient(player, "Close")
        return
    end

    if typeof(choiceIndex) ~= "number"
        or choiceIndex % 1 ~= 0
        or choiceIndex < 1 then
        return
    end

    local node = getNode(session.dialogueId, session.nodeId)

    if not node or not node.choices then
        return
    end

    local choice = node.choices[choiceIndex]

    if not choice then
        return
    end

    if choice.nextNode then
        local nextNode = getNode(session.dialogueId, choice.nextNode)

        if not nextNode then
            warn("[DialogueService] No existe el Destino:", choice.nextNode)
            activeDialogues[player] = nil
            DialogueEvent:FireClient(player, "Close")
            return
        end

        sendNode(player, session.dialogueId, choice.nextNode)
    else
        activeDialogues[player] = nil
        DialogueEvent:FireClient(player, "Close")
    end
end


local function setupNPC(npc)

    print("[DialogueService] Revisando NPC:", npc.Name)

    local root = npc:FindFirstChild("HumanoidRootPart")

    if not root then
        warn("[DialogueService] No tiene HumanoidRootPart:", npc.Name)
        return
    end

    print("[DialogueService] HumanoidRootPart encontrado:", npc.Name)

    local prompt = root:FindFirstChild("ProximityPrompt")

    if not prompt then
        warn("[DialogueService] No se encontró ProximityPrompt dentro de:", npc.Name)
        return
    end

    print("[DialogueService] ProximityPrompt encontrado:", prompt.Name)

    prompt.Triggered:Connect(function(player)

        print("[DialogueService] F detectada. Jugador:", player.Name)

        startDialogue(player, npc)

    end)

    print("[DialogueService] NPC conectado correctamente:", npc.Name)
end



function DialogueService.Init()
    if initialized then
        warn("[DialogueService] Ya se encuentra funcionando.")
        return
    end

    initialized = true

    for _, npc in ipairs(NPCFolder:GetChildren()) do
        if npc:IsA("Model") then
            setupNPC(npc)
        end
    end

    NPCFolder.ChildAdded:Connect(function(npc)
        if npc:IsA("Model") then
            setupNPC(npc)
        end
    end)

    ChoiceEvent.OnServerEvent:Connect(onChoiceReceived)

    Players.PlayerRemoving:Connect(function(player)
        activeDialogues[player] = nil
    end)

    print("[DialogueService] Iniciado Correctamente.")
end

return DialogueService
