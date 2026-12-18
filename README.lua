local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local G = (type(getgenv) == "function" and getgenv()) or _G
if G.ValentineUI and G.ValentineUI.Destroy then
	pcall(function() G.ValentineUI.Destroy() end)
end

local C_BLACK = Color3.fromRGB(0, 0, 0)
local C_PANEL = Color3.fromRGB(28, 28, 30)
local C_BTN_HI = Color3.fromRGB(62, 62, 66)
local C_DARK_GRAY = Color3.fromRGB(62, 62, 66)
local C_BORDER = Color3.fromRGB(72, 72, 78)
local C_DANGER = Color3.fromRGB(175, 34, 28)
local C_RED_PING = Color3.fromRGB(255, 69, 58)
local C_YELLOW = Color3.fromRGB(255, 214, 10)
local C_WHITE = Color3.fromRGB(255, 255, 255)
local C_ORANGE = Color3.fromRGB(255, 159, 10)
local C_GRAY = Color3.fromRGB(142, 142, 148)
local C_ONLINE = Color3.fromRGB(74, 222, 128)

local DOCK_TRANSPARENCY = 0
local BAR_H = math.round(30 * 1.15)
local MENU_GAP = 4
local NOTCH_RADIUS = 16
local TOP_ACTION_H = 36
local SEARCH_H = 26

for _, name in ipairs({ "ValentineDmTestDock", "ValentineMenuGui", "ValentineLogoToggle", "ValentineMacDock" }) do
	for _, root in ipairs({ playerGui, CoreGui }) do
		pcall(function()
			local old = root:FindFirstChild(name)
			if old then old:Destroy() end
		end)
	end
end

local blurConn
pcall(function()
	for _, inst in ipairs(Lighting:GetDescendants()) do
		if inst:IsA("BlurEffect") then inst.Enabled = false end
	end
	blurConn = Lighting.DescendantAdded:Connect(function(inst)
		if inst:IsA("BlurEffect") then inst.Enabled = false end
	end)
end)

local function getViewport()
	local cam = Workspace.CurrentCamera
	if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then
		return cam.ViewportSize
	end
	return Vector2.new(1280, 720)
end

local function getDockWidth()
	local vp = getViewport()
	return math.clamp(math.floor(vp.X * 0.48), 340, math.max(340, vp.X - 24))
end

local function getMenuHeight()
	local vp = getViewport()
	return math.clamp(vp.Y - (BAR_H + MENU_GAP + 74), 220, 440)
end

local function styleText(inst, color)
	inst.TextColor3 = color or C_WHITE
	inst.TextTransparency = 0
	inst.TextStrokeTransparency = 1
	pcall(function() inst.AutoLocalize = false end)
	return inst
end

local function addBorder(inst, color, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or C_BORDER
	s.Thickness = 1
	s.Transparency = transparency or 0.35
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

-- [1] 상단 노치
local gui = Instance.new("ScreenGui")
gui.Name = "ValentineDmTestDock"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 199
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.AutoLocalize = false end)
gui.Parent = playerGui

local dock = Instance.new("Frame")
dock.Name = "TopNotch"
dock.AnchorPoint = Vector2.new(0.5, 0)
dock.Position = UDim2.new(0.5, 0, 0, 0)
dock.Size = UDim2.fromOffset(getDockWidth(), BAR_H)
dock.BackgroundColor3 = C_BLACK
dock.BackgroundTransparency = DOCK_TRANSPARENCY
dock.BorderSizePixel = 0
dock.ClipsDescendants = true
dock.ZIndex = 2
dock.Parent = gui
Instance.new("UICorner", dock).CornerRadius = UDim.new(0, NOTCH_RADIUS)

local topEdgeFix = Instance.new("Frame")
topEdgeFix.Size = UDim2.new(1, 0, 0, NOTCH_RADIUS)
topEdgeFix.BackgroundColor3 = C_BLACK
topEdgeFix.BackgroundTransparency = DOCK_TRANSPARENCY
topEdgeFix.BorderSizePixel = 0
topEdgeFix.Active = false
topEdgeFix.ZIndex = 3
topEdgeFix.Parent = dock

local pingLbl = styleText(Instance.new("TextLabel"), C_WHITE)
pingLbl.Position = UDim2.fromOffset(12, 0)
pingLbl.Size = UDim2.fromOffset(58, BAR_H)
pingLbl.BackgroundTransparency = 1
pingLbl.Text = "0ms"
pingLbl.TextSize = 10
pingLbl.Font = Enum.Font.GothamBold
pingLbl.TextXAlignment = Enum.TextXAlignment.Left
pingLbl.ZIndex = 6
pingLbl.Parent = dock

local countMetricLbl = styleText(Instance.new("TextLabel"), C_WHITE)
countMetricLbl.Position = UDim2.fromOffset(72, 0)
countMetricLbl.Size = UDim2.fromOffset(44, BAR_H)
countMetricLbl.BackgroundTransparency = 1
countMetricLbl.Text = "0"
countMetricLbl.TextSize = 10
countMetricLbl.Font = Enum.Font.GothamBold
countMetricLbl.TextXAlignment = Enum.TextXAlignment.Left
countMetricLbl.ZIndex = 6
countMetricLbl.Parent = dock

