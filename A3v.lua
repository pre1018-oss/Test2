local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local C_BLACK = Color3.fromRGB(0, 0, 0)
local C_WHITE = Color3.fromRGB(255, 255, 255)
local C_PANEL = Color3.fromRGB(28, 28, 30)
local C_CARD = Color3.fromRGB(44, 44, 46)
local C_DARK_INPUT = Color3.fromRGB(24, 24, 26)
local C_DARK_GRAY = Color3.fromRGB(62, 62, 66)
local C_LIGHT_GRAY = Color3.fromRGB(185, 185, 192)
local C_BORDER_LIGHT = Color3.fromRGB(165, 165, 170)
local C_RED_BTN = Color3.fromRGB(175, 34, 28)
local C_ORANGE = Color3.fromRGB(255, 159, 10)
local C_GREEN = Color3.fromRGB(48, 209, 88)
local C_BLUE = Color3.fromRGB(10, 132, 255)
local C_TEXT = Color3.fromRGB(242, 242, 247)
local C_MUTED = Color3.fromRGB(165, 165, 172)

local VERSION_TEXT = "Valentine A3.05"
local MICRO_DOUBLE_TAP_SEC = 0.32
local BASE_FLOOR_Y = -115
local BASE_FLOOR_THICKNESS = 2
local BASE_FLOOR_SPAN = 4096

local function safeFont(name, fallback)
	local ok, f = pcall(function() return Enum.Font[name] end)
	return (ok and f) or fallback or Enum.Font.SourceSans
end

local FONT_BOLD = safeFont("GothamBold", Enum.Font.SourceSansBold)
local FONT_MED = safeFont("GothamMedium", Enum.Font.SourceSans)

local function cleanText(inst)
	if inst and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
		inst.TextStrokeTransparency = 1
	end
	return inst
end

local SCALE = 0.7
local TILE_SIZE = math.floor(42 * SCALE)
local SLIDER_H = 16
local TILE_GAP = math.max(2, math.floor(3 * SCALE))
local PAD_X = math.floor(8 * SCALE)
local GRID_TOP = math.floor(14 * SCALE)
local BOTTOM_PAD = math.floor(6 * SCALE)
local MICRO_SIZE = UDim2.fromOffset(44, 44)
local FULL_MENU_W = 188

local TOTAL_GRID_W = TILE_SIZE * 4 + TILE_GAP * 3
local DUAL_W = TILE_SIZE * 2 + TILE_GAP

local function calcExpandedSize()
	local gridH = (TILE_SIZE * 4) + (TILE_GAP * 3)
	return UDim2.fromOffset(TOTAL_GRID_W + PAD_X * 2, GRID_TOP + gridH + BOTTOM_PAD)
end

local EXPANDED_SIZE = calcExpandedSize()

local DEFAULT_FILL_RATIO = 0.18
local MAX_DARK_TRANSPARENCY = 0.25
local ESP_MAX_DIST_LIMIT = 500
local ESP_DEFAULT_DIST = 15

local state = {
	airPlatform = false,
	airMode = "plate",
	afkGuard = false,
	fullBrightNoFog = false,
	espCc = false,
	espOutlineEnabled = false,
	espOnlySelected = false,
	lbEnabled = false,
	noclip = false,
	hitboxEnabled = false,
	dEspHitbox = false,
	hitboxSize = 5,
	fillRatio = DEFAULT_FILL_RATIO,
	airFillRatio = 0.3,
	espMaxDist = ESP_DEFAULT_DIST,
	memListCollapsed = false,
	memQuickOpen = false,
	micro = false,
	fullMenu = false,
	menuPinned = false,
}

local isDestroyed = false
local conns, charConns = {}, {}
local savedParts = {}
local savedColl = {}
local guarded = {}

local memoryEntries = {}
local selectedKeys = {}

local espTimer = 0
local afkScanTimer = 0
local afkImmTimer = 0
local espEntries = {}
local savedPlayerListCoreGui = nil
local savedLighting = nil
local savedAtmospheres = {}
local stepConn = nil
local activeSliderKey = nil
local baseFloorPart = nil
local airPart = nil
local fixedPlatformCenterY = nil
local menuPos = UDim2.fromScale(0.66, 0.28)
local microPos = UDim2.fromScale(0.84, 0.28)
local isDraggingFrame = false

local HAZARDS = {
	"kill", "lava", "death", "dead", "spike", "hazard", "damage",
	"banana", "slip", "trip", "stun", "trap", "peel", "ragdoll", "freeze", "ice", "bat", "stunned",
	"킬", "용암", "사망", "바나나", "함정", "기절", "넉백", "동결", "얼음", "빠따"
}
local afkOvp = OverlapParams.new()
afkOvp.MaxParts = 48

local cleanup = function() end
local layoutFullMenu = function() end
local refreshMemoryUI = function() end
local stepHitboxes = function() end
local clampFrameToScreen = function() end
local resetAllFeatures = function() end

local function track(c)
	if c then table.insert(conns, c) end
	return c
end

local function normKey(name)
	local s = tostring(name or "")
	s = string.match(s, "^%s*(.-)%s*$") or ""
	return string.lower(s)
end

local function isFriendPlayer(op)
	if not op or op == player then return false end
	local ok, res = pcall(function() return player:IsFriendsWith(op.UserId) end)
	return ok and res == true
end

local function hasSafeKeyword(str)
	local s = string.lower(tostring(str or ""))
	return string.find(s, "safezone", 1, true) ~= nil
		or string.find(s, "safe_zone", 1, true) ~= nil
		or string.find(s, "safe zone", 1, true) ~= nil
		or string.find(s, "safearea", 1, true) ~= nil
		or string.find(s, "safe_area", 1, true) ~= nil
		or string.find(s, "safe area", 1, true) ~= nil
		or string.find(s, "safe", 1, true) ~= nil
		or string.find(s, "sanctuary", 1, true) ~= nil
end

local function isSafeZonePlayer(targetPlayer, hrp)
	if not targetPlayer then return false end
	local char = targetPlayer.Character
	if char then
		if char:FindFirstChildOfClass("ForceField") then return true end
		if hasSafeKeyword(char:GetAttribute("SafeZone")) or targetPlayer:GetAttribute("SafeZone") == true or char:GetAttribute("SafeZone") == true then return true end
		if targetPlayer:GetAttribute("InSafeZone") == true or char:GetAttribute("InSafeZone") == true then return true end
		if targetPlayer:GetAttribute("Safe") == true or char:GetAttribute("Safe") == true then return true end
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("BoolValue") and hasSafeKeyword(child.Name) and child.Value == true then
				return true
			elseif child:IsA("StringValue") and hasSafeKeyword(child.Value) then
				return true
			end
		end
	end
	for _, child in ipairs(targetPlayer:GetChildren()) do
		if child:IsA("BoolValue") and hasSafeKeyword(child.Name) and child.Value == true then
			return true
		elseif child:IsA("StringValue") and hasSafeKeyword(child.Value) then
			return true
		end
	end
	if hrp and hrp:IsA("BasePart") then
		local okOverlap, parts = pcall(function()
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = char and { char } or {}
			return Workspace:GetPartBoundsInRadius(hrp.Position, 3.5, params)
		end)
		if okOverlap and parts then
			for _, p in ipairs(parts) do
				if hasSafeKeyword(p.Name) or (p.Parent and hasSafeKeyword(p.Parent.Name)) then
					return true
				end
			end
		end
	end
	return false
end

local function upsertMemoryEntry(displayName, isActive)
	local cleanName = string.match(tostring(displayName or ""), "^%s*(.-)%s*$") or ""
	if cleanName == "" then return nil end
	local k = normKey(cleanName)
	local cur = memoryEntries[k]
	if not cur then
		cur = { displayName = cleanName, active = (isActive == true) }
		memoryEntries[k] = cur
	else
		if cleanName ~= "" then cur.displayName = cleanName end
		if isActive ~= nil then cur.active = (isActive == true) end
	end
	return k
end

local function syncPlayersToMemory()
	for _, entry in pairs(memoryEntries) do entry.active = false end
	for _, op in ipairs(Players:GetPlayers()) do
		if op ~= player then
			local k = upsertMemoryEntry(op.DisplayName, true)
			if k and memoryEntries[k] then
				memoryEntries[k].displayName = op.DisplayName
				memoryEntries[k].active = true
			end
		end
	end
end

local function isPlayerKeySelected(k) return k ~= nil and selectedKeys[k] == true end
local function isPlayerSelected(op)
	if not op then return false end
	return isPlayerKeySelected(normKey(op.DisplayName)) or isPlayerKeySelected(normKey(op.Name))
end

local function getHitboxTransparency()
	local r = math.clamp(tonumber(state.fillRatio) or 0, 0, 1)
	return 1 - (r * (1 - MAX_DARK_TRANSPARENCY))
end

local function getAirPlatformTransparency()
	local r = math.clamp(tonumber(state.airFillRatio) or 0.3, 0, 1)
	if r <= 0.3 then
		return 0.85 + (0.5 - 0.85) * (r / 0.3)
	else
		return 0.5 + (0.15 - 0.5) * ((r - 0.3) / 0.7)
	end
end

local function ensureBaseFloor()
	if isDestroyed then return nil end
	if baseFloorPart and baseFloorPart.Parent then
		pcall(function()
			baseFloorPart.Size = Vector3.new(BASE_FLOOR_SPAN, BASE_FLOOR_THICKNESS, BASE_FLOOR_SPAN)
			baseFloorPart.Position = Vector3.new(0, BASE_FLOOR_Y - (BASE_FLOOR_THICKNESS * 0.5), 0)
			baseFloorPart.Anchored = true
			baseFloorPart.CanCollide = true
			baseFloorPart.CanTouch = false
			baseFloorPart.CanQuery = false
			baseFloorPart.Transparency = 1
		end)
		return baseFloorPart
	end
	if baseFloorPart then pcall(function() baseFloorPart:Destroy() end) end
	local part = Instance.new("Part")
	part.Name = "BaseFloorPart"
	part.Size = Vector3.new(BASE_FLOOR_SPAN, BASE_FLOOR_THICKNESS, BASE_FLOOR_SPAN)
	part.Position = Vector3.new(0, BASE_FLOOR_Y - (BASE_FLOOR_THICKNESS * 0.5), 0)
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = Workspace
	baseFloorPart = part
	return part
