local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local C_BLACK = Color3.fromRGB(10, 10, 12)
local C_BTN = Color3.fromRGB(32, 32, 38)
local C_WHITE = Color3.fromRGB(255, 255, 255)
local C_ORANGE = Color3.fromRGB(255, 159, 10)
local C_GRAY = Color3.fromRGB(145, 145, 152)

local BAR_H = 30
local NOTCH_RADIUS = 16
local DM_DURATION = 10

local isDestroyed = false
local dmState = { active = false, sender = "", count = 0, token = 0 }

local function styleText(inst, color)
	inst.TextColor3 = color or C_WHITE
	inst.TextTransparency = 0
	inst.TextStrokeTransparency = 1
	pcall(function() inst.AutoLocalize = false end)
	return inst
end

local function trimFront(str, maxLen)
	str = tostring(str or "")
	if #str <= maxLen then return str end
	return "..." .. string.sub(str, #str - (maxLen - 3) + 1)
end

pcall(function()
	local old = playerGui:FindFirstChild("ValentineDmTestDock")
	if old then old:Destroy() end
end)

local function getDockWidth()
	local cam = Workspace.CurrentCamera
	local vpW = (cam and cam.ViewportSize.X > 0) and cam.ViewportSize.X or 1280
	return math.clamp(math.floor(vpW * 0.48), 340, math.max(340, vpW - 24))
end

local gui = Instance.new("ScreenGui")
gui.Name = "ValentineDmTestDock"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.AutoLocalize = false end)
gui.Parent = playerGui

local dock = Instance.new("Frame")
dock.Name = "TopNotch"
dock.AnchorPoint = Vector2.new(0.5, 0)
dock.Position = UDim2.new(0.5, 0, 0, 0)
dock.Size = UDim2.fromOffset(getDockWidth(), BAR_H)
dock.BackgroundColor3 = C_BLACK
dock.BackgroundTransparency = 0
dock.BorderSizePixel = 0
dock.ClipsDescendants = true
dock.ZIndex = 2
dock.Parent = gui

Instance.new("UICorner", dock).CornerRadius = UDim.new(0, NOTCH_RADIUS)

local topEdgeFix = Instance.new("Frame")
topEdgeFix.Name = "TopEdgeFix"
topEdgeFix.Position = UDim2.fromOffset(0, 0)
topEdgeFix.Size = UDim2.new(1, 0, 0, NOTCH_RADIUS)
topEdgeFix.BackgroundColor3 = C_BLACK
topEdgeFix.BackgroundTransparency = 0
topEdgeFix.BorderSizePixel = 0
topEdgeFix.Active = false
topEdgeFix.ZIndex = 3
topEdgeFix.Parent = dock

local metricLbl = styleText(Instance.new("TextLabel"), C_WHITE)
metricLbl.Position = UDim2.fromOffset(12, 0)
metricLbl.Size = UDim2.fromOffset(116, BAR_H)
metricLbl.BackgroundTransparency = 1
metricLbl.Text = "0ms    0"
metricLbl.TextSize = 10
metricLbl.Font = Enum.Font.GothamBold
metricLbl.TextXAlignment = Enum.TextXAlignment.Left
metricLbl.ZIndex = 6
metricLbl.Parent = dock

local centerBtn = styleText(Instance.new("TextButton"), C_GRAY)
centerBtn.Name = "DmCenterStatus"
centerBtn.AnchorPoint = Vector2.new(0.5, 0.5)
centerBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
centerBtn.Size = UDim2.new(0.44, 0, 0, BAR_H - 8)
centerBtn.BackgroundColor3 = C_BTN
centerBtn.BackgroundTransparency = 1
centerBtn.BorderSizePixel = 0
centerBtn.Text = "none"
centerBtn.TextSize = 10
centerBtn.Font = Enum.Font.GothamBold
centerBtn.TextTruncate = Enum.TextTruncate.AtEnd
centerBtn.Active = true
centerBtn.ZIndex = 10
centerBtn.Parent = dock
Instance.new("UICorner", centerBtn).CornerRadius = UDim.new(0, 7)

local function refreshCenter()
	if dmState.active and dmState.count > 0 then
		centerBtn.BackgroundTransparency = 0
		centerBtn.TextColor3 = C_ORANGE
		centerBtn.Text = string.format("(%s) MS (%d)", trimFront(dmState.sender, 10), dmState.count)
	else
		centerBtn.BackgroundTransparency = 1
		centerBtn.TextColor3 = C_GRAY
		centerBtn.Text = "none"
	end
end

local function triggerDm(sender)
	dmState.active = true
	dmState.sender = tostring(sender or "user")
	dmState.count += 1
	dmState.token += 1
	local myToken = dmState.token
	refreshCenter()

	task.delay(DM_DURATION, function()
		if dmState.token == myToken then
			dmState.active = false
			dmState.count = 0
			dmState.sender = ""
			refreshCenter()
		end
	end)
end

local function getPingMs()
	local ping = 0
	pcall(function()
		local item = Stats.Network.ServerStatsItem["Data Ping"]
		if item and item.GetValue then
			ping = math.floor(tonumber(item:GetValue()) or 0)
		end
	end)
	if ping <= 0 then
		pcall(function()
			ping = math.floor((player:GetNetworkPing() or 0) * 1000)
		end)
	end
	return math.max(0, ping)
end

local function refreshMetrics()
	if isDestroyed or not dock.Parent then return end
	local ok, list = pcall(function() return Players:GetPlayers() end)
	local count = (ok and type(list) == "table") and #list or 0
	metricLbl.Text = string.format("%dms    %d", getPingMs(), count)
end

local function isPrivateChannel(msg)
	local ch = msg and msg.TextChannel
	local name = string.lower(tostring(ch and ch.Name or ""))
	if string.find(name, "whisper", 1, true)
		or string.find(name, "dm", 1, true)
		or string.find(name, "private", 1, true)
		or string.find(name, "rbxwhisper", 1, true) then
		return true
	end
	return false
end

pcall(function()
	local msgEv = TextChatService:FindFirstChild("MessageReceived")
	if msgEv and msgEv.Connect then
		msgEv:Connect(function(msg)
			if not msg or not msg.TextSource or msg.TextSource.UserId == player.UserId then return end
			if isPrivateChannel(msg) then
				triggerDm(msg.TextSource.Name)
			end
		end)
	end
end)

pcall(function()
	local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
	local onMsg = ev and ev:FindFirstChild("OnMessageDoneFiltering")
	if onMsg and onMsg:IsA("RemoteEvent") then
		onMsg.OnClientEvent:Connect(function(data)
			if type(data) == "table" and tonumber(data.SpeakerUserId) ~= player.UserId then
				local ch = string.lower(tostring(data.ChannelName or data.OriginalChannel or ""))
				if string.find(ch, "whisper", 1, true) or string.find(ch, "dm", 1, true) then
					triggerDm(data.FromSpeaker)
				end
			end
		end)
	end
end)

centerBtn.Activated:Connect(function()
	if dmState.active then
		dmState.active = false
		dmState.count = 0
		dmState.sender = ""
		dmState.token += 1
		refreshCenter()
	end
end)

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	if isDestroyed then return end
	acc += dt
	if acc >= 0.4 then
		acc = 0
		refreshMetrics()
	end
end)

refreshMetrics()
refreshCenter()