local centerBtn = styleText(Instance.new("TextButton"), C_GRAY)
centerBtn.Name = "DmCenterStatus"
centerBtn.AnchorPoint = Vector2.new(0.5, 0.5)
centerBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
centerBtn.Size = UDim2.new(0.46, 0, 0, BAR_H - 8)
centerBtn.BackgroundColor3 = C_BLACK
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

local expandBtn = styleText(Instance.new("TextButton"), C_BLACK)
expandBtn.Name = "ExpandButton"
expandBtn.AnchorPoint = Vector2.new(1, 0.5)
expandBtn.Position = UDim2.new(1, -6, 0.5, 0)
expandBtn.Size = UDim2.fromOffset(58, BAR_H - 6)
expandBtn.BackgroundColor3 = C_WHITE
expandBtn.BackgroundTransparency = DOCK_TRANSPARENCY
expandBtn.BorderSizePixel = 0
expandBtn.Text = "+"
expandBtn.TextSize = 14
expandBtn.Font = Enum.Font.GothamBold
expandBtn.Active = true
expandBtn.ZIndex = 20
expandBtn.Parent = dock
Instance.new("UICorner", expandBtn).CornerRadius = UDim.new(0, 8)

-- [2] 확장 메뉴
local menuGui = Instance.new("ScreenGui")
menuGui.Name = "ValentineMenuGui"
menuGui.ResetOnSpawn = false
menuGui.IgnoreGuiInset = true
menuGui.DisplayOrder = 205
menuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
menuGui.Enabled = true
pcall(function() menuGui.AutoLocalize = false end)
menuGui.Parent = playerGui

local menuWindow = Instance.new("Frame")
menuWindow.Name = "MenuWindow"
menuWindow.AnchorPoint = Vector2.new(0.5, 0)
menuWindow.Position = UDim2.new(0.5, 0, 0, BAR_H + MENU_GAP)
menuWindow.Size = UDim2.fromOffset(getDockWidth(), 0)
menuWindow.BackgroundColor3 = C_BLACK
menuWindow.BackgroundTransparency = DOCK_TRANSPARENCY
menuWindow.BorderSizePixel = 0
menuWindow.ClipsDescendants = true
menuWindow.Visible = false
menuWindow.ZIndex = 2
menuWindow.Parent = menuGui
Instance.new("UICorner", menuWindow).CornerRadius = UDim.new(0, NOTCH_RADIUS)
local menuStroke = addBorder(menuWindow, C_BORDER, 0.45)
menuStroke.Enabled = false

local menuBody = Instance.new("Frame")
menuBody.Name = "MenuBody"
menuBody.Position = UDim2.fromOffset(12, 12)
menuBody.Size = UDim2.new(1, -24, 1, -24)
menuBody.BackgroundTransparency = 1
menuBody.ZIndex = 5
menuBody.Parent = menuWindow

-- [2-A] 2x2 허브
local hubFrame = Instance.new("Frame")
hubFrame.Name = "MainHubFrame"
hubFrame.Size = UDim2.fromScale(1, 1)
hubFrame.BackgroundTransparency = 1
hubFrame.ZIndex = 6
hubFrame.Parent = menuBody

local hubGrid = Instance.new("UIGridLayout")
hubGrid.CellPadding = UDim2.fromOffset(10, 10)
hubGrid.SortOrder = Enum.SortOrder.LayoutOrder
hubGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
hubGrid.VerticalAlignment = Enum.VerticalAlignment.Center
hubGrid.Parent = hubFrame

local hubPad = Instance.new("UIPadding")
hubPad.PaddingTop = UDim.new(0, 16)
hubPad.PaddingBottom = UDim.new(0, 16)
hubPad.PaddingLeft = UDim.new(0, 6)
hubPad.PaddingRight = UDim.new(0, 6)
hubPad.Parent = hubFrame

local function makeHubBox(title, order, accent)
	local box = styleText(Instance.new("TextButton"), accent or C_WHITE)
	box.Name = "Hub_" .. title
	box.LayoutOrder = order
	box.BackgroundColor3 = C_PANEL
	box.BorderSizePixel = 0
	box.Text = title
	box.TextSize = 15
	box.Font = Enum.Font.GothamBold
	box.ZIndex = 7
	box.Parent = hubFrame
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
	addBorder(box, C_BORDER, 0.35)
	return box
end

local hubPlayerBtn = makeHubBox("PLAYER", 1, C_WHITE)
local hubSetBtn = makeHubBox("SET", 2, C_WHITE)
local hubChatBtn = makeHubBox("CHAT", 3, C_ORANGE)
local hubSoonBtn = makeHubBox("Soon", 4, C_GRAY)

local function syncHubSizes()
	local w = math.max(240, hubFrame.AbsoluteSize.X - 24)
	local h = math.max(140, hubFrame.AbsoluteSize.Y - 44)
	hubGrid.CellSize = UDim2.fromOffset(math.floor((w - 10) * 0.5), math.floor((h - 10) * 0.5))
end
hubFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncHubSizes)

local subHeader = Instance.new("Frame")
subHeader.Visible = false
subHeader.Size = UDim2.new(1, 0, 0, 26)
subHeader.BackgroundTransparency = 1
subHeader.ZIndex = 10
subHeader.Parent = menuBody

local backToHubBtn = styleText(Instance.new("TextButton"), C_ORANGE)
backToHubBtn.Size = UDim2.fromOffset(32, 24)
backToHubBtn.BackgroundTransparency = 1
backToHubBtn.Text = "<"
backToHubBtn.TextSize = 18
backToHubBtn.Font = Enum.Font.GothamBold
backToHubBtn.TextXAlignment = Enum.TextXAlignment.Left
backToHubBtn.ZIndex = 11
backToHubBtn.Parent = subHeader