end

local function destroyBaseFloor()
	if baseFloorPart then
		pcall(function() baseFloorPart:Destroy() end)
		baseFloorPart = nil
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "HbaUtGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.IgnoreGuiInset = true end)
gui.Parent = playerGui

local microFrame = Instance.new("Frame")
microFrame.Name = "MicroFrame"
microFrame.Size = MICRO_SIZE
microFrame.Position = microPos
microFrame.BackgroundTransparency = 1
microFrame.BorderSizePixel = 0
microFrame.Active = true
microFrame.Visible = false
microFrame.Parent = gui

local microBtn = Instance.new("TextButton")
microBtn.Name = "MicroToggle"
microBtn.Size = UDim2.fromScale(1, 1)
microBtn.Position = UDim2.fromOffset(0, 0)
microBtn.BackgroundColor3 = C_WHITE
microBtn.BorderSizePixel = 0
microBtn.Text = ""
microBtn.AutoButtonColor = false
microBtn.Active = true
microBtn.Parent = microFrame
Instance.new("UICorner", microBtn).CornerRadius = UDim.new(1, 0)

local microBorderStroke = Instance.new("UIStroke", microBtn)
microBorderStroke.Name = "BlackBorder"
microBorderStroke.Color = C_BLACK
microBorderStroke.Thickness = 2

local microInnerRing = Instance.new("Frame")
microInnerRing.Size = UDim2.new(1, -12, 1, -12)
microInnerRing.Position = UDim2.fromOffset(6, 6)
microInnerRing.BackgroundColor3 = C_WHITE
microInnerRing.BorderSizePixel = 0
microInnerRing.Active = false
microInnerRing.Parent = microBtn
Instance.new("UICorner", microInnerRing).CornerRadius = UDim.new(1, 0)

local microInnerStroke = Instance.new("UIStroke", microInnerRing)
microInnerStroke.Name = "InnerBlackBorder"
microInnerStroke.Color = C_BLACK
microInnerStroke.Thickness = 1.5

local mainFrame = Instance.new("Frame")
mainFrame.Name = "CompactFrame"
mainFrame.Size = EXPANDED_SIZE
mainFrame.Position = menuPos
mainFrame.BackgroundTransparency = 1
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = gui

local fullMenuFrame = Instance.new("Frame")
fullMenuFrame.Name = "FullMenuFrame"
fullMenuFrame.Size = UDim2.fromOffset(FULL_MENU_W, 210)
fullMenuFrame.Position = UDim2.fromOffset(0, 0)
fullMenuFrame.BackgroundColor3 = C_BLACK
fullMenuFrame.BorderSizePixel = 0
fullMenuFrame.Active = true
fullMenuFrame.Visible = false
fullMenuFrame.Parent = mainFrame
Instance.new("UICorner", fullMenuFrame).CornerRadius = UDim.new(0, 14)

local fullStroke = Instance.new("UIStroke", fullMenuFrame)
fullStroke.Color = C_BORDER_LIGHT
fullStroke.Thickness = 1

local fullHeader = Instance.new("Frame")
fullHeader.Name = "Header"
fullHeader.Size = UDim2.new(1, 0, 0, 26)
fullHeader.BackgroundColor3 = C_PANEL
fullHeader.BorderSizePixel = 0
fullHeader.Active = true
fullHeader.Parent = fullMenuFrame
Instance.new("UICorner", fullHeader).CornerRadius = UDim.new(0, 14)

local fullHeaderCover = Instance.new("Frame")
fullHeaderCover.Size = UDim2.new(1, 0, 0, 10)
fullHeaderCover.Position = UDim2.new(0, 0, 1, -10)
fullHeaderCover.BackgroundColor3 = C_PANEL
fullHeaderCover.BorderSizePixel = 0
fullHeaderCover.Active = false
fullHeaderCover.Parent = fullHeader

local versionLabel = cleanText(Instance.new("TextLabel"))
versionLabel.Name = "VersionLabel"
versionLabel.Size = UDim2.new(1, -54, 1, 0)
versionLabel.Position = UDim2.fromOffset(10, 0)
versionLabel.BackgroundTransparency = 1
versionLabel.Text = VERSION_TEXT
versionLabel.TextColor3 = C_LIGHT_GRAY
versionLabel.TextSize = 9
versionLabel.Font = FONT_MED
versionLabel.TextXAlignment = Enum.TextXAlignment.Left
versionLabel.TextYAlignment = Enum.TextYAlignment.Center
versionLabel.Active = false
versionLabel.Parent = fullHeader

local fullBackBtn = cleanText(Instance.new("TextButton"))
fullBackBtn.Name = "BackToCompact"
fullBackBtn.Size = UDim2.fromOffset(38, 18)
fullBackBtn.Position = UDim2.new(1, -44, 0.5, -9)
fullBackBtn.BackgroundColor3 = C_CARD
fullBackBtn.BorderSizePixel = 0
fullBackBtn.Text = "<"
fullBackBtn.TextColor3 = C_ORANGE
fullBackBtn.TextSize = 11
fullBackBtn.Font = FONT_BOLD
fullBackBtn.AutoButtonColor = false
fullBackBtn.Active = true
fullBackBtn.Parent = fullHeader
Instance.new("UICorner", fullBackBtn).CornerRadius = UDim.new(0, 8)

local memSec = Instance.new("Frame")
memSec.Name = "MemorySelectSection"
memSec.Size = UDim2.new(1, -12, 0, 93)
memSec.Position = UDim2.fromOffset(6, 32)
memSec.BackgroundColor3 = C_PANEL
memSec.BorderSizePixel = 0
memSec.Active = true
memSec.Parent = fullMenuFrame
Instance.new("UICorner", memSec).CornerRadius = UDim.new(0, 7)

local memSelectedBar = cleanText(Instance.new("TextButton"))
memSelectedBar.Name = "SelectedNamesTopBar"
memSelectedBar.Size = UDim2.new(1, -30, 0, 16)
memSelectedBar.Position = UDim2.fromOffset(4, 3)
memSelectedBar.BackgroundColor3 = C_DARK_GRAY
memSelectedBar.BorderSizePixel = 0
memSelectedBar.Text = "MEM"
memSelectedBar.TextColor3 = C_TEXT
memSelectedBar.TextSize = 9
memSelectedBar.Font = FONT_BOLD
memSelectedBar.TextXAlignment = Enum.TextXAlignment.Left
memSelectedBar.TextTruncate = Enum.TextTruncate.AtEnd
memSelectedBar.AutoButtonColor = false
memSelectedBar.Active = true
memSelectedBar.Parent = memSec
Instance.new("UICorner", memSelectedBar).CornerRadius = UDim.new(0, 4)

local memBarPad = Instance.new("UIPadding", memSelectedBar)
memBarPad.PaddingLeft = UDim.new(0, 5)
memBarPad.PaddingRight = UDim.new(0, 4)

local memFoldBtn = cleanText(Instance.new("TextButton"))
memFoldBtn.Name = "MemListFoldBtn"
memFoldBtn.Size = UDim2.fromOffset(20, 16)
memFoldBtn.Position = UDim2.new(1, -24, 0, 3)
memFoldBtn.BackgroundColor3 = C_CARD
memFoldBtn.BorderSizePixel = 0
memFoldBtn.Text = "−"
memFoldBtn.TextColor3 = C_TEXT
memFoldBtn.TextSize = 10
memFoldBtn.Font = FONT_BOLD
memFoldBtn.AutoButtonColor = false
memFoldBtn.Active = true
memFoldBtn.Parent = memSec
Instance.new("UICorner", memFoldBtn).CornerRadius = UDim.new(0, 4)

local memQuickFrame = Instance.new("ScrollingFrame")
memQuickFrame.Name = "QuickSelectedList"
memQuickFrame.Size = UDim2.new(1, -8, 0, 48)
memQuickFrame.Position = UDim2.fromOffset(4, 22)
memQuickFrame.BackgroundColor3 = C_BLACK
memQuickFrame.BorderSizePixel = 0
memQuickFrame.ScrollBarThickness = 3
memQuickFrame.ScrollBarImageColor3 = C_ORANGE
memQuickFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
memQuickFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
memQuickFrame.Visible = false
memQuickFrame.Active = true
memQuickFrame.Parent = memSec
Instance.new("UICorner", memQuickFrame).CornerRadius = UDim.new(0, 5)
Instance.new("UIListLayout", memQuickFrame).Padding = UDim.new(0, 2)

local memSearch = cleanText(Instance.new("TextBox"))
memSearch.Name = "MemSearchOrAddInput"
memSearch.Size = UDim2.new(1, -34, 0, 16)
memSearch.Position = UDim2.fromOffset(4, 22)
memSearch.BackgroundColor3 = C_CARD
memSearch.BorderSizePixel = 0
memSearch.Text = ""
memSearch.PlaceholderText = "SR / NICK"
memSearch.PlaceholderColor3 = C_MUTED
memSearch.TextColor3 = C_ORANGE
memSearch.TextSize = 9
memSearch.Font = FONT_MED
memSearch.ClearTextOnFocus = false
memSearch.Visible = true
memSearch.Active = true
memSearch.Parent = memSec
Instance.new("UICorner", memSearch).CornerRadius = UDim.new(0, 5)

local memAddNickBtn = cleanText(Instance.new("TextButton"))
memAddNickBtn.Name = "AddOfflineNickBtn"
memAddNickBtn.Size = UDim2.fromOffset(24, 16)
memAddNickBtn.Position = UDim2.new(1, -28, 0, 22)
memAddNickBtn.BackgroundColor3 = C_DARK_GRAY
memAddNickBtn.BorderSizePixel = 0
memAddNickBtn.Text = "+ID"
memAddNickBtn.TextColor3 = C_ORANGE
memAddNickBtn.TextSize = 8
memAddNickBtn.Font = FONT_BOLD
memAddNickBtn.AutoButtonColor = false
memAddNickBtn.Visible = true
memAddNickBtn.Active = true
memAddNickBtn.Parent = memSec
Instance.new("UICorner", memAddNickBtn).CornerRadius = UDim.new(0, 5)

