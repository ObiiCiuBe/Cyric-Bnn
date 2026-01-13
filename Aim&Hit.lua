
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local VirtualUser = game:GetService("VirtualUser")

local Camera = Workspace.CurrentCamera
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()

--// CONFIG (CẤU HÌNH)
getgenv().Config = {
    -- CHỨC NĂNG CHÍNH
    Aimbot = true,
    Hitbox = true,
    
    -- VISUALS (HIỂN THỊ)
    Tracers = true,          -- Dây nối
    Arrows = true,           -- Mũi tên chỉ hướng
    ArrowRadius = 200,       
    
    -- SỨC MẠNH
    HitboxSize = 10,         
    Prediction = 0.155,      
    AimFOV = 500,            
    
    -- AN TOÀN (NEW)
    AntiSuspicious = true,   -- Bật chống mạng khả nghi
    TeamCheck = true,        
    
    -- PHÍM
    AimKey = Enum.UserInputType.MouseButton2,
    TargetPart = "HumanoidRootPart"
}

--// DRAWING SYSTEM
local Drawings = { Arrows = {}, Tracers = {} }

--// HÀM HỖ TRỢ CƠ BẢN
local function IsAlive(plr)
    return plr and plr.Character and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0
end

local function IsTeamMate(plr)
    if getgenv().Config.TeamCheck and plr.Team and LP.Team then
        return plr.Team == LP.Team
    end
    return false
end

local function GetRoot(char)
    return char:FindFirstChild(getgenv().Config.TargetPart) or char:FindFirstChild("HumanoidRootPart")
end

local function CreateDrawing(type)
    local obj = Drawing.new(type)
    obj.Visible = false
    if type == "Triangle" then
        obj.Filled = true
        obj.Color = Color3.fromRGB(255, 0, 0)
        obj.Thickness = 1
    elseif type == "Line" then
        obj.Color = Color3.fromRGB(255, 0, 0)
        obj.Thickness = 1.5
        obj.Transparency = 1
    end
    return obj
end

--// TÍNH GÓC MŨI TÊN
local function GetArrowCoords(rootPos)
    local cameraCFrame = Camera.CFrame
    local objectSpace = cameraCFrame:PointToObjectSpace(rootPos)
    local angle = math.atan2(objectSpace.Y, objectSpace.X)
    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local radius = getgenv().Config.ArrowRadius
    
    return Vector2.new(
        screenCenter.X + math.cos(angle) * radius,
        screenCenter.Y + math.sin(angle) * radius
    ), angle
end

local function GetClosestTarget()
    local closest, shortestDistance = nil, getgenv().Config.AimFOV
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LP and IsAlive(plr) and not IsTeamMate(plr) then
            local root = GetRoot(plr.Character)
            if root then
                local pos, onscreen = Camera:WorldToViewportPoint(root.Position)
                if onscreen then
                    local distance = (Vector2.new(pos.X, pos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
                    if distance < shortestDistance then
                        shortestDistance = distance
                        closest = plr
                    end
                end
            end
        end
    end
    return closest
end

--// ANTI-SUSPICIOUS & ANTI-AFK (FIX MẠNG KHẢ NGHI)
if getgenv().Config.AntiSuspicious then
    -- 1. Anti-AFK chuẩn (Giả lập click chuột định kỳ)
    LP.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
    
    -- 2. Giả lập tín hiệu vật lý (Tránh server phát hiện đứng yên bất thường)
    task.spawn(function()
        while task.wait(10) do
            pcall(function()
                if IsAlive(LP) then
                    local root = GetRoot(LP.Character)
                    -- Rung nhẹ velocity (mắt thường không thấy) để server biết mình còn hoạt động
                    local oldVel = root.Velocity
                    root.Velocity = Vector3.new(oldVel.X, -0.1, oldVel.Z) 
                    task.wait(0.1)
                    root.Velocity = oldVel
                end
            end)
        end
    end)
end

--// MAIN LOOP
RunService.RenderStepped:Connect(function()
    -- XỬ LÝ AIMBOT
    if getgenv().Config.Aimbot and UserInputService:IsMouseButtonPressed(getgenv().Config.AimKey) then
        local target = GetClosestTarget()
        if target then
            local root = GetRoot(target.Character)
            if root then
                -- Tính toán Prediction
                local predictedPos = root.Position + (root.Velocity * getgenv().Config.Prediction)
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, predictedPos)
            end
        end
    end

    -- XỬ LÝ VISUALS (ESP & ARROWS)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LP then
            if not Drawings.Arrows[plr] then Drawings.Arrows[plr] = CreateDrawing("Triangle") end
            if not Drawings.Tracers[plr] then Drawings.Tracers[plr] = CreateDrawing("Line") end

            local arrow = Drawings.Arrows[plr]
            local tracer = Drawings.Tracers[plr]

            if IsAlive(plr) and not IsTeamMate(plr) then
                local root = GetRoot(plr.Character)
                if root then
                    -- HITBOX EXPAND
                    if getgenv().Config.Hitbox then
                        root.Size = Vector3.new(getgenv().Config.HitboxSize, getgenv().Config.HitboxSize, getgenv().Config.HitboxSize)
                        root.Transparency = 0.7
                        root.BrickColor = BrickColor.new("Really red")
                        root.CanCollide = false
                    end

                    local pos, onscreen = Camera:WorldToViewportPoint(root.Position)
                    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

                    -- TRACERS (Khi thấy địch)
                    if onscreen and getgenv().Config.Tracers then
                        tracer.From = Vector2.new(screenCenter.X, Camera.ViewportSize.Y)
                        tracer.To = Vector2.new(pos.X, pos.Y)
                        tracer.Visible = true
                        arrow.Visible = false 
                    else
                        tracer.Visible = false
                        
                        -- ARROWS (Khi địch khuất tầm nhìn)
                        if getgenv().Config.Arrows then
                            local arrowPos, angle = GetArrowCoords(root.Position)
                            local size = 15
                            arrow.PointA = arrowPos
                            arrow.PointB = Vector2.new(arrowPos.X - size * math.cos(angle - 0.5), arrowPos.Y - size * math.sin(angle - 0.5))
                            arrow.PointC = Vector2.new(arrowPos.X - size * math.cos(angle + 0.5), arrowPos.Y - size * math.sin(angle + 0.5))
                            arrow.Visible = true
                        end
                    end
                end
            else
                arrow.Visible = false
                tracer.Visible = false
            end
        else
            if Drawings.Arrows[plr] then Drawings.Arrows[plr].Visible = false end
            if Drawings.Tracers[plr] then Drawings.Tracers[plr].Visible = false end
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if Drawings.Arrows[plr] then Drawings.Arrows[plr]:Remove(); Drawings.Arrows[plr] = nil end
    if Drawings.Tracers[plr] then Drawings.Tracers[plr]:Remove(); Drawings.Tracers[plr] = nil end
end)