local subTitleLbl = styleText(Instance.new("TextLabel"), C_GRAY)
subTitleLbl.AnchorPoint = Vector2.new(1, 0)
subTitleLbl.Position = UDim2.new(1, 0, 0, 0)
subTitleLbl.Size = UDim2.new(0.6, 0, 1, 0)
subTitleLbl.BackgroundTransparency = 1
subTitleLbl.TextSize = 11
subTitleLbl.Font = Enum.Font.GothamBold
subTitleLbl.TextXAlignment = Enum.TextXAlignment.Right
subTitleLbl.ZIndex = 11
subTitleLbl.Parent = subHeader

-- [2-B] SET 패널
local setPanel = Instance.new("Frame")
setPanel.Visible = false
setPanel.Position = UDim2.fromOffset(0, 32)
setPanel.Size = UDim2.new(1, 0, 1, -32)
setPanel.BackgroundTransparency = 1
setPanel.ZIndex = 6
setPanel.Parent = menuBody

local delSelectedBtn = styleText(Instance.new("TextButton"), C_WHITE)
delSelectedBtn.Size = UDim2.new(0.22, -4, 0, TOP_ACTION_H)
delSelectedBtn.BackgroundColor3 = C_DARK_GRAY
delSelectedBtn.Text = "DEL ITEM"
delSelectedBtn.TextSize = 9
delSelectedBtn.Font = Enum.Font.GothamBold
delSelectedBtn.ZIndex = 7
delSelectedBtn.Parent = setPanel
Instance.new("UICorner", delSelectedBtn).CornerRadius = UDim.new(0, 8)

local rightSplitHolder = Instance.new("Frame")
rightSplitHolder.Position = UDim2.new(0.22, 2, 0, 0)
rightSplitHolder.Size = UDim2.new(0.78, -2, 0, TOP_ACTION_H)
rightSplitHolder.BackgroundTransparency = 1
rightSplitHolder.ZIndex = 7
rightSplitHolder.Parent = setPanel

local copyLoaderBtn = styleText(Instance.new("TextButton"), C_WHITE)
copyLoaderBtn.Size = UDim2.new(1/3, -4, 1, 0)
copyLoaderBtn.BackgroundColor3 = C_PANEL
copyLoaderBtn.Text = "COPY"
copyLoaderBtn.TextSize = 9
copyLoaderBtn.Font = Enum.Font.GothamBold
copyLoaderBtn.ZIndex = 8
copyLoaderBtn.Parent = rightSplitHolder
Instance.new("UICorner", copyLoaderBtn).CornerRadius = UDim.new(0, 8)

local rejoinBtn = styleText(Instance.new("TextButton"), C_WHITE)
rejoinBtn.Position = UDim2.new(1/3, 2, 0, 0)
rejoinBtn.Size = UDim2.new(1/3, -4, 1, 0)
rejoinBtn.BackgroundColor3 = C_DANGER
rejoinBtn.Text = "REJOIN"
rejoinBtn.TextSize = 9
rejoinBtn.Font = Enum.Font.GothamBold
rejoinBtn.ZIndex = 8
rejoinBtn.Parent = rightSplitHolder
Instance.new("UICorner", rejoinBtn).CornerRadius = UDim.new(0, 8)

local autoPickupBtn = styleText(Instance.new("TextButton"), C_GRAY)
autoPickupBtn.Position = UDim2.new(2/3, 4, 0, 0)
autoPickupBtn.Size = UDim2.new(1/3, -4, 1, 0)
autoPickupBtn.BackgroundColor3 = C_BLACK
autoPickupBtn.Text = "AUTO: OFF"
autoPickupBtn.TextSize = 9
autoPickupBtn.Font = Enum.Font.GothamBold
autoPickupBtn.ZIndex = 8
autoPickupBtn.Parent = rightSplitHolder
Instance.new("UICorner", autoPickupBtn).CornerRadius = UDim.new(0, 8)
addBorder(autoPickupBtn, C_BORDER, 0.35)

local statusLbl = styleText(Instance.new("TextLabel"), C_GRAY)
statusLbl.Position = UDim2.fromOffset(0, TOP_ACTION_H + 8)
statusLbl.Size = UDim2.new(1, 0, 0, 20)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "READY"
statusLbl.TextSize = 10
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.ZIndex = 7
statusLbl.Parent = setPanel

-- [2-C] PLAYER 패널
local playerPanel = Instance.new("Frame")
playerPanel.Visible = false
playerPanel.Position = UDim2.fromOffset(0, 32)
playerPanel.Size = UDim2.new(1, 0, 1, -32)
playerPanel.BackgroundTransparency = 1
playerPanel.ZIndex = 6
playerPanel.Parent = menuBody

local searchRow = Instance.new("Frame")
searchRow.Size = UDim2.new(1, 0, 0, SEARCH_H)
searchRow.BackgroundTransparency = 1
searchRow.ZIndex = 7
searchRow.Parent = playerPanel

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -78, 1, 0)
searchBox.BackgroundColor3 = C_BLACK
searchBox.BorderSizePixel = 0
searchBox.ClearTextOnFocus = false
searchBox.PlaceholderText = "Search name, @handle, or @UserId..."
searchBox.PlaceholderColor3 = C_GRAY
searchBox.TextColor3 = C_WHITE
searchBox.TextSize = 10
searchBox.Font = Enum.Font.GothamMedium
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ZIndex = 8
searchBox.Parent = searchRow
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 7)
local searchBoxStroke = addBorder(searchBox, C_BORDER, 0.25)