local memScroll = Instance.new("ScrollingFrame")
memScroll.Name = "MemPlayersScroll"
memScroll.Size = UDim2.new(1, -8, 0, 48)
memScroll.Position = UDim2.fromOffset(4, 41)
memScroll.BackgroundColor3 = C_BLACK
memScroll.BorderSizePixel = 0
memScroll.ScrollBarThickness = 3
memScroll.ScrollBarImageColor3 = C_ORANGE
memScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
memScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
memScroll.Visible = true
memScroll.Active = true
memScroll.Parent = memSec
Instance.new("UICorner", memScroll).CornerRadius = UDim.new(0, 5)
Instance.new("UIListLayout", memScroll).Padding = UDim.new(0, 2)

local function makeSliderFull(name, tagText, initialRatio)
	local trackFrame = Instance.new("Frame")
	trackFrame.Name = name
	trackFrame.Size = UDim2.new(1, 0, 1, 0)
	trackFrame.Position = UDim2.fromOffset(0, 0)
	trackFrame.BackgroundColor3 = C_CARD
	trackFrame.BorderSizePixel = 0
	trackFrame.ClipsDescendants = true
	trackFrame.Active = true
	Instance.new("UICorner", trackFrame).CornerRadius = UDim.new(1, 0)

	local fillFrame = Instance.new("Frame")
	fillFrame.Name = "Fill"
	fillFrame.Size = UDim2.new(initialRatio, 0, 1, 0)
	fillFrame.Position = UDim2.fromOffset(0, 0)
	fillFrame.BackgroundColor3 = C_ORANGE
	fillFrame.BorderSizePixel = 0
	fillFrame.ZIndex = 1
	fillFrame.Active = false
	fillFrame.Parent = trackFrame
	Instance.new("UICorner", fillFrame).CornerRadius = UDim.new(1, 0)

	local tagLabel = cleanText(Instance.new("TextLabel"))
	tagLabel.Name = "Tag"
	tagLabel.Size = UDim2.new(1, 0, 1, 0)
	tagLabel.Position = UDim2.fromOffset(0, 0)
	tagLabel.BackgroundTransparency = 1
	tagLabel.Text = tagText
	tagLabel.TextColor3 = C_TEXT
	tagLabel.TextSize = 9
	tagLabel.Font = FONT_BOLD
	tagLabel.ZIndex = 2
	tagLabel.Active = false
	tagLabel.Parent = trackFrame

	return trackFrame, fillFrame, tagLabel
end

local hbaRow = Instance.new("Frame")
hbaRow.Name = "HbaRow"
hbaRow.Size = UDim2.new(1, -12, 0, SLIDER_H)
hbaRow.Position = UDim2.fromOffset(6, 131)
hbaRow.BackgroundTransparency = 1
hbaRow.Active = false
hbaRow.Parent = fullMenuFrame
local sliderTrack, sliderFill, sliderTagLabel = makeSliderFull("HbaOpacitySlider", "HBA", state.fillRatio)
sliderTrack.Parent = hbaRow

local espDistRow = Instance.new("Frame")
espDistRow.Name = "EspDistRow"
espDistRow.Size = UDim2.new(1, -12, 0, SLIDER_H)
espDistRow.Position = UDim2.fromOffset(6, 151)
espDistRow.BackgroundTransparency = 1
espDistRow.Active = false
espDistRow.Parent = fullMenuFrame

local espDistInput = cleanText(Instance.new("TextBox"))
espDistInput.Name = "EspDistInput"
espDistInput.Size = UDim2.new(0.7, -2, 1, 0)
espDistInput.Position = UDim2.fromOffset(0, 0)
espDistInput.BackgroundColor3 = C_CARD
espDistInput.BorderSizePixel = 0
espDistInput.Text = tostring(state.espMaxDist)
espDistInput.PlaceholderText = "15"
espDistInput.PlaceholderColor3 = C_MUTED
espDistInput.TextColor3 = C_ORANGE
espDistInput.TextSize = 9
espDistInput.Font = FONT_BOLD
espDistInput.ClearTextOnFocus = false
espDistInput.Active = true
espDistInput.Parent = espDistRow
Instance.new("UICorner", espDistInput).CornerRadius = UDim.new(1, 0)

local espFilterBtn = cleanText(Instance.new("TextButton"))
espFilterBtn.Name = "EspFilterModeBtn"
espFilterBtn.Size = UDim2.new(0.3, -2, 1, 0)
espFilterBtn.Position = UDim2.new(0.7, 2, 0, 0)
espFilterBtn.BackgroundColor3 = C_CARD
espFilterBtn.BorderSizePixel = 0
espFilterBtn.Text = "ALL"
espFilterBtn.TextColor3 = C_TEXT
espFilterBtn.TextSize = 8
espFilterBtn.Font = FONT_BOLD
espFilterBtn.AutoButtonColor = false
espFilterBtn.Active = true
espFilterBtn.Parent = espDistRow
Instance.new("UICorner", espFilterBtn).CornerRadius = UDim.new(1, 0)

local bottomActionRow = Instance.new("Frame")
bottomActionRow.Name = "BottomActionRow"
bottomActionRow.Size = UDim2.new(1, -12, 0, 22)
bottomActionRow.Position = UDim2.fromOffset(6, 173)
bottomActionRow.BackgroundTransparency = 1
bottomActionRow.Active = false
bottomActionRow.Parent = fullMenuFrame

local resetMenuBtn = cleanText(Instance.new("TextButton"))
resetMenuBtn.Name = "FullMenuResetBtn"
resetMenuBtn.Size = UDim2.new(1 / 3, -2, 1, 0)
resetMenuBtn.Position = UDim2.fromOffset(0, 0)
resetMenuBtn.BackgroundColor3 = C_BLUE
resetMenuBtn.BorderSizePixel = 0
resetMenuBtn.Text = "Reset"
resetMenuBtn.TextColor3 = C_TEXT
resetMenuBtn.TextSize = 9
resetMenuBtn.Font = FONT_BOLD
resetMenuBtn.AutoButtonColor = false
resetMenuBtn.Active = true
resetMenuBtn.Parent = bottomActionRow
Instance.new("UICorner", resetMenuBtn).CornerRadius = UDim.new(0, 8)

local pinMenuBtn = cleanText(Instance.new("TextButton"))
pinMenuBtn.Name = "PinMenuBtn"
pinMenuBtn.Size = UDim2.new(1 / 3, -2, 1, 0)
pinMenuBtn.Position = UDim2.new(1 / 3, 1, 0, 0)
pinMenuBtn.BackgroundColor3 = C_CARD
pinMenuBtn.BorderSizePixel = 0
pinMenuBtn.Text = "PIN:OFF"
pinMenuBtn.TextColor3 = C_TEXT
pinMenuBtn.TextSize = 8
pinMenuBtn.Font = FONT_BOLD
pinMenuBtn.AutoButtonColor = false
pinMenuBtn.Active = true
pinMenuBtn.Parent = bottomActionRow
Instance.new("UICorner", pinMenuBtn).CornerRadius = UDim.new(0, 8)

local offSwitchBtn = cleanText(Instance.new("TextButton"))
offSwitchBtn.Name = "ScriptOffSwitch"
offSwitchBtn.Size = UDim2.new(1 / 3, -2, 1, 0)
offSwitchBtn.Position = UDim2.new(2 / 3, 2, 0, 0)
offSwitchBtn.BackgroundColor3 = C_RED_BTN
offSwitchBtn.BorderSizePixel = 0
offSwitchBtn.Text = "OFF"
offSwitchBtn.TextColor3 = C_TEXT
offSwitchBtn.TextSize = 10
offSwitchBtn.Font = FONT_BOLD
offSwitchBtn.AutoButtonColor = false
offSwitchBtn.Active = true
offSwitchBtn.Parent = bottomActionRow
Instance.new("UICorner", offSwitchBtn).CornerRadius = UDim.new(0, 8)

local function getViewportBounds()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local guiSize = gui.AbsoluteSize
	local w = (guiSize.X > 10) and guiSize.X or vp.X
	local h = (guiSize.Y > 10) and guiSize.Y or vp.Y
	return w, h
end

clampFrameToScreen = function(frame, fallbackSize, isMicroTarget, force)
	if isDestroyed or not frame or not frame.Parent then return end
	if isDraggingFrame and not force then return end
	local vpW, vpH = getViewportBounds()
	local w = frame.Size.X.Offset
	local h = frame.Size.Y.Offset
	if w <= 0 or h <= 0 then
		w = fallbackSize and fallbackSize.X.Offset or math.max(1, frame.AbsoluteSize.X)
		h = fallbackSize and fallbackSize.Y.Offset or math.max(1, frame.AbsoluteSize.Y)
	end
	local margin = 4
	local curX = (frame.Position.X.Scale * vpW) + frame.Position.X.Offset
	local curY = (frame.Position.Y.Scale * vpH) + frame.Position.Y.Offset
	local nextX = math.clamp(curX, margin, math.max(margin, vpW - w - margin))
	local nextY = math.clamp(curY, margin, math.max(margin, vpH - h - margin))
	if math.abs(nextX - curX) > 1 or math.abs(nextY - curY) > 1 then
		frame.Position = UDim2.fromOffset(math.floor(nextX + 0.5), math.floor(nextY + 0.5))
	end
	if isMicroTarget then microPos = frame.Position else menuPos = frame.Position end
end

