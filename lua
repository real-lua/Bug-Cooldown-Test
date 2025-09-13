-- SIGMA @MarkOntop
-- Cooldown Bug — smaller UI + smooth drag on whole frame

--////////////////////////////////////////////////////////
-- Services
--////////////////////////////////////////////////////////
local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local StarterGui    = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")

local LocalPlayer   = Players.LocalPlayer
local PlayerGui     = LocalPlayer:WaitForChild("PlayerGui")

--////////////////////////////////////////////////////////
-- GUI Build
--////////////////////////////////////////////////////////
local UI_NAME = "CooldownBugUI"
local existing = PlayerGui:FindFirstChild(UI_NAME)
if existing then existing:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = UI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = PlayerGui

-- root frame (smaller)
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundColor3 = Color3.fromRGB(30,30,38)
root.Size = UDim2.new(0, 220, 0, 120) -- mas maliit pa
root.Position = UDim2.new(0.5, -110, 0.5, -60)
root.Parent = gui
local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 10)
rootCorner.Parent = root

-- title bar "Cooldown Bug"
local titleBar = Instance.new("TextLabel")
titleBar.Name = "TitleBar"
titleBar.Text = "Cooldown Bug"
titleBar.Font = Enum.Font.GothamBold
titleBar.TextSize = 16
titleBar.TextColor3 = Color3.fromRGB(255,255,255)
titleBar.BackgroundColor3 = Color3.fromRGB(35,35,45)
titleBar.Size = UDim2.new(1, 0, 0, 28)
titleBar.Parent = root
local tbCorner = Instance.new("UICorner")
tbCorner.CornerRadius = UDim.new(0, 10)
tbCorner.Parent = titleBar

-- "Start Bug" button
local startBtn = Instance.new("TextButton")
startBtn.Name = "StartBug"
startBtn.Text = "Start Bug"
startBtn.Font = Enum.Font.GothamSemibold
startBtn.TextSize = 15
startBtn.TextColor3 = Color3.fromRGB(255,255,255)
startBtn.BackgroundColor3 = Color3.fromRGB(70,130,180)
startBtn.Size = UDim2.new(0, 150, 0, 34)
startBtn.Position = UDim2.new(0.5, -75, 0, 42)
startBtn.Parent = root
local startCorner = Instance.new("UICorner")
startCorner.CornerRadius = UDim.new(0, 8)
startCorner.Parent = startBtn

-- status label
local statusLbl = Instance.new("TextLabel")
statusLbl.Name = "Status"
statusLbl.Text = "idle"
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 12
statusLbl.TextColor3 = Color3.fromRGB(210,210,220)
statusLbl.BackgroundTransparency = 1
statusLbl.Size = UDim2.new(1, -20, 0, 18)
statusLbl.Position = UDim2.new(0, 10, 0, 85)
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Parent = root

--////////////////////////////////////////////////////////
-- Smooth Drag (whole frame draggable)
--////////////////////////////////////////////////////////
do
    local dragging = false
    local dragInput, dragStart, startPos

    local function update(input)
        local delta = input.Position - dragStart
        local newPos = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
        TweenService:Create(root, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            Position = newPos
        }):Play()
    end

    root.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = root.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    root.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
end

--////////////////////////////////////////////////////////
-- Behavior (same)
--////////////////////////////////////////////////////////
local TARGET_PATTERN = "%d+%s*:%s*%d%d%s*[mM]"
local REPLACEMENT    = "0:15m"

local cachedLabel: TextLabel? = nil
local ancestryConn: RBXScriptConnection? = nil

local function tryResolvePetDescription()
	local petUI = PlayerGui:FindFirstChild("PetUI", true)
	if not petUI then return nil end
	local path = {"PetCard","Main","Holder","Description","Display","PET_DESCRIPTION"}
	local node = petUI
	for _, segment in ipairs(path) do
		node = node:FindFirstChild(segment)
		if not node then return nil end
	end
	if node and node:IsA("TextLabel") then return node end
end

local running = false
local renderConn: RBXScriptConnection? = nil

local function startBug()
	if running then return end
	running = true

	statusLbl.Text = "running"
	startBtn.Text = "Running..."
	startBtn.BackgroundColor3 = Color3.fromRGB(100,170,100)
	startBtn.AutoButtonColor = false
	startBtn.Active = false
	startBtn.Selectable = false

	cachedLabel = tryResolvePetDescription()
	if cachedLabel then
		if ancestryConn then ancestryConn:Disconnect() ancestryConn = nil end
		ancestryConn = cachedLabel.AncestryChanged:Connect(function(_, parent)
			if not parent then
				cachedLabel = nil
				if ancestryConn then ancestryConn:Disconnect() ancestryConn = nil end
			end
		end)
	end

	renderConn = RunService.RenderStepped:Connect(function()
		if not cachedLabel or not cachedLabel:IsDescendantOf(game) then
			cachedLabel = tryResolvePetDescription()
			if cachedLabel and not ancestryConn then
				ancestryConn = cachedLabel.AncestryChanged:Connect(function(_, parent)
					if not parent then
						cachedLabel = nil
						if ancestryConn then ancestryConn:Disconnect() ancestryConn = nil end
					end
				end)
			end
		end
		if cachedLabel then
			local text = cachedLabel.Text
			local normalized = text:gsub(TARGET_PATTERN, REPLACEMENT)
			if normalized ~= text then
				cachedLabel.Text = normalized
			end
		end
	end)
end

local function stopBug()
	if not running then return end
	running = false
	if renderConn then renderConn:Disconnect() renderConn = nil end
	if ancestryConn then ancestryConn:Disconnect() ancestryConn = nil end
end

startBtn.MouseButton1Click:Connect(startBug)

task.defer(function()
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title   = "Cooldown Bug",
			Text    = "Press Start Bug to force 0:15m,",
			Duration= 4,
		})
		StarterGui:SetCore("SendNotification", {
			Title   = "Cooldown Bug",
			Text    = "Make Sure You Did The Step To Make It Permanently",
			Duration= 4,
		})
	end)
end)

gui.AncestryChanged:Connect(function(_, parent)
	if not parent then
		stopBug()
	end
end)