local searchPad = Instance.new("UIPadding")
searchPad.PaddingLeft = UDim.new(0, 8)
searchPad.PaddingRight = UDim.new(0, 8)
searchPad.Parent = searchBox

local preAddBtn = styleText(Instance.new("TextButton"), C_ORANGE)
preAddBtn.AnchorPoint = Vector2.new(1, 0)
preAddBtn.Position = UDim2.new(1, 0, 0, 0)
preAddBtn.Size = UDim2.fromOffset(74, SEARCH_H)
preAddBtn.BackgroundColor3 = C_PANEL
preAddBtn.Text = "+ @ID"
preAddBtn.TextSize = 9
preAddBtn.Font = Enum.Font.GothamBold
preAddBtn.ZIndex = 8
preAddBtn.Parent = searchRow
Instance.new("UICorner", preAddBtn).CornerRadius = UDim.new(0, 7)
addBorder(preAddBtn, C_ORANGE, 0.35)

local countBar = Instance.new("Frame")
countBar.Position = UDim2.fromOffset(0, 30)
countBar.Size = UDim2.new(1, 0, 0, 20)
countBar.BackgroundColor3 = C_BLACK
countBar.BorderSizePixel = 0
countBar.ZIndex = 6
countBar.Parent = playerPanel
Instance.new("UICorner", countBar).CornerRadius = UDim.new(0, 6)
addBorder(countBar, C_BORDER, 0.45)

local countLbl = styleText(Instance.new("TextLabel"), C_GRAY)
countLbl.Position = UDim2.fromOffset(6, 0)
countLbl.Size = UDim2.new(1, -12, 1, 0)
countLbl.BackgroundTransparency = 1
countLbl.Text = "NOW: 0   TOTAL: 0   SEL: 0"
countLbl.TextSize = 9
countLbl.Font = Enum.Font.GothamBold
countLbl.TextXAlignment = Enum.TextXAlignment.Left
countLbl.ZIndex = 7
countLbl.Parent = countBar

local listScroll = Instance.new("ScrollingFrame")
listScroll.Position = UDim2.fromOffset(0, 55)
listScroll.Size = UDim2.new(1, 0, 1, -55)
listScroll.BackgroundColor3 = C_BLACK
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 3
listScroll.ScrollBarImageColor3 = C_GRAY
listScroll.CanvasSize = UDim2.fromOffset(0, 0)
listScroll.ZIndex = 6
listScroll.Parent = playerPanel
Instance.new("UICorner", listScroll).CornerRadius = UDim.new(0, 9)
addBorder(listScroll, C_BORDER, 0.35)

local listGrid = Instance.new("UIGridLayout")
listGrid.CellPadding = UDim2.fromOffset(6, 6)
listGrid.SortOrder = Enum.SortOrder.LayoutOrder
listGrid.Parent = listScroll

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 6)
listPad.PaddingBottom = UDim.new(0, 6)
listPad.PaddingLeft = UDim.new(0, 6)
listPad.PaddingRight = UDim.new(0, 6)
listPad.Parent = listScroll

-- 디테일 카드
local inspectCard = Instance.new("ScrollingFrame")
inspectCard.Visible = false
inspectCard.Size = UDim2.fromScale(1, 1)
inspectCard.BackgroundColor3 = C_BLACK
inspectCard.BorderSizePixel = 0
inspectCard.ScrollBarThickness = 3
inspectCard.ScrollBarImageColor3 = C_GRAY
inspectCard.CanvasSize = UDim2.fromOffset(0, 0)
inspectCard.ZIndex = 12
inspectCard.Parent = playerPanel
Instance.new("UICorner", inspectCard).CornerRadius = UDim.new(0, 9)
addBorder(inspectCard, C_BORDER, 0.2)

local profileHero = Instance.new("Frame")
profileHero.Position = UDim2.fromOffset(10, 10)
profileHero.Size = UDim2.new(1, -20, 0, 62)
profileHero.BackgroundColor3 = C_PANEL
profileHero.BorderSizePixel = 0
profileHero.ZIndex = 13
profileHero.Parent = inspectCard
Instance.new("UICorner", profileHero).CornerRadius = UDim.new(0, 8)
addBorder(profileHero, C_BORDER, 0.45)

local inspectThumb = Instance.new("ImageLabel")
inspectThumb.Size = UDim2.fromOffset(46, 46)
inspectThumb.Position = UDim2.fromOffset(8, 8)
inspectThumb.BackgroundColor3 = C_BLACK
inspectThumb.BorderSizePixel = 0
inspectThumb.ZIndex = 14
inspectThumb.Parent = profileHero
Instance.new("UICorner", inspectThumb).CornerRadius = UDim.new(0, 7)

local inspectDot = Instance.new("Frame")
inspectDot.Size = UDim2.fromOffset(8, 8)
inspectDot.Position = UDim2.fromOffset(62, 14)
inspectDot.BackgroundColor3 = C_ONLINE
inspectDot.BorderSizePixel = 0
inspectDot.ZIndex = 15
inspectDot.Parent = profileHero
Instance.new("UICorner", inspectDot).CornerRadius = UDim.new(1, 0)

