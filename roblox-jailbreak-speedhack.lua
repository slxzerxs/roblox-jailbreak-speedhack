
-- Jailbreak Speedhack v1.3.1

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer

local FORCE_MULTIPLIER = 300000
local BIKE_FORCE_MULTIPLIER = 0.3
local BUGGY_FORCE_MULTIPLIER = 0.5

local SCAN_INTERVAL = 0.25
local MAX_DISTANCE = 20

local keys = {W = false, S = false}
local direction = 0

local currentVehicle
local currentForce
local currentAttachment

local connections = {}
local scanTimer = 0
local active = true

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function cleanup()
    if currentForce then
        currentForce:Destroy()
        currentForce = nil
    end

    if currentAttachment then
        currentAttachment:Destroy()
        currentAttachment = nil
    end

    currentVehicle = nil
end

local function stop()
    if not active then return end
    active = false

    cleanup()

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end

    table.clear(connections)

    keys.W = false
    keys.S = false
    direction = 0
end

local function updateDirection()
    direction = (keys.W and 1 or 0) - (keys.S and 1 or 0)
end

connect(UserInputService.InputBegan, function(input, processed)
    if processed then return end

    if input.KeyCode == Enum.KeyCode.W then
        keys.W = true
    elseif input.KeyCode == Enum.KeyCode.S then
        keys.S = true
    end

    updateDirection()
end)

connect(UserInputService.InputEnded, function(input)
    if input.KeyCode == Enum.KeyCode.W then
        keys.W = false
    elseif input.KeyCode == Enum.KeyCode.S then
        keys.S = false
    end

    updateDirection()
end)

connect(UserInputService.WindowFocusReleased, function()
    keys.W = false
    keys.S = false
    updateDirection()
end)

connect(Player.CharacterRemoving, function()
    cleanup()
end)

local function findVehicle()
    local character = Player.Character
    if not character then return nil end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not root then return nil end

    if humanoid:GetState() ~= Enum.HumanoidStateType.Seated then
        return nil
    end

    local folder = workspace:FindFirstChild("Vehicles")
    if not folder then return nil end

    local nearest
    local nearestDistance = MAX_DISTANCE

    for _, vehicle in ipairs(folder:GetChildren()) do
        if vehicle:IsA("Model") then
            local engine = vehicle:FindFirstChild("Engine")

            if engine and engine:IsA("BasePart") then
                local distance = (root.Position - engine.Position).Magnitude

                if distance < nearestDistance then
                    nearest = vehicle
                    nearestDistance = distance
                end
            end
        end
    end

    return nearest
end

local function createForce(vehicle)
    cleanup()

    local engine = vehicle:FindFirstChild("Engine")
    if not engine or not engine:IsA("BasePart") then return end

    local attachment = Instance.new("Attachment")
    attachment.Name = "SpeedhackAttachment"
    attachment.Parent = engine

    local force = Instance.new("VectorForce")
    force.Name = "SpeedhackForce"
    force.Attachment0 = attachment
    force.RelativeTo = Enum.ActuatorRelativeTo.World
    force.ApplyAtCenterOfMass = true
    force.Force = Vector3.zero
    force.Parent = engine

    currentVehicle = vehicle
    currentAttachment = attachment
    currentForce = force
end

local function getMultiplier(vehicle)
    local name = vehicle.Name:lower()

    if name:find("bike") then
        return BIKE_FORCE_MULTIPLIER
    elseif name:find("bugg") then
        return BUGGY_FORCE_MULTIPLIER
    end

    return 1
end

connect(RunService.Heartbeat, function(dt)
    if not active then return end

    scanTimer += dt

    if scanTimer >= SCAN_INTERVAL then
        scanTimer = 0

        local vehicle = findVehicle()

        if vehicle ~= currentVehicle then
            if vehicle then
                createForce(vehicle)
            else
                cleanup()
            end
        end
    end

    if not currentVehicle or not currentForce then return end

    if not currentVehicle.Parent or not currentForce.Parent then
        cleanup()
        return
    end

    local engine = currentVehicle:FindFirstChild("Engine")

    if not engine or not engine:IsA("BasePart") then
        cleanup()
        return
    end

    if direction == 0 then
        currentForce.Force = Vector3.zero
        return
    end

    local look = engine.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)

    if flat.Magnitude < 0.001 then
        currentForce.Force = Vector3.zero
        return
    end

    currentForce.Force =
        flat.Unit
        * FORCE_MULTIPLIER
        * direction
        * getMultiplier(currentVehicle)
end)