layoutFullMenu = function()
	if isDestroyed then return end
	local memExpanded = not state.memListCollapsed
	memFoldBtn.Text = memExpanded and "−" or "+"
	memSearch.Visible = memExpanded
	memAddNickBtn.Visible = memExpanded
	memScroll.Visible = memExpanded

	local quickOpen = (not memExpanded) and state.memQuickOpen
	memQuickFrame.Visible = quickOpen

	local memH = 22
	if memExpanded then memH = 93 elseif quickOpen then memH = 74 end
	memSec.Size = UDim2.new(1, -12, 0, memH)
	memSec.Position = UDim2.fromOffset(6, 32)

	local curY = 32 + memH + 6
	hbaRow.Position = UDim2.fromOffset(6, curY)
	curY = curY + SLIDER_H + 4
	espDistRow.Position = UDim2.fromOffset(6, curY)
	curY = curY + SLIDER_H + 6
	bottomActionRow.Position = UDim2.fromOffset(6, curY)
	curY = curY + 22 + 8

	fullMenuFrame.Size = UDim2.fromOffset(FULL_MENU_W, curY)
	if state.fullMenu and not state.micro then mainFrame.Size = fullMenuFrame.Size end
	clampFrameToScreen(mainFrame, fullMenuFrame.Size, false, true)
end

-- 단축화 메뉴 그리드 (4줄)
local gridHolder = Instance.new("Frame")
gridHolder.Name = "ShortcutGrid"
gridHolder.Size = UDim2.new(1, -PAD_X * 2, 1, -(GRID_TOP + BOTTOM_PAD))
gridHolder.Position = UDim2.fromOffset(PAD_X, GRID_TOP)
gridHolder.BackgroundTransparency = 1
gridHolder.Active = true
gridHolder.Parent = mainFrame

local gridLayout = Instance.new("UIListLayout", gridHolder)
gridLayout.FillDirection = Enum.FillDirection.Vertical
gridLayout.Padding = UDim.new(0, TILE_GAP)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

local function makeShortcutRow(order, rowHeight)
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, rowHeight)
	row.BackgroundTransparency = 1
	row.Active = true
	row.Parent = gridHolder
	local hl = Instance.new("UIListLayout", row)
	hl.FillDirection = Enum.FillDirection.Horizontal
	hl.Padding = UDim.new(0, TILE_GAP)
	hl.SortOrder = Enum.SortOrder.LayoutOrder
	return row
end

local function makeCircleBtn(parent, order, txt, w, h, bg, tSize, tColor)
	local b = cleanText(Instance.new("TextButton"))
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = bg or C_DARK_GRAY
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = tColor or C_TEXT
	b.TextSize = tSize or 10
	b.Font = FONT_BOLD
	b.AutoButtonColor = false
	b.Active = true
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	return b
end

-- 1번째 줄: AFK(2칸) + 전체 메뉴 확장(+)(1칸) + 마이크로 토글(x)(1칸)
local row1 = makeShortcutRow(1, TILE_SIZE)
local afkBtn = makeCircleBtn(row1, 1, "AFK", DUAL_W, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)
local expandPlaceholderBtn = makeCircleBtn(row1, 2, "+", TILE_SIZE, TILE_SIZE, C_ORANGE, 12, C_WHITE)
local xCloseBtn = makeCircleBtn(row1, 3, "x", TILE_SIZE, TILE_SIZE, C_RED_BTN, 13, C_TEXT)

-- 2번째 줄: AIR, NC, BR, LB
local row2 = makeShortcutRow(2, TILE_SIZE)
local airBtn = makeCircleBtn(row2, 1, "AIR", TILE_SIZE, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)
local ncTile = makeCircleBtn(row2, 2, "NC", TILE_SIZE, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)
local brTile = makeCircleBtn(row2, 3, "BR", TILE_SIZE, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)
local lbTile = makeCircleBtn(row2, 4, "LB", TILE_SIZE, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)

-- 3번째 줄: HBA(2칸) + HBA 입력 칸(2칸)
local row3 = makeShortcutRow(3, TILE_SIZE)
local hbaTile = makeCircleBtn(row3, 1, "HBA", DUAL_W, TILE_SIZE, C_DARK_GRAY, 9, C_TEXT)
hbaTile.TextWrapped = true
hbaTile.LineHeight = 0.92

local hbSizeBox = cleanText(Instance.new("TextBox"))
hbSizeBox.Name = "HitboxSizeInput"
hbSizeBox.LayoutOrder = 2
hbSizeBox.Size = UDim2.fromOffset(DUAL_W, TILE_SIZE)
hbSizeBox.BackgroundColor3 = C_DARK_INPUT
hbSizeBox.BorderSizePixel = 0
hbSizeBox.Text = tostring(state.hitboxSize)
hbSizeBox.PlaceholderText = "5"
hbSizeBox.PlaceholderColor3 = C_MUTED
hbSizeBox.TextColor3 = C_ORANGE
hbSizeBox.TextSize = 10
hbSizeBox.Font = FONT_BOLD
hbSizeBox.ClearTextOnFocus = false
hbSizeBox.Active = true
hbSizeBox.Parent = row3
Instance.new("UICorner", hbSizeBox).CornerRadius = UDim.new(1, 0)

-- 4번째 줄: ESP(2칸) + ESP 거리 입력 칸(2칸, HBA 입력 칸과 동일 배경색)
local row4 = makeShortcutRow(4, TILE_SIZE)
local espBtn = makeCircleBtn(row4, 1, "ESP", DUAL_W, TILE_SIZE, C_DARK_GRAY, 10, C_TEXT)

local espDistQuickBox = cleanText(Instance.new("TextBox"))
espDistQuickBox.Name = "EspDistQuickInput"
espDistQuickBox.LayoutOrder = 2
espDistQuickBox.Size = UDim2.fromOffset(DUAL_W, TILE_SIZE)
espDistQuickBox.BackgroundColor3 = C_DARK_INPUT
espDistQuickBox.BorderSizePixel = 0
espDistQuickBox.Text = tostring(state.espMaxDist)
espDistQuickBox.PlaceholderText = "15"
espDistQuickBox.PlaceholderColor3 = C_MUTED
espDistQuickBox.TextColor3 = C_ORANGE
espDistQuickBox.TextSize = 10
espDistQuickBox.Font = FONT_BOLD
espDistQuickBox.ClearTextOnFocus = false
espDistQuickBox.Active = true
espDistQuickBox.Parent = row4
Instance.new("UICorner", espDistQuickBox).CornerRadius = UDim.new(1, 0)

local function refreshSliderVisual()
	if isDestroyed then return end
	local rHba = math.clamp(state.fillRatio, 0, 1)
	sliderFill.Size = UDim2.new(rHba, 0, 1, 0)
	sliderTagLabel.TextColor3 = (rHba > 0.55) and C_BLACK or C_TEXT
end

local function refreshSelectedTopBar()
	if isDestroyed then return end
	local names = {}
	for k, entry in pairs(memoryEntries) do
		if selectedKeys[k] and entry then table.insert(names, entry.displayName) end
	end
	if #names > 0 then
		memSelectedBar.Text = table.concat(names, ", ")
		memSelectedBar.TextColor3 = C_ORANGE
	else
		memSelectedBar.Text = "MEM"
		memSelectedBar.TextColor3 = C_TEXT
	end
end

local function refreshBtnVisual()
	if isDestroyed then return end
	if state.airPlatform and state.airMode == "stair" then
		airBtn.BackgroundColor3 = C_WHITE
		airBtn.TextColor3 = C_BLACK
	elseif state.airPlatform then
		airBtn.BackgroundColor3 = C_ORANGE
		airBtn.TextColor3 = C_BLACK
	else
		airBtn.BackgroundColor3 = C_DARK_GRAY
		airBtn.TextColor3 = C_TEXT
	end
	airBtn.Text = "AIR"

	afkBtn.BackgroundColor3 = state.afkGuard and C_ORANGE or C_DARK_GRAY
	afkBtn.TextColor3 = state.afkGuard and C_BLACK or C_TEXT

	brTile.BackgroundColor3 = state.fullBrightNoFog and C_ORANGE or C_DARK_GRAY
	brTile.TextColor3 = state.fullBrightNoFog and C_BLACK or C_TEXT

	lbTile.BackgroundColor3 = (state.lbEnabled or state.espOutlineEnabled) and C_ORANGE or C_DARK_GRAY
	lbTile.TextColor3 = (state.lbEnabled or state.espOutlineEnabled) and C_BLACK or C_TEXT

	ncTile.BackgroundColor3 = state.noclip and C_ORANGE or C_DARK_GRAY
	ncTile.TextColor3 = state.noclip and C_BLACK or C_TEXT

	if state.espCc and state.espOnlySelected then
		espBtn.Text = "S-ESP"
		espBtn.BackgroundColor3 = C_GREEN
		espBtn.TextColor3 = C_BLACK
	elseif state.espCc then
		espBtn.Text = "ESP"
		espBtn.BackgroundColor3 = C_ORANGE
		espBtn.TextColor3 = C_BLACK
	else
		espBtn.Text = "ESP"
		espBtn.BackgroundColor3 = C_DARK_GRAY
		espBtn.TextColor3 = C_TEXT
	end

	if state.hitboxEnabled and state.dEspHitbox then
		hbaTile.Text = "HBA\nD-ESP"
		hbaTile.TextSize = 8
		hbaTile.BackgroundColor3 = C_WHITE
		hbaTile.TextColor3 = C_BLACK
	elseif state.hitboxEnabled then
		hbaTile.Text = "HBA"
		hbaTile.TextSize = 10
		hbaTile.BackgroundColor3 = C_ORANGE
		hbaTile.TextColor3 = C_BLACK
	else
		hbaTile.Text = "HBA"
		hbaTile.TextSize = 10
		hbaTile.BackgroundColor3 = C_DARK_GRAY
		hbaTile.TextColor3 = C_TEXT
	end

	if state.espOnlySelected then
		espFilterBtn.Text = "SEL"
		espFilterBtn.BackgroundColor3 = C_GREEN
		espFilterBtn.TextColor3 = C_BLACK
	else
		espFilterBtn.Text = "ALL"
		espFilterBtn.BackgroundColor3 = C_CARD
		espFilterBtn.TextColor3 = C_TEXT
	end

	pinMenuBtn.Text = state.menuPinned and "PIN:ON" or "PIN:OFF"
	pinMenuBtn.BackgroundColor3 = state.menuPinned and C_ORANGE or C_CARD
	pinMenuBtn.TextColor3 = state.menuPinned and C_BLACK or C_TEXT

	expandPlaceholderBtn.Text = state.fullMenu and "−" or "+"
	expandPlaceholderBtn.BackgroundColor3 = C_ORANGE
	expandPlaceholderBtn.TextColor3 = C_WHITE

	refreshSelectedTopBar()
	refreshSliderVisual()