local inspectNameLbl = styleText(Instance.new("TextLabel"), C_WHITE)
inspectNameLbl.Position = UDim2.fromOffset(76, 9)
inspectNameLbl.Size = UDim2.new(1, -172, 0, 18)
inspectNameLbl.BackgroundTransparency = 1
inspectNameLbl.TextSize = 11
inspectNameLbl.Font = Enum.Font.GothamBold
inspectNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
inspectNameLbl.TextXAlignment = Enum.TextXAlignment.Left
inspectNameLbl.ZIndex = 14
inspectNameLbl.Parent = profileHero

local inspectSelBadge = styleText(Instance.new("TextLabel"), C_ORANGE)
inspectSelBadge.AnchorPoint = Vector2.new(1, 0)
inspectSelBadge.Position = UDim2.new(1, -62, 0, 9)
inspectSelBadge.Size = UDim2.fromOffset(30, 18)
inspectSelBadge.BackgroundTransparency = 1
inspectSelBadge.Text = "SEL"
inspectSelBadge.TextSize = 9
inspectSelBadge.Font = Enum.Font.GothamBold
inspectSelBadge.TextXAlignment = Enum.TextXAlignment.Right
inspectSelBadge.Visible = false
inspectSelBadge.ZIndex = 15
inspectSelBadge.Parent = profileHero

local inspectSubLbl = styleText(Instance.new("TextLabel"), C_GRAY)
inspectSubLbl.Position = UDim2.fromOffset(76, 27)
inspectSubLbl.Size = UDim2.new(1, -138, 0, 14)
inspectSubLbl.BackgroundTransparency = 1
inspectSubLbl.TextSize = 8
inspectSubLbl.Font = Enum.Font.GothamMedium
inspectSubLbl.TextTruncate = Enum.TextTruncate.AtEnd
inspectSubLbl.TextXAlignment = Enum.TextXAlignment.Left
inspectSubLbl.ZIndex = 14
inspectSubLbl.Parent = profileHero

local inspectTimeLbl = styleText(Instance.new("TextLabel"), C_GRAY)
inspectTimeLbl.Position = UDim2.fromOffset(76, 41)
inspectTimeLbl.Size = UDim2.new(1, -84, 0, 14)
inspectTimeLbl.BackgroundTransparency = 1
inspectTimeLbl.TextSize = 8
inspectTimeLbl.Font = Enum.Font.GothamMedium
inspectTimeLbl.TextTruncate = Enum.TextTruncate.AtEnd
inspectTimeLbl.TextXAlignment = Enum.TextXAlignment.Left
inspectTimeLbl.ZIndex = 14
inspectTimeLbl.Parent = profileHero

local inspectCloseBtn = styleText(Instance.new("TextButton"), C_WHITE)
inspectCloseBtn.AnchorPoint = Vector2.new(1, 0)
inspectCloseBtn.Position = UDim2.new(1, -8, 0, 8)
inspectCloseBtn.Size = UDim2.fromOffset(48, 22)
inspectCloseBtn.BackgroundColor3 = C_BLACK
inspectCloseBtn.Text = "CLOSE"
inspectCloseBtn.TextSize = 8
inspectCloseBtn.Font = Enum.Font.GothamBold
inspectCloseBtn.ZIndex = 15
inspectCloseBtn.Parent = profileHero
Instance.new("UICorner", inspectCloseBtn).CornerRadius = UDim.new(0, 6)
addBorder(inspectCloseBtn, C_BORDER, 0.3)

local kpiRow = Instance.new("Frame")
kpiRow.Position = UDim2.fromOffset(10, 78)
kpiRow.Size = UDim2.new(1, -20, 0, 38)
kpiRow.BackgroundTransparency = 1
kpiRow.ZIndex = 13
kpiRow.Parent = inspectCard

local function makeKpiBox(title, xScale, wScale, accentColor)
	local box = Instance.new("Frame")
	box.Position = UDim2.new(xScale, 2, 0, 0)
	box.Size = UDim2.new(wScale, -4, 1, 0)
	box.BackgroundColor3 = C_BLACK
	box.BorderSizePixel = 0
	box.ZIndex = 14
	box.Parent = kpiRow
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
	addBorder(box, C_BORDER, 0.4)

	local tLbl = styleText(Instance.new("TextLabel"), C_GRAY)
	tLbl.Position = UDim2.fromOffset(0, 4)
	tLbl.Size = UDim2.new(1, 0, 0, 12)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = title
	tLbl.TextSize = 7
	tLbl.Font = Enum.Font.GothamBold
	tLbl.ZIndex = 15
	tLbl.Parent = box

	local vLbl = styleText(Instance.new("TextLabel"), accentColor or C_WHITE)
	vLbl.Position = UDim2.fromOffset(0, 17)
	vLbl.Size = UDim2.new(1, 0, 0, 16)
	vLbl.BackgroundTransparency = 1
	vLbl.Text = "N/A"
	vLbl.TextSize = 11
	vLbl.Font = Enum.Font.GothamBold
	vLbl.ZIndex = 15
	vLbl.Parent = box
	return vLbl
end

local kpiTotalVal = makeKpiBox("TOTAL KILLS", 0, 1/3, C_WHITE)
local kpiSessionVal = makeKpiBox("SESSION KILLS", 1/3, 1/3, C_ORANGE)
local kpiDeathsVal = makeKpiBox("DEATHS", 2/3, 1/3, C_DANGER)

local filterBar = Instance.new("Frame")
filterBar.Position = UDim2.fromOffset(10, 122)
filterBar.Size = UDim2.new(1, -20, 0, 22)
filterBar.BackgroundColor3 = C_BLACK
filterBar.BorderSizePixel = 0
filterBar.ZIndex = 13
filterBar.Parent = inspectCard
Instance.new("UICorner", filterBar).CornerRadius = UDim.new(0, 6)
addBorder(filterBar, C_BORDER, 0.4)

local function makeFilterBtn(text, xScale, wScale)
	local b = styleText(Instance.new("TextButton"), C_GRAY)
	b.Position = UDim2.new(xScale, 2, 0, 2)
	b.Size = UDim2.new(wScale, -4, 1, -4)
	b.BackgroundColor3 = C_BLACK
	b.Text = text
	b.TextSize = 8
	b.Font = Enum.Font.GothamBold
	b.ZIndex = 14
	b.Parent = filterBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local filterAllBtn = makeFilterBtn("ALL", 0, 1/3)
local filterKillsBtn = makeFilterBtn("KILLS", 1/3, 1/3)
local filterDeathsBtn = makeFilterBtn("DEATHS", 2/3, 1/3)

local tableHeader = Instance.new("Frame")
tableHeader.Position = UDim2.fromOffset(10, 150)
tableHeader.Size = UDim2.new(1, -20, 0, 20)
tableHeader.BackgroundColor3 = C_PANEL
tableHeader.BorderSizePixel = 0
tableHeader.ZIndex = 13
tableHeader.Parent = inspectCard
Instance.new("UICorner", tableHeader).CornerRadius = UDim.new(0, 5)

local function addHeaderCol(txt, xScale, wScale)
	local l = styleText(Instance.new("TextLabel"), C_GRAY)
	l.Position = UDim2.new(xScale, 4, 0, 0)
	l.Size = UDim2.new(wScale, -4, 1, 0)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextSize = 8
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 14
	l.Parent = tableHeader
end

addHeaderCol("TIME", 0, 0.21)
addHeaderCol("TYPE", 0.21, 0.14)
addHeaderCol("TARGET / ACTOR", 0.35, 0.33)

local combatSearchBox = Instance.new("TextBox")
combatSearchBox.AnchorPoint = Vector2.new(1, 0.5)
combatSearchBox.Position = UDim2.new(1, -3, 0.5, 0)
combatSearchBox.Size = UDim2.new(0.31, 0, 0, 16)
combatSearchBox.BackgroundColor3 = C_BLACK
combatSearchBox.BorderSizePixel = 0
combatSearchBox.ClearTextOnFocus = false
combatSearchBox.PlaceholderText = "Filter..."
combatSearchBox.PlaceholderColor3 = C_GRAY
combatSearchBox.TextColor3 = C_WHITE
combatSearchBox.TextSize = 8
combatSearchBox.Font = Enum.Font.GothamMedium
combatSearchBox.ZIndex = 15
combatSearchBox.Parent = tableHeader
Instance.new("UICorner", combatSearchBox).CornerRadius = UDim.new(0, 4)
addBorder(combatSearchBox, C_BORDER, 0.3)

local combatRowsHolder = Instance.new("Frame")
combatRowsHolder.Position = UDim2.fromOffset(10, 174)
combatRowsHolder.Size = UDim2.new(1, -20, 0, 0)
combatRowsHolder.BackgroundTransparency = 1
combatRowsHolder.ZIndex = 13
combatRowsHolder.Parent = inspectCard

local logListLayout = Instance.new("UIListLayout")
logListLayout.Padding = UDim.new(0, 2)
logListLayout.SortOrder = Enum.SortOrder.LayoutOrder
logListLayout.Parent = combatRowsHolder

-- [2-D] CHAT 패널
local chatPanel = Instance.new("Frame")
chatPanel.Visible = false
chatPanel.Position = UDim2.fromOffset(0, 32)
chatPanel.Size = UDim2.new(1, 0, 1, -32)
chatPanel.BackgroundTransparency = 1
chatPanel.ZIndex = 6
chatPanel.Parent = menuBody

local chatFilterBar = Instance.new("Frame")
chatFilterBar.Size = UDim2.new(1, 0, 0, 22)
chatFilterBar.BackgroundColor3 = C_BLACK
chatFilterBar.BorderSizePixel = 0
chatFilterBar.ZIndex = 7
chatFilterBar.Parent = chatPanel
Instance.new("UICorner", chatFilterBar).CornerRadius = UDim.new(0, 6)
addBorder(chatFilterBar, C_BORDER, 0.4)

local function makeChatBarBtn(text, idx)
	local b = styleText(Instance.new("TextButton"), C_GRAY)
	b.Position = UDim2.new((1/3) * idx, 2, 0, 2)
	b.Size = UDim2.new(1/3, -3, 1, -4)
	b.BackgroundColor3 = C_BLACK
	b.Text = text
	b.TextSize = 8
	b.Font = Enum.Font.GothamBold
	b.ZIndex = 8
	b.Parent = chatFilterBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local chatAllBtn = makeChatBarBtn("ALL", 0)
local chatMsgBtn = makeChatBarBtn("CHAT", 1)
local chatDmBtn = makeChatBarBtn("DM", 2)