end

local function invalidateAllEspEntries()
	for k in pairs(espEntries) do
		if espEntries[k].highlight then pcall(function() espEntries[k].highlight:Destroy() end) end
		if espEntries[k].billboard then pcall(function() espEntries[k].billboard:Destroy() end) end
		espEntries[k] = nil
	end
end

local function createStatusRow(parent, order, entryKey, entry)
	local picked = isPlayerKeySelected(entryKey)
	local rowBtn = Instance.new("TextButton")
	rowBtn.LayoutOrder = order
	rowBtn.Size = UDim2.new(1, -4, 0, 17)
	rowBtn.BackgroundColor3 = picked and C_CARD or C_PANEL
	rowBtn.BorderSizePixel = 0
	rowBtn.Text = ""
	rowBtn.AutoButtonColor = false
	rowBtn.Active = true
	rowBtn.Parent = parent
	Instance.new("UICorner", rowBtn).CornerRadius = UDim.new(0, 4)

	if entry.active then
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(7, 7)
		dot.Position = UDim2.new(0, 6, 0.5, -3.5)
		dot.BackgroundColor3 = C_GREEN
		dot.BorderSizePixel = 0
		dot.Active = false
		dot.Parent = rowBtn
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		local nameLbl = cleanText(Instance.new("TextLabel"))
		nameLbl.Size = UDim2.new(1, -22, 1, 0)
		nameLbl.Position = UDim2.new(0, 17, 0, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = entry.displayName
		nameLbl.TextColor3 = picked and C_GREEN or C_TEXT
		nameLbl.TextSize = 9
		nameLbl.Font = FONT_MED
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextYAlignment = Enum.TextYAlignment.Center
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Active = false
		nameLbl.Parent = rowBtn
	else
		local nameLbl = cleanText(Instance.new("TextLabel"))
		nameLbl.Size = UDim2.new(1, -36, 1, 0)
		nameLbl.Position = UDim2.new(0, 6, 0, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = entry.displayName
		nameLbl.TextColor3 = picked and C_GREEN or C_MUTED
		nameLbl.TextSize = 9
		nameLbl.Font = FONT_MED
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextYAlignment = Enum.TextYAlignment.Center
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Active = false
		nameLbl.Parent = rowBtn

		local offLbl = cleanText(Instance.new("TextLabel"))
		offLbl.Size = UDim2.new(0, 26, 1, 0)
		offLbl.Position = UDim2.new(1, -29, 0, 0)
		offLbl.BackgroundTransparency = 1
		offLbl.Text = "off"
		offLbl.TextColor3 = C_LIGHT_GRAY
		offLbl.TextSize = 8
		offLbl.Font = FONT_MED
		offLbl.TextXAlignment = Enum.TextXAlignment.Right
		offLbl.TextYAlignment = Enum.TextYAlignment.Center
		offLbl.Active = false
		offLbl.Parent = rowBtn
	end

	rowBtn.Activated:Connect(function()
		if isPlayerKeySelected(entryKey) then selectedKeys[entryKey] = nil else selectedKeys[entryKey] = true end
		refreshBtnVisual()
		refreshMemoryUI()
		if state.espCc or state.espOutlineEnabled then invalidateAllEspEntries() end
		if state.hitboxEnabled and state.dEspHitbox then stepHitboxes() end
	end)
end

local function getFilteredMemoryKeys(filterText)
	local q = string.lower(string.match(filterText or "", "^%s*(.-)%s*$") or "")
	local keys = {}
	for k, entry in pairs(memoryEntries) do
		if q == "" or string.find(string.lower(entry.displayName), q, 1, true) or string.find(k, q, 1, true) then
			table.insert(keys, k)
		end
	end
	table.sort(keys, function(a, b)
		local ea, eb = memoryEntries[a], memoryEntries[b]
		local sa = selectedKeys[a] and 1 or 0
		local sb = selectedKeys[b] and 1 or 0
		if sa ~= sb then return sa > sb end
		local aa = (ea and ea.active) and 1 or 0
		local ab = (eb and eb.active) and 1 or 0
		if aa ~= ab then return aa > ab end
		return (ea and ea.displayName or a) < (eb and eb.displayName or b)
	end)
	return keys
end

refreshMemoryUI = function()
	if isDestroyed then return end
	syncPlayersToMemory()
	for _, c in ipairs(memQuickFrame:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
	for _, c in ipairs(memScroll:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end

	local selectedOnlyKeys = {}
	for k, isSel in pairs(selectedKeys) do
		if isSel and memoryEntries[k] then table.insert(selectedOnlyKeys, k) end
	end
	table.sort(selectedOnlyKeys, function(a, b)
		local ea, eb = memoryEntries[a], memoryEntries[b]
		return (ea and ea.displayName or a) < (eb and eb.displayName or b)
	end)

	if #selectedOnlyKeys == 0 then
		local l = cleanText(Instance.new("TextLabel"))
		l.Size = UDim2.new(1, 0, 0, 17)
		l.BackgroundTransparency = 1
		l.Text = "NONE"
		l.TextColor3 = C_MUTED
		l.TextSize = 9
		l.Font = FONT_MED
		l.Parent = memQuickFrame
	else
		for idx, k in ipairs(selectedOnlyKeys) do createStatusRow(memQuickFrame, idx, k, memoryEntries[k]) end
	end

	local allKeys = getFilteredMemoryKeys(memSearch.Text)
	if #allKeys == 0 then
		local l = cleanText(Instance.new("TextLabel"))
		l.Size = UDim2.new(1, 0, 0, 17)
		l.BackgroundTransparency = 1
		l.Text = "NONE"
		l.TextColor3 = C_MUTED
		l.TextSize = 9
		l.Font = FONT_MED
		l.Parent = memScroll
	else
		for idx, k in ipairs(allKeys) do createStatusRow(memScroll, idx, k, memoryEntries[k]) end
	end
	refreshSelectedTopBar()
end

local function addOfflineOrNickFromInput()
	local raw = string.match(memSearch.Text or "", "^%s*(.-)%s*$") or ""
	if raw == "" then return end
	local isOnline = false
	for _, op in ipairs(Players:GetPlayers()) do
		if op ~= player and (normKey(op.DisplayName) == normKey(raw) or normKey(op.Name) == normKey(raw)) then
			isOnline = true
			raw = op.DisplayName
			break
		end
	end
	local k = upsertMemoryEntry(raw, isOnline)
	if k then
		selectedKeys[k] = true
		memSearch.Text = ""
		refreshBtnVisual()
		refreshMemoryUI()
		if state.espCc or state.espOutlineEnabled then invalidateAllEspEntries() end
		if state.hitboxEnabled and state.dEspHitbox then stepHitboxes() end
	end
end

local function applyViewMode()
	if isDestroyed then return end
	microFrame.Visible = state.micro
	mainFrame.Visible = not state.micro
	fullMenuFrame.Visible = (not state.micro) and state.fullMenu
	gridHolder.Visible = (not state.micro) and (not state.fullMenu)

	if state.micro then
		microFrame.Position = microPos
		clampFrameToScreen(microFrame, MICRO_SIZE, true, true)
	elseif state.fullMenu then
		mainFrame.Position = menuPos
		layoutFullMenu()
		refreshMemoryUI()
	else
		mainFrame.Position = menuPos
		mainFrame.Size = EXPANDED_SIZE
		clampFrameToScreen(mainFrame, EXPANDED_SIZE, false, true)
	end
	refreshBtnVisual()
end

local function setMicroMode(on)
	if isDestroyed then return end
	state.micro = on
	if on then state.fullMenu = false end
	applyViewMode()
end

local function setFullMenuMode(on)
	if isDestroyed then return end
	state.micro = false
	state.fullMenu = on
	applyViewMode()
end

local function getCharAndRoot()
	local char = player.Character
	if not char then return nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then return char, nil end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, ((hrp and hrp:IsA("BasePart")) and hrp or nil)
end

local function isAfkHazard(p)
	local char = player.Character
	if not p or not p.Parent or (char and p:IsDescendantOf(char)) then return false end
	if p:IsA("SpawnLocation") or p:IsA("Seat") or p:IsA("VehicleSeat") then return false end
	local n = string.lower(p.Name)
	for _, k in ipairs(HAZARDS) do if string.find(n, k, 1, true) then return true end end
	if p.Parent and p.Parent ~= Workspace then
		local pn = string.lower(p.Parent.Name)
		for _, k in ipairs(HAZARDS) do if string.find(pn, k, 1, true) then return true end end
	end
	if p:IsA("BasePart") then
		for _, child in ipairs(p:GetChildren()) do
			if child:IsA("BodyVelocity") or child:IsA("BodyPosition") or child:IsA("LinearVelocity") or child:IsA("VectorForce") or child:IsA("AlignPosition") then
				return true
			end
		end
		return p.Size.Magnitude < 120 and (p:FindFirstChildOfClass("TouchTransmitter") ~= nil or p:FindFirstChildOfClass("Script") ~= nil)
	end
	return false
end

local function guardAfkPart(p)
	if not state.afkGuard or not isAfkHazard(p) or not p:IsA("BasePart") then return end
	guarded[p] = true
	pcall(function()
		p.CanTouch = false
		p.CanQuery = false
		if not p.Anchored and p.Size.Magnitude < 40 then p.CanCollide = false end
	end)
end

local function unguardAfkParts()
	for p in pairs(guarded) do
		if p and p.Parent then pcall(function() p.CanTouch = true p.CanQuery = true end) end
		guarded[p] = nil
	end
end

local function setAfkHumanoidStatesEnabled(h, enabled)
	if not h then return end
	pcall(function()
		for _, st in ipairs({ Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.PlatformStand, Enum.HumanoidStateType.Physics }) do
			h:SetStateEnabled(st, enabled)
		end
	end)
end

local function enforceAfkImmunity()
	local char, root = getCharAndRoot()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not state.afkGuard or not hum or not root or not char or isDestroyed then return end
	pcall(function()
		if hum.PlatformStand then hum.PlatformStand = false end
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.PlatformStand or st == Enum.HumanoidStateType.Physics then
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end
		if root.Anchored then root.Anchored = false end
	end)
end

local function stepAfkGuard(dt)
	if isDestroyed or not state.afkGuard then return end
	local char, root = getCharAndRoot()
	if not char or not root then return end

	afkImmTimer = afkImmTimer + dt
	if afkImmTimer >= 0.1 then
		afkImmTimer = 0
		enforceAfkImmunity()
	end

	afkScanTimer = afkScanTimer + dt
	if afkScanTimer >= 0.12 then
		afkScanTimer = 0
		pcall(function()
			afkOvp.FilterDescendantsInstances = { char }
			for _, p in ipairs(Workspace:GetPartBoundsInRadius(root.Position, 24, afkOvp)) do
				if not guarded[p] then guardAfkPart(p) end
			end
		end)
	end

	pcall(function()
		root.AssemblyAngularVelocity = Vector3.zero
	end)
end

local function setAfkGuard(on)
	if isDestroyed then return end
	state.afkGuard = on
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if on then
		setAfkHumanoidStatesEnabled(hum, false)
		enforceAfkImmunity()
	else
		unguardAfkParts()
		setAfkHumanoidStatesEnabled(hum, true)
	end
	refreshBtnVisual()
end

track(Workspace.DescendantAdded:Connect(function(d)
	if isDestroyed or not state.afkGuard then return end
	if d:IsA("BasePart") then guardAfkPart(d)
	elseif d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") then guardAfkPart(d.Parent) end
end))

local function snapshotAtmosphere(atm)
	if savedAtmospheres[atm] == nil then
		savedAtmospheres[atm] = {
			Density = atm.Density, Offset = atm.Offset, Glare = atm.Glare,
			Haze = atm.Haze, Color = atm.Color, Decay = atm.Decay,
		}
	end
end

local function applyFullBrightNoFog()
	if isDestroyed or not state.fullBrightNoFog then return end
	pcall(function()
		if not savedLighting then
			savedLighting = {
				Brightness = Lighting.Brightness, GlobalShadows = Lighting.GlobalShadows,
				ClockTime = Lighting.ClockTime, FogStart = Lighting.FogStart,
				FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor,
			}
		end
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
		Lighting.ClockTime = 14
		Lighting.FogStart = 1e5
		Lighting.FogEnd = 1e6
		for _, inst in ipairs(Lighting:GetDescendants()) do
			if inst:IsA("Atmosphere") then
				snapshotAtmosphere(inst)
				inst.Density = 0
				inst.Haze = 0
				inst.Glare = 0
			end
		end
	end)
end

local function restoreFullBrightNoFog()
	pcall(function()
		for atm, snap in pairs(savedAtmospheres) do
			if atm and atm.Parent and type(snap) == "table" then
				atm.Density = snap.Density atm.Offset = snap.Offset atm.Glare = snap.Glare
				atm.Haze = snap.Haze atm.Color = snap.Color atm.Decay = snap.Decay
			end
			savedAtmospheres[atm] = nil
		end
		for _, inst in ipairs(Lighting:GetDescendants()) do
			if inst:IsA("Atmosphere") and not savedAtmospheres[inst] then
				inst.Density = 0
				inst.Haze = 0
			end
		end
		if savedLighting then
			Lighting.Brightness = savedLighting.Brightness
			Lighting.GlobalShadows = savedLighting.GlobalShadows
			Lighting.ClockTime = savedLighting.ClockTime
			Lighting.FogStart = savedLighting.FogStart
			Lighting.FogEnd = savedLighting.FogEnd
			Lighting.FogColor = savedLighting.FogColor
			savedLighting = nil
		else
			Lighting.FogStart = 0
			Lighting.FogEnd = 1e5
		end
	end)
end

local function setFullBrightNoFog(on)
	if isDestroyed then return end
	state.fullBrightNoFog = on
	if on then applyFullBrightNoFog() else restoreFullBrightNoFog() end
	refreshBtnVisual()
end

local function setPlayerListHidden(hidden)
	pcall(function()
		if hidden then
			if savedPlayerListCoreGui == nil then
				local ok, cur = pcall(function() return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList) end)
				savedPlayerListCoreGui = ok and cur or true
			end
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		else
			if savedPlayerListCoreGui ~= nil then
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, savedPlayerListCoreGui)
				savedPlayerListCoreGui = nil
			else
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
			end
		end
	end)
end

local function removeEspEntry(op)
	local entry = espEntries[op]
	if entry then
		if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
		if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
		espEntries[op] = nil
	end
end

local function clearAllEsp()
	for op in pairs(espEntries) do removeEspEntry(op) end
end

local function shouldShowTargetForPlayer(op)
	if state.espOnlySelected then return isPlayerSelected(op) or isFriendPlayer(op) end
	return true
end

local function getStyleForPlayer(op)
	if isPlayerSelected(op) or isFriendPlayer(op) then
		return C_GREEN, C_BLACK, C_GREEN, C_GREEN
	else
		return C_BLACK, C_TEXT, C_LIGHT_GRAY, C_ORANGE
	end
end

local function ensureEspForPlayer(op, tChar)
	local headOrRoot = tChar and (tChar:FindFirstChild("Head") or tChar:FindFirstChild("HumanoidRootPart"))
	if not tChar or not headOrRoot or not headOrRoot:IsA("BasePart") then removeEspEntry(op) return nil end
	local entry = espEntries[op]
	if entry and (entry.char ~= tChar or (state.espCc and (not entry.billboard or not entry.billboard.Parent or entry.billboard.Adornee ~= headOrRoot))) then
		removeEspEntry(op)
		entry = nil
	end
	local pillBg, textCol, ringCol, outlineCol = getStyleForPlayer(op)
	if state.espCc then
		if not entry or not entry.billboard or not entry.billboard.Parent then
			local bb = Instance.new("BillboardGui")
			bb.Name = "CcEspTag" bb.Adornee = headOrRoot bb.Size = UDim2.fromOffset(132, 24)
			bb.StudsOffset = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.Parent = gui

			local pill = Instance.new("Frame")
			pill.Name = "RingPill" pill.Size = UDim2.fromScale(1, 1) pill.BackgroundColor3 = pillBg
			pill.BackgroundTransparency = 0.78 pill.BorderSizePixel = 0 pill.Parent = bb
			Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

			local pillStroke = Instance.new("UIStroke", pill)
			pillStroke.Name = "OuterRing" pillStroke.Color = ringCol pillStroke.Transparency = 0.25 pillStroke.Thickness = 1.5

			local lbl = cleanText(Instance.new("TextLabel"))
			lbl.Size = UDim2.new(1, -12, 1, 0) lbl.Position = UDim2.fromOffset(6, 0) lbl.BackgroundTransparency = 1
			lbl.TextColor3 = textCol lbl.TextSize = 9 lbl.Font = FONT_BOLD lbl.TextTruncate = Enum.TextTruncate.AtEnd lbl.Parent = pill

			entry = entry or { char = tChar, rootPart = headOrRoot, highlight = nil }
			entry.char = tChar entry.rootPart = headOrRoot entry.billboard = bb entry.pill = pill entry.stroke = pillStroke entry.label = lbl
			espEntries[op] = entry
		else
			if entry.pill then entry.pill.BackgroundColor3 = pillBg entry.pill.BackgroundTransparency = 0.78 end
			if entry.stroke then entry.stroke.Color = ringCol entry.stroke.Transparency = 0.25 end
			if entry.label then entry.label.TextColor3 = textCol end
		end
	elseif entry and entry.billboard then
		pcall(function() entry.billboard:Destroy() end)
		entry.billboard = nil entry.pill = nil entry.stroke = nil entry.label = nil
	end
	if state.espOutlineEnabled then
		entry = entry or { char = tChar, rootPart = headOrRoot, highlight = nil, billboard = nil }
		entry.char = tChar entry.rootPart = headOrRoot espEntries[op] = entry
		if not entry.highlight or not entry.highlight.Parent then
			local hl = Instance.new("Highlight")
			hl.Name = "CcEspHighlight" hl.Adornee = tChar hl.FillTransparency = 1
			hl.OutlineColor = outlineCol hl.OutlineTransparency = 0 hl.Parent = tChar
			entry.highlight = hl
		else
			entry.highlight.Adornee = tChar entry.highlight.OutlineColor = outlineCol
		end
	elseif entry and entry.highlight then
		pcall(function() entry.highlight:Destroy() end)
		entry.highlight = nil
	end
	return entry
end

local function stepEspCc()
	if isDestroyed or (not state.espCc and not state.espOutlineEnabled) then clearAllEsp() return end
	local _, myRoot = getCharAndRoot()
	local maxDist = math.clamp(tonumber(state.espMaxDist) or ESP_DEFAULT_DIST, 1, ESP_MAX_DIST_LIMIT)
	local activePlayers = {}
	for _, op in ipairs(Players:GetPlayers()) do
		if op ~= player and op.Character and shouldShowTargetForPlayer(op) then
			local tRoot = op.Character:FindFirstChild("HumanoidRootPart") or op.Character:FindFirstChild("Head")
			local dist = (myRoot and myRoot.Parent and tRoot and tRoot:IsA("BasePart")) and (myRoot.Position - tRoot.Position).Magnitude or nil
			if dist == nil or dist <= maxDist then
				activePlayers[op] = true
				local entry = ensureEspForPlayer(op, op.Character)
				if state.espCc and entry and entry.label then
					entry.label.Text = dist and string.format("%s · %dm", op.DisplayName, math.floor(dist + 0.5)) or op.DisplayName
				end
			end
		end
	end
	for op in pairs(espEntries) do if not activePlayers[op] then removeEspEntry(op) end end
end

local function cycleEspMode()
	if isDestroyed then return end
	if state.espCc and not state.espOnlySelected then state.espOnlySelected = true
	elseif state.espCc and state.espOnlySelected then state.espCc = false state.espOnlySelected = false
	else state.espCc = true state.espOnlySelected = false end
	invalidateAllEspEntries() espTimer = 0 stepEspCc() refreshBtnVisual()
	if state.hitboxEnabled and state.dEspHitbox then stepHitboxes() end
end

local function toggleEspOnlySelected()
	if isDestroyed then return end
	state.espOnlySelected = not state.espOnlySelected
	if state.espCc or state.espOutlineEnabled then invalidateAllEspEntries() stepEspCc() end
	refreshBtnVisual()
	if state.hitboxEnabled and state.dEspHitbox then stepHitboxes() end
end

local function setLbToggle(on)
	if isDestroyed then return end
	state.lbEnabled = on state.espOutlineEnabled = on setPlayerListHidden(on)
	if state.espCc or state.espOutlineEnabled then espTimer = 0 stepEspCc() else clearAllEsp() end
	refreshBtnVisual()
end

local function setNoclipChar(on)
	local char = player.Character
	if not char then return end
	if on then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				if savedColl[d] == nil then savedColl[d] = d.CanCollide end
				pcall(function() d.CanCollide = false end)
			end
		end
	else
		for p, v in pairs(savedColl) do
			if p and p.Parent then pcall(function() p.CanCollide = v end) end
			savedColl[p] = nil
		end
	end
end

local function setNoclip(on)
	if isDestroyed then return end
	state.noclip = on setNoclipChar(on) refreshBtnVisual()
end

local function destroyAirPlatform()
	fixedPlatformCenterY = nil
	if airPart then pcall(function() airPart:Destroy() end) airPart = nil end
end

local function ensureAirPlatform()
	if airPart and airPart.Parent then return airPart end
	if airPart then pcall(function() airPart:Destroy() end) end
	local part = Instance.new("Part")
	part.Name = "AirPlatformPart" part.Size = Vector3.new(10, 0.6, 10) part.Anchored = true
	part.CanCollide = true part.CanTouch = false part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic part.Color = C_LIGHT_GRAY
	part.Transparency = getAirPlatformTransparency() part.Parent = Workspace
	airPart = part
	return part
end

local function computeDesiredCenterY(root, partSizeY)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hipOffset = (hum and hum.HipHeight and hum.HipHeight > 0) and (hum.HipHeight + 2.0) or 3.3
	return root.Position.Y - hipOffset - (partSizeY * 0.5)
end

local function captureFixedPlatformHeight()
	local char, root = getCharAndRoot()
	if not char or not root then fixedPlatformCenterY = nil return end
	local part = ensureAirPlatform()
	fixedPlatformCenterY = computeDesiredCenterY(root, part.Size.Y)
end

local function stepAirPlatform()
	if isDestroyed or not state.airPlatform then destroyAirPlatform() return end
	local char, root = getCharAndRoot()
	if not char or not root then return end
	local part = ensureAirPlatform()
	local desiredY = computeDesiredCenterY(root, part.Size.Y)
	if fixedPlatformCenterY == nil then fixedPlatformCenterY = desiredY
	elseif state.airMode == "stair" and desiredY > fixedPlatformCenterY then fixedPlatformCenterY = desiredY end
	pcall(function()
		part.Color = C_LIGHT_GRAY
		part.Transparency = getAirPlatformTransparency()
		part.CFrame = CFrame.new(root.Position.X, fixedPlatformCenterY, root.Position.Z)
	end)
end

local function toggleAirPlatformOrStair()
	if isDestroyed then return end
	if not state.airPlatform then
		state.airPlatform = true
		state.airMode = "plate"
		captureFixedPlatformHeight()
		stepAirPlatform()
	elseif state.airMode == "plate" then
		state.airMode = "stair"
		captureFixedPlatformHeight()
		stepAirPlatform()
	else
		state.airPlatform = false
		state.airMode = "plate"
		destroyAirPlatform()
	end
	refreshBtnVisual()
end

local function restoreSingleSavedPart(part, orig)
	if not orig then return end
	if orig.outlineBox then pcall(function() orig.outlineBox:Destroy() end) orig.outlineBox = nil end
	if part and part.Parent then
		pcall(function()
			part.Size = orig.Size part.Transparency = orig.Transparency part.Color = orig.Color
			part.Material = orig.Material part.CanCollide = orig.CanCollide
		end)
	end
end

local function restoreSavedParts()
	for part, orig in pairs(savedParts) do restoreSingleSavedPart(part, orig) savedParts[part] = nil end
end

local function isEnemyPlayer(otherPlayer)
	if not otherPlayer or otherPlayer == player then return false end
	return otherPlayer.Team == nil or player.Team == nil or otherPlayer.Team ~= player.Team
end

local function ensureBlackOutlineBox(hrp, orig, showBlackOutline)
	if showBlackOutline then
		if not orig.outlineBox or not orig.outlineBox.Parent then
			local ok, box = pcall(function()
				local sb = Instance.new("SelectionBox")
				sb.Name = "DEspBlackOutline" sb.Adornee = hrp sb.Color3 = C_BLACK
				sb.LineThickness = 0.035 sb.Transparency = 0 sb.Parent = gui
				return sb
			end)
			if ok then orig.outlineBox = box end
		else
			orig.outlineBox.Adornee = hrp orig.outlineBox.Color3 = C_BLACK
		end
	elseif orig.outlineBox then
		pcall(function() orig.outlineBox:Destroy() end) orig.outlineBox = nil
	end
end

local function applyStandardHitboxToPart(hrp, sz, transp)
	if not savedParts[hrp] then
		savedParts[hrp] = { Size = hrp.Size, Transparency = hrp.Transparency, Color = hrp.Color, Material = hrp.Material, CanCollide = hrp.CanCollide, outlineBox = nil }
	end
	ensureBlackOutlineBox(hrp, savedParts[hrp], false)
	pcall(function()
		hrp.Size = Vector3.new(sz, sz, sz) hrp.Transparency = transp
		hrp.Color = Color3.new(1, 1, 1) hrp.Material = Enum.Material.Neon hrp.CanCollide = false
	end)
end

local function applyFlexibleHitboxToPart(hrp, distToTarget, baseReach, transp)
	if not savedParts[hrp] then
		savedParts[hrp] = { Size = hrp.Size, Transparency = hrp.Transparency, Color = hrp.Color, Material = hrp.Material, CanCollide = hrp.CanCollide, outlineBox = nil }
	end
	ensureBlackOutlineBox(hrp, savedParts[hrp], true)
	local minSpan = math.max(5, baseReach)
	local flexSpan = math.max(minSpan, (distToTarget or 0) + minSpan)
	pcall(function()
		hrp.Size = Vector3.new(flexSpan, flexSpan, flexSpan) hrp.Transparency = transp
		hrp.Color = Color3.new(1, 1, 1) hrp.Material = Enum.Material.Neon hrp.CanCollide = false
	end)
end

stepHitboxes = function()
	if isDestroyed or not state.hitboxEnabled then restoreSavedParts() return end
	local rangeLimit = math.clamp(tonumber(state.hitboxSize) or 5, 0.5, 500)
	local baseReach = math.max(5, rangeLimit * 0.25)
	local transp = getHitboxTransparency()
	local _, myRoot = getCharAndRoot()
	local myPos = (myRoot and myRoot.Parent) and myRoot.Position or nil
	local isSEspActive = (state.espCc and state.espOnlySelected)
	local activeHrps = {}
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if isEnemyPlayer(otherPlayer) and otherPlayer.Character then
			local hrp = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") and not isSafeZonePlayer(otherPlayer, hrp) then
				local distToTarget = myPos and (myPos - hrp.Position).Magnitude or 0
				if (not myPos) or (distToTarget <= rangeLimit) then
					local excludedBySEsp = state.dEspHitbox and isSEspActive and isPlayerSelected(otherPlayer)
					if state.dEspHitbox and not excludedBySEsp then activeHrps[hrp] = true applyFlexibleHitboxToPart(hrp, distToTarget, baseReach, transp)
					elseif not state.dEspHitbox then activeHrps[hrp] = true applyStandardHitboxToPart(hrp, rangeLimit, transp) end
				end
			end
		end
	end
	for part, orig in pairs(savedParts) do if not activeHrps[part] then restoreSingleSavedPart(part, orig) savedParts[part] = nil end end
end

local function cycleHbaToggle()
	if isDestroyed then return end
	if not state.hitboxEnabled then state.hitboxEnabled = true state.dEspHitbox = false
	elseif not state.dEspHitbox then state.hitboxEnabled = true state.dEspHitbox = true
	else state.hitboxEnabled = false state.dEspHitbox = false end
	refreshBtnVisual() stepHitboxes()
end

resetAllFeatures = function()
	if isDestroyed then return end
	state.airPlatform = false state.airMode = "plate" state.afkGuard = false state.fullBrightNoFog = false
	state.espOutlineEnabled = false state.espOnlySelected = false state.lbEnabled = false state.noclip = false
	state.hitboxEnabled = false state.dEspHitbox = false state.hitboxSize = 5 state.fillRatio = DEFAULT_FILL_RATIO
	state.airFillRatio = 0.3 state.espMaxDist = ESP_DEFAULT_DIST
	table.clear(selectedKeys)
	hbSizeBox.Text = tostring(state.hitboxSize)
	espDistInput.Text = tostring(state.espMaxDist)
	espDistQuickBox.Text = tostring(state.espMaxDist)
	ensureBaseFloor()
	destroyAirPlatform() unguardAfkParts() restoreFullBrightNoFog() setPlayerListHidden(false)
	setNoclipChar(false) restoreSavedParts() invalidateAllEspEntries()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	setAfkHumanoidStatesEnabled(hum, true)
	espTimer = 0
	if state.espCc or state.espOutlineEnabled then stepEspCc() else clearAllEsp() end
	refreshBtnVisual() refreshMemoryUI()
end

local function updateSliderFromX(screenX)
	local absPos, absSize = sliderTrack.AbsolutePosition.X, sliderTrack.AbsoluteSize.X
	if absSize <= 0 then return end
	local rounded = math.floor(math.clamp((screenX - absPos) / absSize, 0, 1) * 100 + 0.5) / 100
	state.fillRatio = rounded
	refreshBtnVisual()
	if state.hitboxEnabled then stepHitboxes() end
end

local function applyEspDistFromText(rawText)
	local raw = tonumber(string.match(rawText or "", "%d+"))
	if raw then state.espMaxDist = math.clamp(math.floor(raw + 0.5), 1, ESP_MAX_DIST_LIMIT) end
	espDistInput.Text = tostring(state.espMaxDist)
	espDistQuickBox.Text = tostring(state.espMaxDist)
	if state.espCc or state.espOutlineEnabled then stepEspCc() end
end

local function applyHitboxSizeText()
	local raw = tonumber(string.match(hbSizeBox.Text or "", "%d+%.?%d*"))
	if raw then state.hitboxSize = math.clamp(raw, 0.5, 500) end
	hbSizeBox.Text = tostring(state.hitboxSize)
	if state.hitboxEnabled then stepHitboxes() end
end

track(espBtn.Activated:Connect(cycleEspMode))
track(espFilterBtn.Activated:Connect(toggleEspOnlySelected))
track(airBtn.Activated:Connect(toggleAirPlatformOrStair))
track(afkBtn.Activated:Connect(function() setAfkGuard(not state.afkGuard) end))
track(brTile.Activated:Connect(function() setFullBrightNoFog(not state.fullBrightNoFog) end))
track(lbTile.Activated:Connect(function() setLbToggle(not state.lbEnabled) end))
track(resetMenuBtn.Activated:Connect(resetAllFeatures))
track(pinMenuBtn.Activated:Connect(function() state.menuPinned = not state.menuPinned refreshBtnVisual() end))
track(expandPlaceholderBtn.Activated:Connect(function() setFullMenuMode(not state.fullMenu) end))
track(fullBackBtn.Activated:Connect(function() setFullMenuMode(false) end))

track(memSelectedBar.Activated:Connect(function()
	if state.memListCollapsed then state.memQuickOpen = not state.memQuickOpen layoutFullMenu() refreshMemoryUI() end
end))
track(memFoldBtn.Activated:Connect(function()
	state.memListCollapsed = not state.memListCollapsed
	if not state.memListCollapsed then state.memQuickOpen = false end
	layoutFullMenu() refreshMemoryUI()
end))
track(memAddNickBtn.Activated:Connect(addOfflineOrNickFromInput))
track(memSearch.FocusLost:Connect(function(enterPressed)
	if enterPressed and string.match(memSearch.Text or "", "^%s*(.-)%s*$") ~= "" then addOfflineOrNickFromInput() end
end))
track(offSwitchBtn.Activated:Connect(function() cleanup() end))
track(xCloseBtn.Activated:Connect(function() setMicroMode(true) end))

do
	local lastTap, downTime, downPos, tracking, dragged = 0, 0, Vector3.zero, false, false
	track(microBtn.InputBegan:Connect(function(inp)
		if isDestroyed then return end
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			tracking = true dragged = false downTime = os.clock() downPos = inp.Position
		end
	end))
	track(UserInputService.InputChanged:Connect(function(inp)
		if not tracking then return end
		if (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) and (inp.Position - downPos).Magnitude > 5 then
			dragged = true
		end
	end))
	track(UserInputService.InputEnded:Connect(function(inp)
		if not tracking then return end
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			tracking = false
			local now = os.clock()
			if dragged or (now - downTime) > 0.6 then lastTap = 0 return end
			if lastTap > 0 and (now - lastTap) <= MICRO_DOUBLE_TAP_SEC then lastTap = 0 setMicroMode(false) else lastTap = now end
		end
	end))
end

track(ncTile.Activated:Connect(function() setNoclip(not state.noclip) end))
track(hbaTile.Activated:Connect(cycleHbaToggle))
track(espDistInput.FocusLost:Connect(function() applyEspDistFromText(espDistInput.Text) end))
track(espDistQuickBox.FocusLost:Connect(function() applyEspDistFromText(espDistQuickBox.Text) end))
track(hbSizeBox.FocusLost:Connect(applyHitboxSizeText))

track(memSearch:GetPropertyChangedSignal("Text"):Connect(function()
	if state.fullMenu and not state.memListCollapsed then refreshMemoryUI() end
end))

track(Players.PlayerAdded:Connect(function(op)
	if isDestroyed then return end
	if op ~= player then upsertMemoryEntry(op.DisplayName, true) end
	if state.fullMenu then refreshMemoryUI() end
	if state.espCc or state.espOutlineEnabled then stepEspCc() end
	if state.hitboxEnabled then stepHitboxes() end
end))

track(Players.PlayerRemoving:Connect(function(lp)
	if isDestroyed then return end
	local k = normKey(lp.DisplayName)
	if memoryEntries[k] then memoryEntries[k].active = false end
	local kUser = normKey(lp.Name)
	if memoryEntries[kUser] then memoryEntries[kUser].active = false end
	removeEspEntry(lp)
	refreshBtnVisual()
	if state.fullMenu then refreshMemoryUI() end
	if state.hitboxEnabled then stepHitboxes() end
end))

do
	local activeSliderInput = nil
	track(sliderTrack.InputBegan:Connect(function(inp)
		if isDestroyed or activeSliderInput then return end
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			activeSliderKey = "hba" activeSliderInput = inp updateSliderFromX(inp.Position.X)
		end
	end))
	track(UserInputService.InputChanged:Connect(function(inp)
		if isDestroyed or not activeSliderKey or inp ~= activeSliderInput then return end
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement then updateSliderFromX(inp.Position.X) end
	end))
	track(UserInputService.InputEnded:Connect(function(inp)
		if inp == activeSliderInput then activeSliderKey = nil activeSliderInput = nil end
	end))
end

local function bindDrag(targets, targetFrame, fallbackSize, isMicroTarget)
	local tracking, activeInput = false, nil
	local startInputPos, startFramePos = Vector3.zero, UDim2.new()
	for _, target in ipairs(targets) do
		track(target.InputBegan:Connect(function(inp)
			if isDestroyed or state.menuPinned or tracking or activeSliderKey then return end
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				local vpW, vpH = getViewportBounds()
				tracking = true activeInput = inp isDraggingFrame = true
				startInputPos = inp.Position
				startFramePos = UDim2.fromOffset(
					targetFrame.Position.X.Scale * vpW + targetFrame.Position.X.Offset,
					targetFrame.Position.Y.Scale * vpH + targetFrame.Position.Y.Offset
				)
			end
		end))
	end
	track(UserInputService.InputChanged:Connect(function(inp)
		if isDestroyed or not tracking or state.menuPinned or activeSliderKey or inp ~= activeInput then return end
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = inp.Position - startInputPos
			targetFrame.Position = UDim2.fromOffset(startFramePos.X.Offset + delta.X, startFramePos.Y.Offset + delta.Y)
			clampFrameToScreen(targetFrame, fallbackSize, isMicroTarget, true)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(inp)
		if tracking and inp == activeInput then
			tracking = false activeInput = nil isDraggingFrame = false
			clampFrameToScreen(targetFrame, fallbackSize, isMicroTarget, true)
		end
	end))
end

bindDrag({ microFrame, microBtn, microInnerRing }, microFrame, MICRO_SIZE, true)
bindDrag({ fullHeader, versionLabel, memSec, gridHolder, row1, row2, row3, row4 }, mainFrame, EXPANDED_SIZE, false)

local function bindCharacter(char)
	for _, c in ipairs(charConns) do pcall(function() c:Disconnect() end) end
	table.clear(charConns)
	table.clear(savedColl)
	fixedPlatformCenterY = nil
	ensureBaseFloor()
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if state.noclip then setNoclipChar(true) end
	if state.afkGuard and hum then
		setAfkHumanoidStatesEnabled(hum, false)
		enforceAfkImmunity()
	end
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if hrp and hrp:IsA("BasePart") and state.airPlatform then
		captureFixedPlatformHeight()
		stepAirPlatform()
	end
end

if player.Character then task.spawn(bindCharacter, player.Character) end
track(player.CharacterAdded:Connect(function(char) task.spawn(bindCharacter, char) end))

stepConn = track(RunService.Heartbeat:Connect(function(dt)
	if isDestroyed then return end
	if not baseFloorPart or not baseFloorPart.Parent then ensureBaseFloor() end
	if state.fullBrightNoFog then applyFullBrightNoFog() end
	if state.espCc or state.espOutlineEnabled then
		espTimer = espTimer + dt
		if espTimer >= 0.1 then espTimer = 0 stepEspCc() end
	end
	if state.noclip then setNoclipChar(true) end
	if state.afkGuard then stepAfkGuard(dt) end
	if state.airPlatform then stepAirPlatform() end
	if state.hitboxEnabled then stepHitboxes() end
end))

cleanup = function()
	if isDestroyed then return end
	isDestroyed = true
	for k in pairs(state) do if type(state[k]) == "boolean" then state[k] = false end end
	table.clear(selectedKeys)
	table.clear(memoryEntries)
	destroyBaseFloor()
	destroyAirPlatform()
	unguardAfkParts()
	restoreFullBrightNoFog()
	clearAllEsp()
	setPlayerListHidden(false)
	setNoclipChar(false)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	setAfkHumanoidStatesEnabled(hum, true)
	if stepConn then pcall(function() stepConn:Disconnect() end) stepConn = nil end
	for _, c in ipairs(charConns) do pcall(function() c:Disconnect() end) end
	table.clear(charConns)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	restoreSavedParts()
	pcall(function() gui:Destroy() end)
end

track(player.AncestryChanged:Connect(function(_, parent) if not parent then cleanup() end end))

ensureBaseFloor()
syncPlayersToMemory()
state.espCc = true
applyViewMode()
stepEspCc()