local chatSplitSearch = Instance.new("Frame")
chatSplitSearch.Position = UDim2.fromOffset(0, 26)
chatSplitSearch.Size = UDim2.new(1, 0, 0, 22)
chatSplitSearch.BackgroundTransparency = 1
chatSplitSearch.ZIndex = 7
chatSplitSearch.Parent = chatPanel

local chatSearchBox = Instance.new("TextBox")
chatSearchBox.Size = UDim2.new(0.56, -3, 1, 0)
chatSearchBox.BackgroundColor3 = C_BLACK
chatSearchBox.BorderSizePixel = 0
chatSearchBox.ClearTextOnFocus = false
chatSearchBox.PlaceholderText = "Search all..."
chatSearchBox.PlaceholderColor3 = C_GRAY
chatSearchBox.TextColor3 = C_WHITE
chatSearchBox.TextSize = 9
chatSearchBox.Font = Enum.Font.GothamMedium
chatSearchBox.TextXAlignment = Enum.TextXAlignment.Left
chatSearchBox.ZIndex = 8
chatSearchBox.Parent = chatSplitSearch
Instance.new("UICorner", chatSearchBox).CornerRadius = UDim.new(0, 6)
addBorder(chatSearchBox, C_BORDER, 0.3)

local chatSearchPad = Instance.new("UIPadding")
chatSearchPad.PaddingLeft = UDim.new(0, 8)
chatSearchPad.PaddingRight = UDim.new(0, 6)
chatSearchPad.Parent = chatSearchBox

local chatPlayerFilterBtn = styleText(Instance.new("TextButton"), C_WHITE)
chatPlayerFilterBtn.Position = UDim2.new(0.56, 3, 0, 0)
chatPlayerFilterBtn.Size = UDim2.new(0.44, -3, 1, 0)
chatPlayerFilterBtn.BackgroundColor3 = C_PANEL
chatPlayerFilterBtn.Text = "PLAYERS (0)"
chatPlayerFilterBtn.TextSize = 8
chatPlayerFilterBtn.Font = Enum.Font.GothamBold
chatPlayerFilterBtn.ZIndex = 8
chatPlayerFilterBtn.Parent = chatSplitSearch
Instance.new("UICorner", chatPlayerFilterBtn).CornerRadius = UDim.new(0, 6)
addBorder(chatPlayerFilterBtn, C_BORDER, 0.35)

local chatPlayerPicker = Instance.new("ScrollingFrame")
chatPlayerPicker.Visible = false
chatPlayerPicker.Position = UDim2.fromOffset(0, 52)
chatPlayerPicker.Size = UDim2.new(1, 0, 0, 106)
chatPlayerPicker.BackgroundColor3 = C_PANEL
chatPlayerPicker.BorderSizePixel = 0
chatPlayerPicker.ScrollBarThickness = 3
chatPlayerPicker.ScrollBarImageColor3 = C_GRAY
chatPlayerPicker.CanvasSize = UDim2.fromOffset(0, 0)
chatPlayerPicker.ZIndex = 20
chatPlayerPicker.Parent = chatPanel
Instance.new("UICorner", chatPlayerPicker).CornerRadius = UDim.new(0, 8)
addBorder(chatPlayerPicker, C_ORANGE, 0.25)

local pickerGrid = Instance.new("UIGridLayout")
pickerGrid.CellPadding = UDim2.fromOffset(4, 4)
pickerGrid.CellSize = UDim2.fromOffset(120, 22)
pickerGrid.SortOrder = Enum.SortOrder.LayoutOrder
pickerGrid.Parent = chatPlayerPicker

local pickerPad = Instance.new("UIPadding")
pickerPad.PaddingTop = UDim.new(0, 4)
pickerPad.PaddingBottom = UDim.new(0, 4)
pickerPad.PaddingLeft = UDim.new(0, 4)
pickerPad.PaddingRight = UDim.new(0, 4)
pickerPad.Parent = chatPlayerPicker

local dmScroll = Instance.new("ScrollingFrame")
dmScroll.Position = UDim2.fromOffset(0, 52)
dmScroll.Size = UDim2.new(1, 0, 1, -52)
dmScroll.BackgroundColor3 = C_BLACK
dmScroll.BorderSizePixel = 0
dmScroll.ScrollBarThickness = 3
dmScroll.ScrollBarImageColor3 = C_GRAY
dmScroll.CanvasSize = UDim2.fromOffset(0, 0)
dmScroll.ZIndex = 7
dmScroll.Parent = chatPanel
Instance.new("UICorner", dmScroll).CornerRadius = UDim.new(0, 9)
addBorder(dmScroll, C_BORDER, 0.35)

local dmEmptyLbl = styleText(Instance.new("TextLabel"), C_GRAY)
dmEmptyLbl.Size = UDim2.new(1, 0, 0, 28)
dmEmptyLbl.BackgroundTransparency = 1
dmEmptyLbl.Text = "NO MESSAGES"
dmEmptyLbl.TextSize = 9
dmEmptyLbl.Font = Enum.Font.GothamBold
dmEmptyLbl.Visible = false
dmEmptyLbl.ZIndex = 8
dmEmptyLbl.Parent = dmScroll

-- [3] DM 팝업 (메뉴와 겹치지 않게 아래쪽 배치)
local dmPopup = Instance.new("Frame")
dmPopup.Name = "DmPersistentPopup"
dmPopup.AnchorPoint = Vector2.new(0.5, 0)
dmPopup.Position = UDim2.new(0.5, 0, 0, BAR_H + MENU_GAP + getMenuHeight() + 8)
dmPopup.Size = UDim2.fromOffset(math.min(340, getDockWidth()), 48)
dmPopup.BackgroundColor3 = C_BLACK
dmPopup.BorderSizePixel = 0
dmPopup.Active = false
dmPopup.Visible = false
dmPopup.ZIndex = 30
dmPopup.Parent = menuGui
Instance.new("UICorner", dmPopup).CornerRadius = UDim.new(0, 10)
addBorder(dmPopup, C_ORANGE, 0.15)

local dmPopupTitle = styleText(Instance.new("TextLabel"), C_ORANGE)
dmPopupTitle.Position = UDim2.fromOffset(10, 6)
dmPopupTitle.Size = UDim2.new(1, -20, 0, 14)
dmPopupTitle.BackgroundTransparency = 1
dmPopupTitle.Text = "DM"
dmPopupTitle.TextSize = 9
dmPopupTitle.Font = Enum.Font.GothamBold
dmPopupTitle.TextXAlignment = Enum.TextXAlignment.Left
dmPopupTitle.ZIndex = 31
dmPopupTitle.Parent = dmPopup

local dmPopupBody = styleText(Instance.new("TextLabel"), C_WHITE)
dmPopupBody.Position = UDim2.fromOffset(10, 21)
dmPopupBody.Size = UDim2.new(1, -20, 0, 20)
dmPopupBody.BackgroundTransparency = 1
dmPopupBody.Text = ""
dmPopupBody.TextSize = 10
dmPopupBody.Font = Enum.Font.GothamMedium
dmPopupBody.TextTruncate = Enum.TextTruncate.AtEnd
dmPopupBody.TextXAlignment = Enum.TextXAlignment.Left
dmPopupBody.ZIndex = 31
dmPopupBody.Parent = dmPopup

G.ValentineUI = {
	Version = "1.1-UI",
	Colors = {
		BLACK = C_BLACK, PANEL = C_PANEL, BTN_HI = C_BTN_HI, DARK_GRAY = C_DARK_GRAY,
		BORDER = C_BORDER, DANGER = C_DANGER, RED_PING = C_RED_PING, YELLOW = C_YELLOW,
		WHITE = C_WHITE, ORANGE = C_ORANGE, GRAY = C_GRAY, ONLINE = C_ONLINE,
	},
	Layout = {
		BAR_H = BAR_H, MENU_GAP = MENU_GAP, DOCK_TRANSPARENCY = DOCK_TRANSPARENCY,
		getViewport = getViewport, getDockWidth = getDockWidth, getMenuHeight = getMenuHeight,
	},
	StyleText = styleText,
	AddBorder = addBorder,
	Refs = {
		dockGui = gui, menuGui = menuGui, dock = dock, menuWindow = menuWindow, menuStroke = menuStroke,
		pingLbl = pingLbl, countMetricLbl = countMetricLbl, centerBtn = centerBtn, expandBtn = expandBtn,
		hubFrame = hubFrame, hubPlayerBtn = hubPlayerBtn, hubSetBtn = hubSetBtn, hubChatBtn = hubChatBtn, hubSoonBtn = hubSoonBtn,
		subHeader = subHeader, backToHubBtn = backToHubBtn, subTitleLbl = subTitleLbl,
		setPanel = setPanel, delSelectedBtn = delSelectedBtn, copyLoaderBtn = copyLoaderBtn,
		rejoinBtn = rejoinBtn, autoPickupBtn = autoPickupBtn, statusLbl = statusLbl,
		playerPanel = playerPanel, searchBox = searchBox, searchBoxStroke = searchBoxStroke,
		preAddBtn = preAddBtn, countLbl = countLbl, listScroll = listScroll, listGrid = listGrid,
		inspectCard = inspectCard, inspectThumb = inspectThumb, inspectDot = inspectDot,
		inspectNameLbl = inspectNameLbl, inspectSelBadge = inspectSelBadge,
		inspectSubLbl = inspectSubLbl, inspectTimeLbl = inspectTimeLbl, inspectCloseBtn = inspectCloseBtn,
		kpiTotalVal = kpiTotalVal, kpiSessionVal = kpiSessionVal, kpiDeathsVal = kpiDeathsVal,
		filterAllBtn = filterAllBtn, filterKillsBtn = filterKillsBtn, filterDeathsBtn = filterDeathsBtn,
		combatSearchBox = combatSearchBox, combatRowsHolder = combatRowsHolder,
		chatPanel = chatPanel, chatAllBtn = chatAllBtn, chatMsgBtn = chatMsgBtn, chatDmBtn = chatDmBtn,
		chatSearchBox = chatSearchBox, chatPlayerFilterBtn = chatPlayerFilterBtn,
		chatPlayerPicker = chatPlayerPicker, pickerGrid = pickerGrid,
		dmScroll = dmScroll, dmEmptyLbl = dmEmptyLbl,
		dmPopup = dmPopup, dmPopupTitle = dmPopupTitle, dmPopupBody = dmPopupBody,
	},
	SyncHubSizes = syncHubSizes,
	Destroy = function()
		if blurConn then pcall(function() blurConn:Disconnect() end) end
		pcall(function() gui:Destroy() end)
		pcall(function() menuGui:Destroy() end)
		G.ValentineUI = nil
	end,
}
