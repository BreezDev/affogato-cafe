--!strict

-- Affogato Café - polished client UI
-- Replaces the prototype HUD while preserving the existing remotes and gameplay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local HapticService = game:GetService("HapticService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Affogato")

local Recipes = require(shared.Recipes)
local Economy = require(shared.Economy)
local Config = require(shared.Config)
local Meta = require(shared.Meta)
local RemoteNames = require(shared.Remotes)
local SoundConfig = require(shared.SoundConfig)

-- One owned music channel prevents overlapping tracks. Zero IDs are intentional
-- placeholders and are skipped until the experience owner supplies licensed audio.
local musicSound = Instance.new("Sound")
musicSound.Name = "AffogatoMusic"
musicSound.Looped = false
musicSound.Volume = 0
musicSound.Parent = SoundService
local musicSerial = 0

local function startMusicPlaylist(playlistName: string, enabled: boolean)
	musicSerial += 1
	local serial = musicSerial
	if not enabled then musicSound:Stop() musicSound.Volume = 0 return end
	local playlist = SoundConfig.Playlists[playlistName] or SoundConfig.Playlists.Cafe
	task.spawn(function()
		local index = 1
		while serial == musicSerial do
			local key = playlist[index]
			local assetId = SoundConfig.MusicCatalog[key] or 0
			index = index % #playlist + 1
			if assetId > 0 then
				musicSound.SoundId = `rbxassetid://{assetId}`
				musicSound.Volume = 0
				musicSound:Play()
				TweenService:Create(musicSound, TweenInfo.new(1.5), { Volume = 0.24 }):Play()
				musicSound.Ended:Wait()
			else
				task.wait(2)
			end
		end
	end)
end

local remotes = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local stateRemote = remotes:WaitForChild(RemoteNames.State) :: RemoteEvent
local actionRemote = remotes:WaitForChild(RemoteNames.Action) :: RemoteFunction
local prepRemote = remotes:WaitForChild(RemoteNames.Preparation) :: RemoteFunction
local notifyRemote = remotes:WaitForChild(RemoteNames.Notify) :: RemoteEvent

local COLORS = {
	Cream = Color3.fromRGB(255, 248, 239),
	Cream2 = Color3.fromRGB(249, 236, 222),
	Pink = Color3.fromRGB(226, 155, 169),
	PinkDark = Color3.fromRGB(193, 116, 134),
	Brown = Color3.fromRGB(83, 54, 43),
	Brown2 = Color3.fromRGB(116, 78, 61),
	Green = Color3.fromRGB(139, 184, 139),
	GreenDark = Color3.fromRGB(91, 144, 96),
	Red = Color3.fromRGB(220, 119, 119),
	Gold = Color3.fromRGB(222, 180, 88),
	White = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(156, 132, 121),
	Dark = Color3.fromRGB(54, 42, 38),
	Glass = Color3.fromRGB(255, 255, 255),
	RoseLight = Color3.fromRGB(255, 224, 232),
	SageLight = Color3.fromRGB(226, 239, 221),
	Peach = Color3.fromRGB(249, 210, 183),
	Lilac = Color3.fromRGB(230, 217, 244),
	Ink = Color3.fromRGB(67, 49, 46),
}

local latestState: any = nil
local interactionLevel = 0
local placementItem: string? = nil
local movingPlacement: string? = nil
local connections: { RBXScriptConnection } = {}
local renderStep: (any) -> ()
local prepActive = false
local firstPersonPrep = false

-- Remove older UI if Studio hot-reloads this script.
local old = player:WaitForChild("PlayerGui"):FindFirstChild("AffogatoHUD")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AffogatoHUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player.PlayerGui

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local scale = Instance.new("UIScale")
scale.Parent = gui

local function updateScale()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local view = camera.ViewportSize
	-- Keep the UI readable on phones without letting desktop become oversized.
	scale.Scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.72, 1)
end

updateScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	updateScale()
end)

local function playFeedback(kind: string)
	local assetId = kind == "success" and SoundConfig.Ding or SoundConfig.UIClick
	if assetId == 0 then return end
	local sound = Instance.new("Sound")
	sound.Volume = 0.28
	sound.SoundId = `rbxassetid://{assetId}`
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function() sound:Destroy() end)

	pcall(function()
		if HapticService:IsMotorSupported(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small) then
			HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small, kind == "success" and 0.35 or 0.16)
			task.delay(0.08, function()
				pcall(function()
					HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small, 0)
				end)
			end)
		end
	end)
end

local function corner(parent: Instance, radius: number)
	local object = Instance.new("UICorner")
	object.CornerRadius = UDim.new(0, radius)
	object.Parent = parent
	return object
end

local function stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?)
	local object = Instance.new("UIStroke")
	object.Color = color or Color3.fromRGB(232, 207, 190)
	object.Thickness = thickness or 1
	object.Transparency = transparency or 0
	object.Parent = parent
	return object
end

local function padding(parent: Instance, amount: number)
	local object = Instance.new("UIPadding")
	object.PaddingTop = UDim.new(0, amount)
	object.PaddingBottom = UDim.new(0, amount)
	object.PaddingLeft = UDim.new(0, amount)
	object.PaddingRight = UDim.new(0, amount)
	object.Parent = parent
	return object
end


local function gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?)
	local object = Instance.new("UIGradient")
	object.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(1, bottom),
	})
	object.Rotation = rotation or 90
	object.Parent = parent
	return object
end

local function softShadow(parent: GuiObject, offset: Vector2?, transparency: number?)
	local shadow = Instance.new("Frame")
	shadow.Name = "SoftShadow"
	shadow.Size = UDim2.new(1, 8, 1, 8)
	shadow.Position = UDim2.fromOffset((offset and offset.X or -4), (offset and offset.Y or 2))
	shadow.BackgroundColor3 = Color3.fromRGB(73, 52, 48)
	shadow.BackgroundTransparency = transparency or 0.86
	shadow.BorderSizePixel = 0
	shadow.ZIndex = math.max(0, parent.ZIndex - 1)
	shadow.Parent = parent
	corner(shadow, 18)
	return shadow
end

local function textLabel(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2?,
	textSize: number?,
	bold: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position or UDim2.new()
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.Brown
	label.Font = bold and Enum.Font.FredokaOne or Enum.Font.GothamBold
	label.TextSize = textSize or 16
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function card(parent: Instance, name: string, size: UDim2, position: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = COLORS.Cream
	frame.BackgroundTransparency = 0.015
	frame.BorderSizePixel = 0
	frame.Parent = parent
	corner(frame, 18)
	stroke(frame, Color3.fromRGB(237, 204, 191), 1, 0.08)
	gradient(frame, Color3.fromRGB(255, 252, 247), Color3.fromRGB(250, 237, 225))
	return frame
end

local function button(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2?,
	accent: Color3?
): TextButton
	local value = Instance.new("TextButton")
	value.Size = size
	value.Position = position or UDim2.new()
	value.BackgroundColor3 = accent or COLORS.Cream2
	value.BorderSizePixel = 0
	value.Text = text
	value.TextColor3 = COLORS.Brown
	value.Font = Enum.Font.FredokaOne
	value.TextSize = 15
	value.AutoButtonColor = false
	value.Parent = parent
	corner(value, 13)
	stroke(value, Color3.fromRGB(229, 194, 182), 1, 0.18)

	local original = value.BackgroundColor3
	local hover = original:Lerp(COLORS.White, 0.46)

	value.MouseEnter:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			BackgroundColor3 = hover,
		}):Play()
	end)
	value.MouseLeave:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			BackgroundColor3 = original,
		}):Play()
	end)
	value.MouseButton1Down:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.07), {
			Size = UDim2.new(size.X.Scale, size.X.Offset - 3, size.Y.Scale, size.Y.Offset - 2),
		}):Play()
	end)
	value.MouseButton1Up:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.09, Enum.EasingStyle.Back), {
			Size = size,
		}):Play()
	end)
	return value
end

-- =========================
-- TOP STATUS BAR
-- =========================

local topBar = card(gui, "TopBar", UDim2.fromOffset(570, 54), UDim2.new(0.5, -285, 0, 12))
topBar.BackgroundColor3 = Color3.fromRGB(255, 248, 241)
stroke(topBar, Color3.fromRGB(229, 187, 176), 1, 0.05)

local cashChip = button(topBar, "$0", UDim2.fromOffset(105, 34), UDim2.fromOffset(10, 8), COLORS.Cream2)
cashChip.TextSize = 14

local levelChip = button(topBar, "Lv. 1", UDim2.fromOffset(145, 34), UDim2.fromOffset(121, 8), COLORS.Cream2)
levelChip.TextSize = 13

local dayChip = button(topBar, "Day 1", UDim2.fromOffset(155, 34), UDim2.fromOffset(272, 8), COLORS.Cream2)
dayChip.TextSize = 12

local repChip = button(topBar, "★ 1.00", UDim2.fromOffset(125, 34), UDim2.fromOffset(433, 8), COLORS.Cream2)
repChip.TextSize = 13

local xpBarBack = Instance.new("Frame")
xpBarBack.Name = "XPBar"
xpBarBack.Size = UDim2.new(1, -30, 0, 5)
xpBarBack.Position = UDim2.new(0, 15, 1, -8)
xpBarBack.BackgroundColor3 = Color3.fromRGB(226, 210, 199)
xpBarBack.BorderSizePixel = 0
xpBarBack.Parent = topBar
corner(xpBarBack, 6)

local xpBarFill = Instance.new("Frame")
xpBarFill.Size = UDim2.fromScale(0, 1)
xpBarFill.BackgroundColor3 = COLORS.Gold
xpBarFill.BorderSizePixel = 0
xpBarFill.Parent = xpBarBack
corner(xpBarFill, 6)

local function xpProgress(totalXP: number, level: number): (number, number, number)
	local remaining = math.max(0, math.floor(totalXP))
	for current = 1, math.max(1, level) - 1 do
		remaining -= Config.LevelXPBase + math.max(0, current - 1) * Config.LevelXPGrowth
	end
	local needed = Config.LevelXPBase + math.max(0, level - 1) * Config.LevelXPGrowth
	return math.max(0, remaining), needed, math.clamp(math.max(0, remaining) / math.max(needed, 1), 0, 1)
end

-- =========================
-- SIDE NAVIGATION
-- =========================

local leftNav = Instance.new("Frame")
leftNav.Name = "LeftNavigation"
leftNav.Size = UDim2.fromOffset(90, 390)
leftNav.Position = UDim2.new(0, 18, 0.5, -195)
leftNav.BackgroundTransparency = 1
leftNav.Parent = gui

local leftLayout = Instance.new("UIListLayout")
leftLayout.Padding = UDim.new(0, 10)
leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
leftLayout.Parent = leftNav

local rightNav = Instance.new("Frame")
rightNav.Name = "RightNavigation"
rightNav.Size = UDim2.fromOffset(90, 390)
rightNav.Position = UDim2.new(1, -108, 0.5, -195)
rightNav.BackgroundTransparency = 1
rightNav.Parent = gui

local rightLayout = Instance.new("UIListLayout")
rightLayout.Padding = UDim.new(0, 10)
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rightLayout.Parent = rightNav

local function navButton(parent: Instance, emoji: string, titleText: string): TextButton
	local b = button(parent, `{emoji}\n{titleText}`, UDim2.fromOffset(76, 60), nil, COLORS.Cream)
	b.TextSize = 12
	b.TextWrapped = true
	b.TextColor3 = COLORS.Ink
	gradient(b, Color3.fromRGB(255, 252, 247), Color3.fromRGB(247, 231, 219))
	return b
end

local dailyBtn = navButton(leftNav, "🎁", "DAILY")
local questsBtn = navButton(leftNav, "🎯", "QUESTS")
local codesBtn = navButton(leftNav, "🎟", "CODES")
local eventsBtn = navButton(leftNav, "🎉", "EVENTS")

local shopBtn = navButton(rightNav, "🛒", "SHOP")
local upgradesBtn = navButton(rightNav, "⚡", "UPGRADES")
local staffBtn = navButton(rightNav, "👥", "STAFF")
local buildBtn = navButton(rightNav, "🪑", "BUILD")
local inventoryBtn = navButton(rightNav, "📦", "INVENTORY")
local lifeBtn = navButton(leftNav, "🌆", "CITY")

-- Management lives in one tactile phone entry point; the work HUD remains out
-- for moment-to-moment service. This replaces the prototype wall of side tabs.
leftNav.Visible = false
rightNav.Visible = false
local phoneBtn = button(gui, "📱  PHONE", UDim2.fromOffset(142, 52), UDim2.new(0, 22, 1, -76), COLORS.Pink)
phoneBtn.TextColor3 = COLORS.White
phoneBtn.TextSize = 16
phoneBtn.ZIndex = 18
stroke(phoneBtn, COLORS.White, 2, 0.4)
local phoneBadge = textLabel(phoneBtn, "!", UDim2.fromOffset(24, 24), UDim2.new(1, -16, 0, -8), 13, true)
phoneBadge.BackgroundColor3 = COLORS.Red
phoneBadge.TextColor3 = COLORS.White
phoneBadge.TextXAlignment = Enum.TextXAlignment.Center
phoneBadge.TextYAlignment = Enum.TextYAlignment.Center
phoneBadge.ZIndex = 20
corner(phoneBadge, 99)
phoneBadge.Visible = false

-- =========================
-- COMPACT ORDER CARD
-- =========================

local orderCard = card(gui, "OrderCard", UDim2.fromOffset(300, 185), UDim2.new(1, -420, 0, 105))
orderCard.Visible = false
local orderHeader = textLabel(orderCard, "♡ WORK HUD", UDim2.new(1, -24, 0, 24), UDim2.fromOffset(14, 8), 15, true)
orderHeader.TextColor3 = COLORS.PinkDark

local orderBody = textLabel(orderCard, "Waiting for customers…", UDim2.new(1, -28, 1, -70), UDim2.fromOffset(14, 62), 14, false)
orderBody.TextYAlignment = Enum.TextYAlignment.Top
orderBody.RichText = true

local orderCollapsed = false
local workTab = "Orders"
local ordersTab = button(orderCard, "ORDERS", UDim2.fromOffset(92, 24), UDim2.fromOffset(12, 34), COLORS.Pink)
local staffTab = button(orderCard, "STAFF", UDim2.fromOffset(92, 24), UDim2.fromOffset(110, 34), COLORS.Cream2)
ordersTab.TextSize, staffTab.TextSize = 12, 12
ordersTab.Activated:Connect(function() workTab = "Orders" end)
staffTab.Activated:Connect(function() workTab = "Staff" end)
local orderToggle = button(orderCard, "—", UDim2.fromOffset(32, 26), UDim2.new(1, -40, 0, 8), COLORS.Cream2)
orderToggle.TextSize = 15
orderToggle.ZIndex = 18
orderToggle.Activated:Connect(function()
	orderCollapsed = not orderCollapsed
	orderBody.Visible = not orderCollapsed
	ordersTab.Visible = not orderCollapsed
	staffTab.Visible = not orderCollapsed
	orderCard.Size = orderCollapsed and UDim2.fromOffset(300, 48) or UDim2.fromOffset(300, 185)
	orderHeader.Text = orderCollapsed and "♡ ORDER" or "♡ CURRENT ORDER"
	orderToggle.Text = orderCollapsed and "+" or "—"
end)

local trayCard = button(gui, "🍽 Tray 0/2", UDim2.fromOffset(170, 44), UDim2.new(1, -290, 1, -62), COLORS.Cream)
trayCard.TextSize = 13
trayCard.ZIndex = 15

trayCard.Activated:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local equipped = character and character:FindFirstChild("ServingTray")
	if equipped and equipped:IsA("Tool") then
		humanoid:UnequipTools()
		return
	end

	local tray = player.Backpack:FindFirstChild("ServingTray")
	if tray and tray:IsA("Tool") then
		humanoid:EquipTool(tray)
	end
end)

-- =========================
-- EVENT BANNER
-- =========================

local eventBanner = card(gui, "EventBanner", UDim2.fromOffset(540, 68), UDim2.new(0.5, -270, 0, 88))
eventBanner.Visible = false
eventBanner.BackgroundColor3 = Color3.fromRGB(255, 231, 187)
local eventIcon = textLabel(eventBanner, "✨", UDim2.fromOffset(48, 48), UDim2.fromOffset(10, 10), 25, true)
eventIcon.BackgroundColor3 = Color3.fromRGB(255, 248, 226)
eventIcon.TextXAlignment = Enum.TextXAlignment.Center
eventIcon.TextYAlignment = Enum.TextYAlignment.Center
corner(eventIcon, 14)
local eventText = textLabel(eventBanner, "", UDim2.new(1, -78, 1, -8), UDim2.fromOffset(70, 4), 14, true)
eventText.TextXAlignment = Enum.TextXAlignment.Center

-- =========================
-- TOASTS
-- =========================

local toast = card(gui, "Toast", UDim2.fromOffset(430, 54), UDim2.new(0, 118, 1, -78))
toast.Visible = false
toast.ZIndex = 50
local toastText = textLabel(toast, "", UDim2.new(1, -28, 1, 0), UDim2.fromOffset(14, 0), 16, true)
toastText.TextXAlignment = Enum.TextXAlignment.Center
toastText.ZIndex = 51

local toastSerial = 0
local function showToast(message: string, positive: boolean)
	toastSerial += 1
	local serial = toastSerial

	toast.BackgroundColor3 = positive and Color3.fromRGB(221, 244, 214) or Color3.fromRGB(253, 216, 209)
	toastText.Text = message
	toast.Visible = true
	toast.Position = UDim2.new(0, 118, 1, -58)
	toast.BackgroundTransparency = 0.04
	TweenService:Create(toast, TweenInfo.new(0.2, Enum.EasingStyle.Back), {
		Position = UDim2.new(0, 118, 1, -78),
	}):Play()

	task.delay(3, function()
		if serial ~= toastSerial then return end
		local tween = TweenService:Create(toast, TweenInfo.new(0.2), {
			Position = UDim2.new(0, 118, 1, -58),
			BackgroundTransparency = 1,
		})
		tween:Play()
		tween.Completed:Once(function()
			if serial == toastSerial then
				toast.Visible = false
				toast.BackgroundTransparency = 0.04
			end
		end)
	end)
end

-- =========================
-- LARGE MODAL
-- =========================

local dim = Instance.new("TextButton")
dim.Name = "Dim"
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = COLORS.Dark
dim.BackgroundTransparency = 0.52
dim.Text = ""
dim.AutoButtonColor = false
dim.Visible = false
dim.ZIndex = 20
dim.Parent = gui

local modal = card(gui, "Modal", UDim2.fromOffset(720, 510), UDim2.new(0.5, -360, 0.5, -255))
modal.Visible = false
modal.ZIndex = 21
modal.ClipsDescendants = true

local modalAccent = Instance.new("Frame")
modalAccent.Size = UDim2.new(1, 0, 0, 7)
modalAccent.BackgroundColor3 = COLORS.Pink
gradient(modalAccent, COLORS.Pink, Color3.fromRGB(220, 183, 118), 0)
modalAccent.BorderSizePixel = 0
modalAccent.ZIndex = 22
modalAccent.Parent = modal

local title = textLabel(modal, "Café", UDim2.new(1, -100, 0, 54), UDim2.fromOffset(24, 16), 24, true)
title.ZIndex = 22

local subtitle = textLabel(modal, "", UDim2.new(1, -100, 0, 24), UDim2.fromOffset(24, 58), 13, false)
subtitle.TextColor3 = COLORS.Muted
subtitle.ZIndex = 22

local close = button(modal, "×", UDim2.fromOffset(42, 42), UDim2.new(1, -58, 0, 18), COLORS.Pink)
close.TextColor3 = COLORS.White
close.TextSize = 26
close.ZIndex = 23

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -40, 1, -106)
content.Position = UDim2.fromOffset(20, 90)
content.BackgroundTransparency = 1
content.ZIndex = 22
content.Parent = modal

local function clearContent()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)

	for _, child in content:GetChildren() do
		child:Destroy()
	end
end

local function hideModal(cancelPrep: boolean?)
	if cancelPrep and prepActive then
		pcall(function()
			prepRemote:InvokeServer("Cancel")
		end)
		prepActive = false
		player.CameraMode = Enum.CameraMode.Classic
	end
	clearContent()
	modal.Visible = false
	dim.Visible = false
end

local function showModal(titleText: string, subtitleText: string?)
	clearContent()
	title.Text = titleText
	subtitle.Text = subtitleText or ""
	dim.Visible = true
	modal.Visible = true

	modal.Size = UDim2.fromOffset(720, 500)
	modal.Position = UDim2.new(0.5, -360, 0.5, -250)
	TweenService:Create(modal, TweenInfo.new(0.18, Enum.EasingStyle.Back), {
		Size = UDim2.fromOffset(780, 550),
		Position = UDim2.new(0.5, -390, 0.5, -275),
	}):Play()
end

close.Activated:Connect(function()
	hideModal(true)
end)
dim.Activated:Connect(function()
	if prepActive then return end
	hideModal(false)
end)

-- =========================
-- REUSABLE LIST UI
-- =========================

local function scrollingList(): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = COLORS.PinkDark
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ZIndex = 23
	scroll.Parent = content

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = scroll

	padding(scroll, 3)
	return scroll
end

local function addListRow(
	parent: Instance,
	heading: string,
	description: string,
	actionText: string?,
	callback: (() -> ())?,
	progress: number?
)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, progress and 92 or 76)
	row.BackgroundColor3 = COLORS.Cream2
	row.BorderSizePixel = 0
	row.ZIndex = 24
	row.Parent = parent
	corner(row, 13)
	stroke(row, Color3.fromRGB(235, 209, 194), 1, 0.3)

	local h = textLabel(row, heading, UDim2.new(1, actionText and -180 or -24, 0, 24), UDim2.fromOffset(14, 10), 16, true)
	h.ZIndex = 25
	local d = textLabel(row, description, UDim2.new(1, actionText and -180 or -24, 0, 34), UDim2.fromOffset(14, 36), 13, false)
	d.TextColor3 = COLORS.Brown2
	d.TextYAlignment = Enum.TextYAlignment.Top
	d.ZIndex = 25

	if progress then
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0.62, 0, 0, 8)
		bar.Position = UDim2.fromOffset(14, 73)
		bar.BackgroundColor3 = Color3.fromRGB(226, 210, 199)
		bar.BorderSizePixel = 0
		bar.ZIndex = 25
		bar.Parent = row
		corner(bar, 8)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
		fill.BackgroundColor3 = COLORS.Green
		fill.BorderSizePixel = 0
		fill.ZIndex = 26
		fill.Parent = bar
		corner(fill, 8)
	end

	if actionText and callback then
		local b = button(row, actionText, UDim2.fromOffset(145, 44), UDim2.new(1, -159, 0.5, -22), COLORS.Pink)
		b.TextColor3 = COLORS.White
		b.ZIndex = 26
		b.Activated:Connect(callback)
	end
end


local function sectionLabel(parent: Instance, text: string, accent: Color3?)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 36)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(6, 22)
	pill.Position = UDim2.fromOffset(2, 7)
	pill.BackgroundColor3 = accent or COLORS.Pink
	pill.BorderSizePixel = 0
	pill.Parent = row
	corner(pill, 8)

	local label = textLabel(row, text, UDim2.new(1, -24, 1, 0), UDim2.fromOffset(18, 0), 15, true)
	label.TextColor3 = COLORS.Ink
	return row
end

local function addCardPreview(parent: GuiObject, icon: string, accent: Color3)
	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(205, 198, 192)
	viewport.LightColor = Color3.fromRGB(255, 245, 232)
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = parent

	local model = Instance.new("WorldModel")
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.new(Vector3.new(4.2, 3.3, 6.2), Vector3.new(0, 1.0, 0))
	camera.FieldOfView = 34
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local function previewPart(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?)
		local partValue = Instance.new("Part")
		partValue.Anchored = true
		partValue.CanCollide = false
		partValue.Size = size
		partValue.CFrame = cf
		partValue.Color = color
		partValue.Material = Enum.Material.SmoothPlastic
		partValue.Shape = shape or Enum.PartType.Block
		partValue.Parent = model
		return partValue
	end

	local cream = Color3.fromRGB(251, 243, 231)
	local brown = Color3.fromRGB(106, 70, 54)
	if icon == "☕" or icon == "🥛" then
		previewPart(Vector3.new(2.4, 1.8, 1.6), CFrame.new(0, 1.2, 0), accent)
		previewPart(Vector3.new(0.75, 0.82, 0.75), CFrame.new(0, 0.45, -1.1) * CFrame.Angles(0, 0, math.rad(90)), cream, Enum.PartType.Cylinder)
	elseif icon == "🥐" or icon == "🍪" or icon == "🧁" then
		for i = -2, 2 do
			local crumb = previewPart(
				Vector3.new(0.6, 0.5, 0.7),
				CFrame.new(i * 0.38, 0.65 + math.abs(i) * 0.07, 0),
				Color3.fromRGB(226, 157 - math.abs(i) * 6, 76),
				Enum.PartType.Ball
			)
			crumb.Material = Enum.Material.SmoothPlastic
		end
		previewPart(Vector3.new(0.14, 3.0, 3.0), CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)), cream, Enum.PartType.Cylinder)
	elseif icon == "🍨" or icon == "🧋" or icon == "🥤" then
		previewPart(Vector3.new(1.1, 1.1, 1.1), CFrame.new(-0.4, 1.4, 0), accent, Enum.PartType.Ball)
		previewPart(Vector3.new(1.1, 1.1, 1.1), CFrame.new(0.4, 1.4, 0), Color3.fromRGB(188, 215, 171), Enum.PartType.Ball)
		previewPart(Vector3.new(1.1, 1.0, 1.1), CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), cream, Enum.PartType.Cylinder)
	elseif icon == "👤" or icon == "👥" or icon == "🧑‍💼" then
		previewPart(Vector3.new(1.3, 1.8, 0.9), CFrame.new(0, 1.1, 0), accent)
		previewPart(Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 2.6, 0), Color3.fromRGB(222, 183, 157), Enum.PartType.Ball)
		previewPart(Vector3.new(1.28, 0.58, 1.2), CFrame.new(0, 3.0, 0.05), brown, Enum.PartType.Ball)
	elseif icon == "🐱" or icon == "🐰" or icon == "🐶" or icon == "🐦" then
		previewPart(Vector3.new(1.9, 1.5, 2.2), CFrame.new(0, 0.9, 0), accent, Enum.PartType.Ball)
		previewPart(Vector3.new(1.35, 1.35, 1.35), CFrame.new(0, 1.8, -0.85), cream, Enum.PartType.Ball)
	else
		previewPart(Vector3.new(2.3, 1.9, 2.3), CFrame.new(0, 1.05, 0), accent)
		previewPart(Vector3.new(0.4, 2.0, 2.45), CFrame.new(0, 1.05, 0), cream)
		previewPart(Vector3.new(2.45, 0.38, 2.45), CFrame.new(0, 1.05, 0), cream)
	end

	local badge = textLabel(parent, icon, UDim2.fromOffset(26, 26), UDim2.fromOffset(2, 2), 16, true)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.TextYAlignment = Enum.TextYAlignment.Center
	badge.BackgroundTransparency = 0.08
	badge.BackgroundColor3 = COLORS.White
	badge.ZIndex = 5
	corner(badge, 9)
end

local function premiumTile(
	parent: Instance,
	icon: string,
	heading: string,
	badge: string?,
	description: string,
	primaryText: string?,
	primaryCallback: (() -> ())?,
	secondaryText: string?,
	secondaryCallback: (() -> ())?,
	accent: Color3?
)
	local tile = Instance.new("Frame")
	tile.Size = UDim2.new(1, -8, 0, 126)
	tile.BackgroundColor3 = COLORS.Cream
	tile.BorderSizePixel = 0
	tile.Parent = parent
	corner(tile, 17)
	stroke(tile, accent or Color3.fromRGB(231, 198, 185), 1, 0.12)
	gradient(tile, Color3.fromRGB(255, 252, 248), (accent or COLORS.RoseLight):Lerp(COLORS.Cream, 0.82))

	local iconBubble = Instance.new("Frame")
	iconBubble.Size = UDim2.fromOffset(62, 62)
	iconBubble.Position = UDim2.fromOffset(15, 16)
	iconBubble.BackgroundColor3 = (accent or COLORS.Pink):Lerp(COLORS.White, 0.48)
	iconBubble.BorderSizePixel = 0
	iconBubble.Parent = tile
	corner(iconBubble, 19)

	addCardPreview(iconBubble, icon, accent or COLORS.Pink)

	local headingLabel = textLabel(tile, heading, UDim2.new(1, -250, 0, 26), UDim2.fromOffset(91, 14), 17, true)
	headingLabel.TextColor3 = COLORS.Ink

	if badge and badge ~= "" then
		local badgeLabel = textLabel(tile, badge, UDim2.fromOffset(150, 24), UDim2.new(1, -166, 0, 13), 11, true)
		badgeLabel.BackgroundTransparency = 0
		badgeLabel.BackgroundColor3 = (accent or COLORS.Pink):Lerp(COLORS.White, 0.58)
		badgeLabel.TextXAlignment = Enum.TextXAlignment.Center
		badgeLabel.TextColor3 = COLORS.Ink
		corner(badgeLabel, 10)
	end

	local desc = textLabel(tile, description, UDim2.new(1, -112, 0, 48), UDim2.fromOffset(91, 43), 12, false)
	desc.TextColor3 = COLORS.Brown2
	desc.TextYAlignment = Enum.TextYAlignment.Top

	local buttonX = 91
	if primaryText and primaryCallback then
		local primary = button(tile, primaryText, UDim2.fromOffset(132, 34), UDim2.fromOffset(buttonX, 85), accent or COLORS.Pink)
		primary.TextSize = 12
		primary.TextColor3 = COLORS.White
		primary.Activated:Connect(primaryCallback)
		buttonX += 141
	end
	if secondaryText and secondaryCallback then
		local secondary = button(tile, secondaryText, UDim2.fromOffset(118, 34), UDim2.fromOffset(buttonX, 85), COLORS.Cream2)
		secondary.TextSize = 12
		secondary.Activated:Connect(secondaryCallback)
	end

	return tile
end

local function premiumGrid(): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = COLORS.PinkDark
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ZIndex = 23
	scroll.Parent = content

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -10, 0, 154)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	padding(scroll, 4)
	return scroll
end

local function shopCard(
	parent: Instance,
	icon: string,
	titleText: string,
	description: string,
	tag: string,
	actionText: string?,
	callback: (() -> ())?,
	accent: Color3
)
	local tile = Instance.new("Frame")
	tile.BackgroundColor3 = COLORS.Cream
	tile.BorderSizePixel = 0
	tile.Parent = parent
	corner(tile, 18)
	stroke(tile, accent, 1, 0.18)
	gradient(tile, Color3.fromRGB(255, 252, 248), accent:Lerp(COLORS.Cream, 0.75))

	local bubble = Instance.new("Frame")
	bubble.Size = UDim2.fromOffset(54, 54)
	bubble.Position = UDim2.fromOffset(14, 14)
	bubble.BackgroundColor3 = accent:Lerp(COLORS.White, 0.48)
	bubble.BorderSizePixel = 0
	bubble.Parent = tile
	corner(bubble, 17)

	addCardPreview(bubble, icon, accent)

	local heading = textLabel(tile, titleText, UDim2.new(1, -84, 0, 24), UDim2.fromOffset(79, 13), 15, true)
	heading.TextColor3 = COLORS.Ink

	local tagLabel = textLabel(tile, tag, UDim2.new(1, -84, 0, 20), UDim2.fromOffset(79, 38), 10, true)
	tagLabel.TextColor3 = COLORS.PinkDark

	local desc = textLabel(tile, description, UDim2.new(1, -28, 0, 44), UDim2.fromOffset(14, 72), 11, false)
	desc.TextColor3 = COLORS.Brown2
	desc.TextYAlignment = Enum.TextYAlignment.Top

	if actionText and callback then
		local buy = button(tile, actionText, UDim2.new(1, -28, 0, 32), UDim2.new(0, 14, 1, -42), accent)
		buy.TextColor3 = COLORS.White
		buy.TextSize = 12
		buy.Activated:Connect(callback)
	else
		local soon = textLabel(tile, "COMING SOON", UDim2.new(1, -28, 0, 28), UDim2.new(0, 14, 1, -40), 10, true)
		soon.TextXAlignment = Enum.TextXAlignment.Center
		soon.TextColor3 = COLORS.Muted
	end

	return tile
end

-- =========================
-- MENU PAGES
-- =========================

local function openChallenges()
	if not latestState then return end
	showModal("Daily Challenges", `Login streak: Day {latestState.loginStreak}`)

	local scroll = scrollingList()
	for _, row in latestState.challenges do
		local canClaim = not row.claimed and row.progress >= row.target
		local actionText = row.claimed and nil or (canClaim and "CLAIM" or nil)
		addListRow(
			scroll,
			row.description,
			`${row.rewardCash}  •  +{row.rewardXP} XP  •  {row.progress}/{row.target}`,
			actionText,
			canClaim and function()
				actionRemote:InvokeServer("ClaimChallenge", row.id)
			end or nil,
			row.target > 0 and row.progress / row.target or 0
		)
	end

	if #latestState.challenges == 0 then
		addListRow(scroll, "No challenges yet", "New challenges appear when your daily profile initializes.", nil, nil)
	end
end

local function openDaily()
	if not latestState then return end
	showModal("Daily Rewards", "Come back each day to grow your café faster.")

	local scroll = scrollingList()
	for day = 1, 7 do
		local reward = 50 + day * 25
		local claimed = day < latestState.loginStreak or (day == latestState.loginStreak and not latestState.dailyClaimable)
		local claimable = latestState.dailyClaimable and day == math.min(7, latestState.loginStreak + 1)
		addListRow(
			scroll,
			`Day {day}`,
			claimed and `✓ ${reward} reward collected` or claimable and `${reward} ready` or `Upcoming: ${reward}`,
			claimable and "CLAIM" or nil,
			claimable and function()
				hideModal(false)
				actionRemote:InvokeServer("ClaimDaily")
			end or nil
		)
	end
end

local function openEvents()
	if not latestState then return end
	showModal("Café Events", "Limited-time events change customer traffic and gameplay.")

	local scroll = scrollingList()
	if latestState.event then
		addListRow(
			scroll,
			latestState.event.name,
			`{latestState.event.description}  •  {latestState.event.endsIn}s remaining`,
			nil,
			nil
		)
	else
		addListRow(scroll, "No active event", "Keep serving customers — another event will appear automatically.", nil, nil)
	end
end

local function openCodes()
	showModal("Codes", "Redeem community, event, and update codes.")

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(1, -30, 0, 220)
	panel.Position = UDim2.fromOffset(15, 18)
	panel.BackgroundColor3 = COLORS.RoseLight
	panel.BorderSizePixel = 0
	panel.ZIndex = 24
	panel.Parent = content
	corner(panel, 24)
	stroke(panel, COLORS.Pink, 2, 0.12)
	gradient(panel, Color3.fromRGB(255, 236, 242), Color3.fromRGB(250, 243, 224))

	local gift = textLabel(panel, "🎁", UDim2.fromOffset(82, 82), UDim2.fromOffset(22, 25), 44, true)
	gift.TextXAlignment = Enum.TextXAlignment.Center
	gift.TextYAlignment = Enum.TextYAlignment.Center
	gift.ZIndex = 25

	local heading = textLabel(panel, "GOT A CODE?", UDim2.new(1, -140, 0, 34), UDim2.fromOffset(118, 28), 22, true)
	heading.TextColor3 = COLORS.Ink
	heading.ZIndex = 25

	local hint = textLabel(panel, "Codes are case-insensitive.", UDim2.new(1, -140, 0, 26), UDim2.fromOffset(118, 60), 13, false)
	hint.TextColor3 = COLORS.Brown2
	hint.ZIndex = 25

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -190, 0, 52)
	input.Position = UDim2.fromOffset(24, 125)
	input.BackgroundColor3 = COLORS.White
	input.BorderSizePixel = 0
	input.PlaceholderText = "ENTER CODE"
	input.Text = ""
	input.TextColor3 = COLORS.Ink
	input.PlaceholderColor3 = Color3.fromRGB(177, 150, 144)
	input.Font = Enum.Font.FredokaOne
	input.TextSize = 17
	input.ClearTextOnFocus = false
	input.ZIndex = 26
	input.Parent = panel
	corner(input, 14)
	stroke(input, COLORS.Pink, 1, 0.35)

	local redeem = button(panel, "REDEEM", UDim2.fromOffset(145, 52), UDim2.new(1, -165, 0, 125), COLORS.Pink)
	redeem.TextColor3 = COLORS.White
	redeem.TextSize = 16
	redeem.ZIndex = 26

	local function submit()
		if input.Text == "" then
			showToast("Enter a code first.", false)
			return
		end
		redeem.Active = false
		redeem.Text = "CHECKING…"
		local success, message = actionRemote:InvokeServer("RedeemCode", input.Text)
		redeem.Active = true
		redeem.Text = success and "REDEEMED ✨" or "REDEEM"
		if message then showToast(tostring(message), success == true) end
		if success then
			input.Text = ""
			task.delay(1.2, function()
				if redeem.Parent then redeem.Text = "REDEEM" end
			end)
		end
	end

	table.insert(connections, redeem.Activated:Connect(submit))
	table.insert(connections, input.FocusLost:Connect(function(enterPressed)
		if enterPressed then submit() end
	end))

	local footer = textLabel(
		content,
		"New codes can appear during updates and special events ♡",
		UDim2.new(1, -30, 0, 40),
		UDim2.fromOffset(15, 255),
		13,
		false
	)
	footer.TextXAlignment = Enum.TextXAlignment.Center
	footer.TextColor3 = COLORS.Brown2
	footer.ZIndex = 24
end

local function openInventory()
	if not latestState then return end
	showModal("Inventory", "Ingredients, quality, and incoming supplier deliveries.")

	local scroll = scrollingList()
	local ingredientIcons = { Beans = "☕", Milk = "🥛", Gelato = "🍨", Flour = "🥐", Butter = "🧈", Sugar = "🧁", Chocolate = "🍫", Tea = "🍵", Fruit = "🍓" }
	for _, row in latestState.inventory do
		local low = row.amount <= 5
		local cardRow = Instance.new("Frame")
		cardRow.Size = UDim2.new(1, -10, 0, 92)
		cardRow.BackgroundColor3 = low and Color3.fromRGB(255, 231, 226) or COLORS.Cream2
		cardRow.BorderSizePixel = 0
		cardRow.Parent = scroll
		corner(cardRow, 15)
		stroke(cardRow, low and COLORS.Red or COLORS.Cream, 1, 0.2)
		local preview = Instance.new("Frame")
		preview.Size = UDim2.fromOffset(72, 72)
		preview.Position = UDim2.fromOffset(10, 10)
		preview.BackgroundColor3 = COLORS.White
		preview.BorderSizePixel = 0
		preview.Parent = cardRow
		corner(preview, 14)
		local icon = "📦"
		for key, value in ingredientIcons do if string.find(row.name, key, 1, true) then icon = value break end end
		addCardPreview(preview, icon, low and COLORS.Red or COLORS.Green)
		local nameLabel = textLabel(cardRow, row.name, UDim2.new(1, -105, 0, 26), UDim2.fromOffset(94, 12), 17, true)
		nameLabel.ZIndex = 25
		local stockLabel = textLabel(cardRow, `{row.amount} in stock  •  {math.floor(row.quality * 100)}% FRESH`, UDim2.new(1, -105, 0, 24), UDim2.fromOffset(94, 40), 13, false)
		stockLabel.TextColor3 = low and COLORS.Red or COLORS.GreenDark
		stockLabel.ZIndex = 25
		if low then
			local warning = textLabel(cardRow, "● LOW STOCK", UDim2.fromOffset(105, 20), UDim2.new(1, -118, 1, -26), 11, true)
			warning.TextColor3 = COLORS.Red
			warning.ZIndex = 25
		end
	end

	for _, delivery in latestState.deliveries do
		addListRow(scroll, `🚚 {delivery.name}`, `Arrives in {delivery.arrivesIn}s`, nil, nil)
	end
end

local function openSuppliers()
	if not latestState then return end
	showModal("Suppliers", "Restock ingredients from suppliers with different quality tiers.")

	local scroll = scrollingList()
	for supplierId, supplier in Economy.Suppliers do
		for ingredientId, product in supplier.products do
			local ingredient = Economy.Ingredients[ingredientId]
			addListRow(
				scroll,
				`{ingredient.name}  •  {supplier.name}`,
				`+{product.amount}  •  ${product.cost}  •  Unlock Lv.{supplier.unlockLevel}`,
				"ORDER",
				function()
					actionRemote:InvokeServer("OrderSupply", {
						supplierId = supplierId,
						ingredientId = ingredientId,
					})
				end
			)
		end
	end
end

local function openUpgrades()
	if not latestState then return end
	showModal("Upgrades", "Improve equipment and your player's café skills.")

	local scroll = scrollingList()

	addListRow(scroll, "EQUIPMENT", "Upgrade machines to improve speed, quality, and capacity.", nil, nil)
	for _, row in latestState.equipment do
		local actionText = row.cost and `${row.cost}` or nil
		addListRow(
			scroll,
			row.name,
			row.cost and `{row.tier}  →  {row.nextName}` or `{row.tier}  •  MAX LEVEL`,
			actionText,
			row.cost and function()
				actionRemote:InvokeServer("UpgradeEquipment", row.id)
			end or nil
		)
	end

	addListRow(scroll, "PLAYER SKILLS", "Permanent movement, carrying, and interaction upgrades.", nil, nil)
	for _, row in latestState.upgrades do
		local actionText = row.cost and `${row.cost}` or nil
		addListRow(
			scroll,
			row.name,
			row.cost and `Level {row.level}  →  {row.level + 1}` or `Level {row.level}  •  MAX LEVEL`,
			actionText,
			row.cost and function()
				actionRemote:InvokeServer("UpgradePlayer", row.id)
			end or nil
		)
	end
end

local function openStaff()
	if not latestState then return end
	showModal("Staff", `{latestState.staffCount or 0} / {latestState.staffSlots or 3} Staff Slots • Hire, train, and manage café automation.`)

	local scroll = scrollingList()
	for _, row in latestState.staff do
		if not row.hired then
			addListRow(
				scroll,
				`{row.name}  •  {row.role}`,
				`Hire ${row.hireCost}  •  Wage ${row.wage}/day`,
				"HIRE",
				function()
					actionRemote:InvokeServer("HireStaff", row.id)
				end
			)
		elseif row.trainingCost then
			addListRow(
				scroll,
				`{row.name}  •  {row.role}`,
				`Hired  •  Training Lv.{row.training}  •  Wage ${row.wage}/day`,
				`TRAIN ${row.trainingCost}`,
				function()
					actionRemote:InvokeServer("TrainStaff", row.id)
				end
			)
		else
			addListRow(
				scroll,
				`{row.name}  •  {row.role}`,
				`Hired  •  Training MAX  •  Wage ${row.wage}/day`,
				nil,
				nil
			)
		end
	end
end

local function openBuild()
	if not latestState then return end
	showModal("Design Studio", `✨ Ambience {latestState.ambience}  •  {latestState.expansion}`)

	local scroll = scrollingList()

	-- Expansion hero.
	local hero = Instance.new("Frame")
	hero.Size = UDim2.new(1, -8, 0, 112)
	hero.BackgroundColor3 = COLORS.RoseLight
	hero.BorderSizePixel = 0
	hero.Parent = scroll
	corner(hero, 20)
	stroke(hero, COLORS.Pink, 1, 0.12)
	gradient(hero, Color3.fromRGB(255, 232, 239), Color3.fromRGB(244, 235, 218))

	local sparkle = textLabel(hero, "✨", UDim2.fromOffset(72, 72), UDim2.fromOffset(18, 18), 38, true)
	sparkle.TextXAlignment = Enum.TextXAlignment.Center
	sparkle.TextYAlignment = Enum.TextYAlignment.Center

	local h = textLabel(hero, "Grow Your Café", UDim2.new(1, -310, 0, 28), UDim2.fromOffset(98, 16), 20, true)
	h.TextColor3 = COLORS.Ink
	local d = textLabel(hero, `Current: {latestState.expansion}\\nEvery expansion grows your forever-café empire.`, UDim2.new(1, -320, 0, 52), UDim2.fromOffset(98, 46), 12, false)
	d.TextColor3 = COLORS.Brown2
	d.TextYAlignment = Enum.TextYAlignment.Top

	if latestState.nextExpansion then
		local expand = button(hero, `EXPAND  ${latestState.nextExpansion.cost}`, UDim2.fromOffset(205, 48), UDim2.new(1, -225, 0.5, -24), COLORS.Pink)
		expand.TextColor3 = COLORS.White
		expand.Activated:Connect(function()
			actionRemote:InvokeServer("ExpandCafe")
		end)
	end

	sectionLabel(scroll, "DECOR COLLECTION", COLORS.Pink)

	local themeIcons = {
		["Cozy"] = "🕯",
		["Natural"] = "🌿",
		["Parisian"] = "🎀",
		["Modern"] = "✨",
		["Pink Café"] = "🌸",
		["Italian Café"] = "☕",
		["Industrial"] = "💡",
		["Luxury"] = "👑",
		["Cute"] = "🐰",
	}

	for _, row in latestState.furniture do
		local primaryText = `BUY  ${row.cost}`
		local secondaryText = row.owned > 0 and `PLACE ×{row.owned}` or nil
		premiumTile(
			scroll,
			themeIcons[row.theme] or "🪑",
			row.name,
			row.premium and "👑 PREMIUM PASS" or row.theme,
			row.premium
				and `Premium collection • +{row.ambience} ambience • {row.owned} in storage`
				or `+{row.ambience} ambience  •  {row.owned} in storage`,
			primaryText,
			function()
				actionRemote:InvokeServer("BuyFurniture", row.id)
			end,
			secondaryText,
			secondaryText and function()
				placementItem = row.id
				movingPlacement = nil
				hideModal(false)
				showToast(`Placing {row.name}: click your café floor. Esc cancels.`, true)
			end or nil,
			row.theme == "Natural" and COLORS.Green
				or row.theme == "Luxury" and COLORS.Gold
				or COLORS.Pink
		)
	end

	if #latestState.placements > 0 then
		sectionLabel(scroll, "IN YOUR CAFÉ", COLORS.Green)
	end
	for _, placed in latestState.placements do
		premiumTile(
			scroll,
			"🛠",
			placed.name,
			"PLACED",
			`Position {placed.x}, {placed.z}  •  Rotation {placed.rotation}°`,
			"ROTATE",
			function()
				actionRemote:InvokeServer("EditFurniture", {
					edit = "Rotate",
					placementId = placed.id,
				})
			end,
			"MOVE",
			function()
				movingPlacement = placed.id
				placementItem = nil
				hideModal(false)
				showToast(`Moving {placed.name}: click a new floor position.`, true)
			end,
			COLORS.Green
		)
	end
end

local function openSettings()
	if not latestState then return end
	showModal("Settings", "Customize your café experience.")

	local scroll = scrollingList()
	addListRow(
		scroll,
		"☕ AFFOGATO CAFÉ • BETA V1",
		"Beta release build • feedback and balance updates will continue.",
		nil,
		nil
	)
	addListRow(
		scroll,
		"First-person prep",
		firstPersonPrep and "Enabled" or "Disabled",
		firstPersonPrep and "ON" or "OFF",
		function()
			firstPersonPrep = not firstPersonPrep
			showToast(firstPersonPrep and "First-person prep enabled." or "First-person prep disabled.", true)
		end
	)
	for key, value in latestState.settings do
		local isOrderMode = key == "autoTakeOrders"
		local displayValue = isOrderMode and tostring(value) or (value and "Enabled" or "Disabled")
		addListRow(
			scroll,
			key:gsub("^%l", string.upper),
			displayValue,
			isOrderMode and "NEXT" or (value and "ON" or "OFF"),
			function()
				local nextValue: any = not value
				if isOrderMode then
					local modes = { "Off", "Hosts Only", "Hosts + Servers" }
					local current = table.find(modes, tostring(value)) or 1
					nextValue = modes[current % #modes + 1]
				end
				actionRemote:InvokeServer("UpdateSetting", {
					key = key,
					value = nextValue,
				})
			end
		)
	end
end

local function openShop()
	showModal("Affogato Boutique", "Cute boosts, café perks, and optional premium extras.")

	local grid = premiumGrid()
	local products = {
		{ icon = "📦", title = "Emergency Restock", id = Meta.DeveloperProducts.EmergencyRestock, product = true, desc = "Refill your core ingredients instantly.", tag = "INSTANT HELP", accent = COLORS.Green },
		{ icon = "💵", title = "$500 Café Cash", id = Meta.DeveloperProducts.CashSmall, product = true, desc = "A quick boost for décor or ingredients.", tag = "CASH BOOST", accent = COLORS.Peach },
		{ icon = "💰", title = "$2,000 Café Cash", id = Meta.DeveloperProducts.CashMedium, product = true, desc = "Grow your next machine or expansion faster.", tag = "POPULAR", accent = COLORS.Gold },
		{ icon = "👑", title = "$6,000 Café Cash", id = Meta.DeveloperProducts.CashLarge, product = true, desc = "A premium boost for ambitious café owners.", tag = "BIG BOOST", accent = COLORS.Lilac },
		{ icon = "⚡", title = "2× Earnings • 15m", id = Meta.DeveloperProducts.Earnings15, product = true, desc = "Double order earnings for fifteen minutes.", tag = "BOOST", accent = COLORS.Pink },
		{ icon = "🌟", title = "2× Earnings • 30m", id = Meta.DeveloperProducts.Earnings30, product = true, desc = "A longer double-earnings café session.", tag = "BEST SESSION", accent = COLORS.Gold },
		{ icon = "🚚", title = "Instant Delivery", id = Meta.DeveloperProducts.InstantDelivery, product = true, desc = "Finish all pending supplier deliveries now.", tag = "CONVENIENCE", accent = COLORS.Green },
	}

	for _, entry in products do
		local configured = entry.id and entry.id > 0
		shopCard(
			grid,
			entry.icon,
			entry.title,
			entry.desc,
			configured and entry.tag or `{entry.tag} • SET ID`,
			configured and "PURCHASE" or nil,
			configured and function()
				MarketplaceService:PromptProductPurchase(player, entry.id)
			end or nil,
			entry.accent
		)
	end

	local passIcons = {
		VIP = "👑",
		ExtraEmployeeSlot = "👥",
		PremiumDecor = "🎀",
		CafeCat = "🐱",
	}
	for name, passId in Meta.Gamepasses do
		local configured = passId > 0
		shopCard(
			grid,
			passIcons[name] or "✨",
			name,
			name == "VIP" and "Permanent owner prestige and café bonuses."
				or name == "ExtraEmployeeSlot" and "Run a bigger staff team at the same time."
				or name == "PremiumDecor" and "Unlock a premium collection of decorative pieces."
				or name == "CafeCat" and "A tiny café companion for your shop."
				or "Permanent café perk.",
			configured and "GAMEPASS" or "GAMEPASS • SET ID",
			configured and "BUY PASS" or nil,
			configured and function()
				MarketplaceService:PromptGamePassPurchase(player, passId)
			end or nil,
			name == "CafeCat" and COLORS.RoseLight or COLORS.Lilac
		)
	end
end

local function openEmpire()
	if not latestState then return end
	showModal("Café Empire", "Your long-term progression never hard-caps.")

	local scroll = scrollingList()
	addListRow(
		scroll,
		`⭐ Legacy Stars: {latestState.legacyStars or 0}`,
		"Earn 1 Legacy Star every 250 completed orders. Each star permanently boosts café earnings.",
		nil,
		nil
	)
	addListRow(
		scroll,
		`Expansion {latestState.expansionLevel or 1} • {latestState.expansion}`,
		`Current skyline: {latestState.expansionFloors or 1} floor(s). New expansion tiers are generated forever.`,
		nil,
		nil
	)
	addListRow(
		scroll,
		`{latestState.completedOrders or 0} lifetime orders`,
		`Lifetime cash earned: ${math.floor(latestState.lifetimeCash or latestState.cash or 0)}`,
		nil,
		nil
	)
	if latestState.nextExpansion then
		addListRow(
			scroll,
			`Next: {latestState.nextExpansion.name}`,
			`Skyline target: {latestState.nextExpansion.floorCount or 1} floor(s)`,
			`${latestState.nextExpansion.cost}`,
			function()
				actionRemote:InvokeServer("ExpandCafe")
			end
		)
	end
end

-- =========================
-- PREPARATION MINIGAMES
-- =========================

local rapidSteps = {
	ScoopGelato = true,
	PortionDough = true,
	PortionBatter = true,
	ShapeDough = true,
}

local timingSteps = {
	PullEspresso = true,
	Bake = true,
}

local holdSteps = {
	AddMilk = true,
	PourEspresso = true,
}

local function finishStep(quality: number)
	local success, result = prepRemote:InvokeServer("Step", math.clamp(quality, 0.78, 1))
	if not success then
		showToast(tostring(result), false)
		return
	end

	playFeedback("success")

	if result.completed then
		prepActive = false
		player.CameraMode = Enum.CameraMode.Classic
		hideModal(false)
		showToast(`✨ {result.displayName} ready!`, true)
		return
	end

	task.defer(function()
		renderStep(result)
	end)
end

local function stepTitle(step: string): string
	local names = {
		SelectCup = "Pick a cup", SelectIcedCup = "Pick an iced cup",
		PullEspresso = "Pull espresso", AddMilk = "Pour milk",
		PourEspresso = "Pour espresso", AddCaramel = "Caramel drizzle",
		AddIce = "Add ice", SelectVanilla = "Vanilla gelato",
		SelectChocolate = "Chocolate gelato", ScoopGelato = "Scoop gelato",
		AddChocolate = "Chocolate", SelectCookieDough = "Cookie dough",
		PortionDough = "Portion dough", SelectPastryDough = "Pastry dough",
		ShapeDough = "Roll the dough", SelectMuffinBatter = "Muffin batter",
		PortionBatter = "Fill the muffin cup", Bake = "Bake until golden",
		LatteArt = "Pour latte art", AddTopping = "Add the topping",
		AddFruit = "Add fresh fruit", MixBatter = "Mix the batter",
		PipeFrosting = "Pipe the frosting", DecorateCookie = "Decorate the cookie",
		ScoopTea = "Measure the tea", WhiskTea = "Whisk the matcha",
		SteepTea = "Steep the tea", CookBoba = "Cook the boba",
		AddBoba = "Add boba pearls", Blend = "Blend until smooth",
		PourBatter = "Pour the batter", CookWaffle = "Cook the waffle",
		FlipPancake = "Flip the pancake", StackPancakes = "Stack the pancakes",
		SliceBread = "Slice the bread", AddCheese = "Add cheese",
		ToastSandwich = "Toast the sandwich",
	}
	return names[step] or step
end

local function prepHeader(stepData, icon: string)
	local heading = textLabel(content, `{icon}  {stepTitle(stepData.step)}`, UDim2.new(1, 0, 0, 42), UDim2.fromOffset(0, 0), 23, true)
	heading.TextXAlignment = Enum.TextXAlignment.Center
	heading.TextColor3 = COLORS.Ink
	heading.ZIndex = 25

	local progress = Instance.new("Frame")
	progress.Size = UDim2.fromOffset(280, 9)
	progress.Position = UDim2.new(0.5, -140, 0, 49)
	progress.BackgroundColor3 = Color3.fromRGB(228, 211, 201)
	progress.BorderSizePixel = 0
	progress.ZIndex = 24
	progress.Parent = content
	corner(progress, 8)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(math.clamp(stepData.stepNumber / stepData.totalSteps, 0, 1), 1)
	fill.BackgroundColor3 = COLORS.Pink
	fill.BorderSizePixel = 0
	fill.ZIndex = 25
	fill.Parent = progress
	corner(fill, 8)
end

local function easyStep(stepData, icon: string, actionText: string?)
	prepHeader(stepData, icon)

	local stage = Instance.new("Frame")
	stage.Size = UDim2.fromOffset(400, 315)
	stage.Position = UDim2.new(0.5, -200, 0, 72)
	stage.BackgroundColor3 = COLORS.Cream2
	stage.BorderSizePixel = 0
	stage.ZIndex = 24
	stage.Parent = content
	corner(stage, 28)
	stroke(stage, COLORS.Pink, 2, 0.18)
	gradient(stage, Color3.fromRGB(255, 250, 246), Color3.fromRGB(249, 230, 223))

	local art = textLabel(stage, icon, UDim2.new(1, 0, 0, 180), UDim2.fromOffset(0, 20), 88, true)
	art.TextXAlignment = Enum.TextXAlignment.Center
	art.TextYAlignment = Enum.TextYAlignment.Center
	art.ZIndex = 25

	local b = button(stage, actionText or "ADD", UDim2.fromOffset(220, 58), UDim2.new(0.5, -110, 1, -82), COLORS.Pink)
	b.TextColor3 = COLORS.White
	b.TextSize = 18
	b.ZIndex = 26
	table.insert(connections, b.Activated:Connect(function()
		playFeedback("click")
		b.Text = "DONE ✨"
		b.Active = false
		task.delay(0.12, function() finishStep(1) end)
	end))
end

local function dragDistanceGame(stepData, icon: string, labelText: string, goal: number)
	prepHeader(stepData, icon)

	local board = Instance.new("Frame")
	board.Size = UDim2.fromOffset(560, 350)
	board.Position = UDim2.new(0.5, -280, 0, 70)
	board.BackgroundColor3 = Color3.fromRGB(220, 174, 130)
	board.BorderSizePixel = 0
	board.Active = true
	board.ZIndex = 24
	board.Parent = content
	corner(board, 28)
	stroke(board, Color3.fromRGB(159, 108, 74), 2, 0.2)

	local work = Instance.new("Frame")
	work.Size = UDim2.fromOffset(390, 175)
	work.Position = UDim2.new(0.5, -195, 0.5, -80)
	work.BackgroundColor3 = Color3.fromRGB(244, 208, 153)
	work.BorderSizePixel = 0
	work.ZIndex = 25
	work.Parent = board
	corner(work, 70)

	local label = textLabel(work, labelText, UDim2.fromScale(1, 1), UDim2.new(), 17, true)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextColor3 = Color3.fromRGB(159, 104, 61)
	label.ZIndex = 26

	local tool = button(board, (stepData.step == "WhiskTea" or stepData.step == "MixBatter" or stepData.step == "Blend") and "🥄" or "━━ ROLL ━━", UDim2.fromOffset(235, 56), UDim2.new(0.5, -118, 0.5, -25), Color3.fromRGB(178, 119, 76))
	tool.TextColor3 = COLORS.Cream
	tool.TextSize = (stepData.step == "WhiskTea" or stepData.step == "MixBatter" or stepData.step == "Blend") and 32 or 15
	tool.ZIndex = 28

	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(360, 12)
	bar.Position = UDim2.new(0.5, -180, 1, -52)
	bar.BackgroundColor3 = Color3.fromRGB(179, 129, 92)
	bar.BorderSizePixel = 0
	bar.ZIndex = 26
	bar.Parent = board
	corner(bar, 8)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(250, 224, 159)
	fill.BorderSizePixel = 0
	fill.ZIndex = 27
	fill.Parent = bar
	corner(fill, 8)

	local dragging = false
	local last: Vector2? = nil
	local travel = 0
	local offset = Vector2.zero

	local function begin(input)
		dragging = true
		last = Vector2.new(input.Position.X, input.Position.Y)
		offset = Vector2.new(input.Position.X - tool.AbsolutePosition.X, input.Position.Y - tool.AbsolutePosition.Y)
	end

	local function update(input)
		if not dragging then return end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		if last then travel += (point - last).Magnitude end
		last = point

		local bx, by = board.AbsolutePosition.X, board.AbsolutePosition.Y
		local x = math.clamp(point.X - bx - offset.X, 20, board.AbsoluteSize.X - tool.AbsoluteSize.X - 20)
		local y = math.clamp(point.Y - by - offset.Y, 70, board.AbsoluteSize.Y - tool.AbsoluteSize.Y - 55)
		tool.Position = UDim2.fromOffset(x, y)

		local alpha = math.clamp(travel / goal, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		work.Size = UDim2.fromOffset(math.floor(390 + alpha * 38), math.floor(175 - alpha * 25))
		if alpha >= 1 then
			dragging = false
			tool.Text = "READY ✨"
			finishStep(1)
		end
	end

	table.insert(connections, tool.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then begin(input) end
	end))
	table.insert(connections, board.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not dragging then
			dragging = true
			last = Vector2.new(input.Position.X, input.Position.Y)
			offset = Vector2.new(tool.AbsoluteSize.X / 2, tool.AbsoluteSize.Y / 2)
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then update(input) end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			last = nil
		end
	end))
end

local function pourGame(stepData, icon: string, liquidColor: Color3)
	prepHeader(stepData, icon)

	local scene = Instance.new("Frame")
	scene.Size = UDim2.fromOffset(560, 360)
	scene.Position = UDim2.new(0.5, -280, 0, 70)
	scene.BackgroundColor3 = COLORS.Cream2
	scene.BorderSizePixel = 0
	scene.Active = true
	scene.ZIndex = 24
	scene.Parent = content
	corner(scene, 28)

	local cup = Instance.new("Frame")
	cup.Size = UDim2.fromOffset(180, 145)
	cup.Position = UDim2.new(0.5, -90, 1, -180)
	cup.BackgroundColor3 = Color3.fromRGB(245, 237, 226)
	cup.BorderSizePixel = 0
	cup.ClipsDescendants = true
	cup.ZIndex = 25
	cup.Parent = scene
	corner(cup, 28)
	stroke(cup, COLORS.Brown, 2, 0.45)

	local liquid = Instance.new("Frame")
	liquid.AnchorPoint = Vector2.new(0, 1)
	liquid.Size = UDim2.new(1, -14, 0, 0)
	liquid.Position = UDim2.new(0, 7, 1, -7)
	liquid.BackgroundColor3 = liquidColor
	liquid.BorderSizePixel = 0
	liquid.ZIndex = 26
	liquid.Parent = cup
	corner(liquid, 20)

	local heart = textLabel(cup, "♡", UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0.16, 0), 22, true)
	heart.TextXAlignment = Enum.TextXAlignment.Center
	heart.TextColor3 = COLORS.PinkDark
	heart.ZIndex = 28

	local pitcher = button(scene, icon, UDim2.fromOffset(125, 105), UDim2.fromOffset(45, 85), COLORS.Cream)
	pitcher.TextSize = 46
	pitcher.ZIndex = 28

	local hint = textLabel(scene, "Drag over the cup to pour", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 16), 14, true)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextColor3 = COLORS.Brown2
	hint.ZIndex = 27

	local dragging = false
	local fillAlpha = 0
	local pouring = false
	local dragOffset = Vector2.zero

	local function move(input)
		if not dragging then return end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		local sx, sy = scene.AbsolutePosition.X, scene.AbsolutePosition.Y
		local x = math.clamp(point.X - sx - dragOffset.X, 8, scene.AbsoluteSize.X - pitcher.AbsoluteSize.X - 8)
		local y = math.clamp(point.Y - sy - dragOffset.Y, 55, scene.AbsoluteSize.Y - pitcher.AbsoluteSize.Y - 8)
		pitcher.Position = UDim2.fromOffset(x, y)

		local centerX = pitcher.AbsolutePosition.X + pitcher.AbsoluteSize.X / 2
		local cupX = cup.AbsolutePosition.X + cup.AbsoluteSize.X / 2
		local bottom = pitcher.AbsolutePosition.Y + pitcher.AbsoluteSize.Y
		pouring = math.abs(centerX - cupX) < 115 and bottom < cup.AbsolutePosition.Y + 42
		pitcher.Rotation = pouring and 16 or 0
	end

	table.insert(connections, pitcher.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragOffset = Vector2.new(input.Position.X - pitcher.AbsolutePosition.X, input.Position.Y - pitcher.AbsolutePosition.Y)
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then move(input) end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function(dt)
		if not pouring then return end
		fillAlpha = math.clamp(fillAlpha + dt * 0.44, 0, 1)
		liquid.Size = UDim2.new(1, -14, fillAlpha, 0)
		if fillAlpha > 0.68 then hint.Text = "♡ Lovely!" end
		if fillAlpha >= 0.88 then
			dragging = false
			pouring = false
			finishStep(1)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			pouring = false
			pitcher.Rotation = 0
			if fillAlpha >= 0.55 then finishStep(math.clamp(0.88 + fillAlpha * 0.12, 0.88, 1)) end
		end
	end))
end

local function latteArtGame(stepData)
	prepHeader(stepData, "♡")

	local cup = Instance.new("Frame")
	cup.Size = UDim2.fromOffset(330, 300)
	cup.Position = UDim2.new(0.5, -165, 0, 82)
	cup.BackgroundColor3 = Color3.fromRGB(167, 103, 68)
	cup.BorderSizePixel = 0
	cup.Active = true
	cup.ZIndex = 24
	cup.Parent = content
	corner(cup, 150)
	stroke(cup, CREAM, 8, 0.05)

	local foam = Instance.new("Frame")
	foam.Size = UDim2.new(1, -32, 1, -32)
	foam.Position = UDim2.fromOffset(16, 16)
	foam.BackgroundColor3 = Color3.fromRGB(242, 226, 195)
	foam.BorderSizePixel = 0
	foam.ZIndex = 25
	foam.Parent = cup
	corner(foam, 145)

	local hint = textLabel(foam, "Draw a heart ♡", UDim2.fromScale(1, 1), UDim2.new(), 20, true)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextYAlignment = Enum.TextYAlignment.Center
	hint.TextColor3 = Color3.fromRGB(183, 137, 108)
	hint.ZIndex = 26

	local drawing = false
	local distance = 0
	local last: Vector2? = nil
	local dots = 0

	local function draw(input)
		if not drawing then return end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		if last then distance += (point - last).Magnitude end
		last = point
		if dots < 28 then
			dots += 1
			local dot = Instance.new("Frame")
			dot.Size = UDim2.fromOffset(10, 10)
			dot.Position = UDim2.fromOffset(point.X - foam.AbsolutePosition.X - 5, point.Y - foam.AbsolutePosition.Y - 5)
			dot.BackgroundColor3 = Color3.fromRGB(255, 249, 234)
			dot.BorderSizePixel = 0
			dot.ZIndex = 27
			dot.Parent = foam
			corner(dot, 10)
		end
		if distance >= 260 then
			drawing = false
			hint.Text = "Beautiful ✨"
			finishStep(1)
		end
	end

	table.insert(connections, foam.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drawing = true
			last = Vector2.new(input.Position.X, input.Position.Y)
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then draw(input) end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drawing = false
			if distance >= 150 then finishStep(0.9) end
		end
	end))
end

local function bakeGame(stepData)
	prepHeader(stepData, "🔥")

	local oven = Instance.new("Frame")
	oven.Size = UDim2.fromOffset(520, 340)
	oven.Position = UDim2.new(0.5, -260, 0, 75)
	oven.BackgroundColor3 = Color3.fromRGB(84, 73, 68)
	oven.BorderSizePixel = 0
	oven.ZIndex = 24
	oven.Parent = content
	corner(oven, 26)

	local window = Instance.new("Frame")
	window.Size = UDim2.fromOffset(390, 200)
	window.Position = UDim2.new(0.5, -195, 0, 32)
	window.BackgroundColor3 = Color3.fromRGB(70, 59, 54)
	window.BorderSizePixel = 0
	window.ZIndex = 25
	window.Parent = oven
	corner(window, 20)

	local pastries = textLabel(window, "🥐  🧁  🍪", UDim2.fromScale(1, 1), UDim2.new(), 48, true)
	pastries.TextXAlignment = Enum.TextXAlignment.Center
	pastries.TextYAlignment = Enum.TextYAlignment.Center
	pastries.ZIndex = 26

	local status = textLabel(oven, "Baking…", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 238), 14, true)
	status.TextXAlignment = Enum.TextXAlignment.Center
	status.TextColor3 = COLORS.Cream
	status.ZIndex = 26

	local remove = button(oven, "OPEN OVEN", UDim2.fromOffset(220, 50), UDim2.new(0.5, -110, 1, -62), COLORS.Cream2)
	remove.ZIndex = 27
	local started = os.clock()

	table.insert(connections, RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		if elapsed > 1.3 then
			remove.BackgroundColor3 = COLORS.Green
			remove.TextColor3 = COLORS.White
			remove.Text = "TAKE THEM OUT ✨"
			status.Text = "Golden!"
		end
	end))
	table.insert(connections, remove.Activated:Connect(function()
		local elapsed = os.clock() - started
		if elapsed < 1.25 then
			status.Text = "Almost ready…"
			return
		end
		finishStep(math.clamp(0.9 + math.min(elapsed, 4) * 0.025, 0.9, 1))
	end))
end

renderStep = function(stepData)
	prepActive = true
	if firstPersonPrep then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
	showModal(stepData.displayName, `Step {stepData.stepNumber}/{stepData.totalSteps}`)

	local step = stepData.step
	local icon = ({
		SelectCup = "☕", SelectIcedCup = "🧊", PullEspresso = "☕",
		AddMilk = "🥛", PourEspresso = "☕", AddCaramel = "🍯", AddIce = "🧊",
		SelectVanilla = "🍨", SelectChocolate = "🍫", ScoopGelato = "🍨",
		AddChocolate = "🍫", SelectCookieDough = "🍪", PortionDough = "🍪",
		SelectPastryDough = "🥐", ShapeDough = "🥐", SelectMuffinBatter = "🧁",
		PortionBatter = "🧁", Bake = "🔥", LatteArt = "♡", AddTopping = "✨",
		AddFruit = "🍓", MixBatter = "🥣", PipeFrosting = "🎂", DecorateCookie = "🍪",
		ScoopTea = "🫖", WhiskTea = "🍵", SteepTea = "🫖", CookBoba = "🧋",
		AddBoba = "🧋", Blend = "🥤", PourBatter = "🥣", CookWaffle = "🧇",
		FlipPancake = "🥞", StackPancakes = "🥞", SliceBread = "🥪",
		AddCheese = "🧀", ToastSandwich = "🥪",
	})[step] or "✨"

	if step == "ShapeDough" then
		dragDistanceGame(stepData, icon, "CROISSANT DOUGH", 620)
	elseif step == "WhiskTea" or step == "MixBatter" or step == "Blend" then
		dragDistanceGame(stepData, icon, step == "WhiskTea" and "MATCHA" or step == "Blend" and "SMOOTHIE" or "BATTER", 520)
	elseif step == "AddMilk" then
		pourGame(stepData, "🥛", Color3.fromRGB(240, 226, 194))
	elseif step == "PourEspresso" then
		pourGame(stepData, "☕", Color3.fromRGB(105, 61, 38))
	elseif step == "PourBatter" or step == "PortionBatter" then
		pourGame(stepData, "🥣", Color3.fromRGB(235, 204, 145))
	elseif step == "LatteArt" then
		latteArtGame(stepData)
	elseif step == "Bake" or step == "CookWaffle" or step == "ToastSandwich" then
		bakeGame(stepData)
	elseif step == "FlipPancake" then
		easyStep(stepData, "🥞", "FLIP! ✨")
	elseif step == "PipeFrosting" or step == "DecorateCookie" then
		latteArtGame(stepData)
	else
		easyStep(stepData, icon, step == "PullEspresso" and "PULL SHOT" or "ADD")
	end
end

local function openStation(station: string)
	if not latestState then return end
	showModal(`{station} Station`, "Choose what you want to prepare.")

	local scroll = scrollingList()
	for _, recipe in Recipes.List do
		if recipe.station == station then
			local locked = latestState.level < (recipe.unlockLevel or 1)
			addListRow(
				scroll,
				recipe.displayName,
				locked and `Unlocks at level {recipe.unlockLevel}` or `${recipe.price} menu value`,
				locked and nil or "PREPARE",
				locked and nil or function()
					local success, result = prepRemote:InvokeServer("Start", {
						recipeId = recipe.id,
						station = station,
					})
					if success then
						renderStep(result)
					else
						showToast(tostring(result), false)
					end
				end
			)
		end
	end
end

local openLife: (() -> ())?

local function openManagement()
	showModal("My Café Phone", "Tap an app — notifications mark something that needs you.")
	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 23
	grid.Parent = content

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(150, 92)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Parent = grid

	local categories = {
		{ "🧾 Orders", function()
			hideModal(false)
			workTab = "Orders"
			orderCard.Visible = true
		end },
		{ "🎁 Daily Reward", openDaily, latestState and latestState.dailyClaimable and 1 or 0 },
		{ "🎯 Quests", openChallenges, latestState and (function() local n = 0 for _, q in latestState.challenges or {} do if not q.claimed and q.progress >= q.target then n += 1 end end return n end)() or 0 },
		{ "📦 Inventory", openInventory },
		{ "🚚 Suppliers", openSuppliers },
		{ "🚚 Deliveries", openInventory, latestState and #latestState.deliveries or 0 },
		{ "⚡ Upgrades", openUpgrades },
		{ "👥 Staff", openStaff },
		{ "🪑 Build", openBuild },
		{ "🎉 Events", openEvents, latestState and latestState.event and 1 or 0 },
		{ "🎟 Codes", openCodes },
		{ "🛒 Robux Shop", openShop },
		{ "⚙ Settings", openSettings },
		{ "🌆 City & Life", openLife },
	}

	for _, entry in categories do
		local b = button(grid, entry[1], UDim2.fromOffset(150, 92), nil, COLORS.Cream2)
		b.TextSize = 16
		b.ZIndex = 24
		local badgeCount = tonumber(entry[3]) or 0
		if badgeCount > 0 then
			local badge = textLabel(b, badgeCount > 9 and "9+" or tostring(badgeCount), UDim2.fromOffset(24, 24), UDim2.new(1, -20, 0, -6), 11, true)
			badge.BackgroundColor3 = COLORS.Red
			badge.TextColor3 = COLORS.White
			badge.TextXAlignment = Enum.TextXAlignment.Center
			badge.TextYAlignment = Enum.TextYAlignment.Center
			badge.ZIndex = 26
			corner(badge, 99)
		end
		local callback = entry[2]
		if type(callback) == "function" then
			table.insert(connections, b.Activated:Connect(callback))
		else
			warn(`Management button "{entry[1]}" has no callback`)
			b.Active = false
			b.AutoButtonColor = false
		end
	end
end


local function lifeAction(action: string, payload: any?)
	local ok, message = actionRemote:InvokeServer(action, payload)
	if message then showToast(tostring(message), ok == true) end
end

local function openLifeOverview()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Affogato Life", `🌦 {latestState.weather or "Sunny"}  •  {latestState.season or "Spring"}  •  ★ {string.format("%.1f", f.reviews.average or 5)}`)

	local scroll = scrollingList()

	addListRow(
		scroll,
		`💰 Tip Jar  •  ${f.tipJar or 0}`,
		`Best service combo: {f.bestCombo or 0}  •  {f.regularCount or 0} regular customers`,
		(f.tipJar or 0) > 0 and "COLLECT" or nil,
		(f.tipJar or 0) > 0 and function() lifeAction("Life/ClaimTipJar") end or nil
	)

	addListRow(
		scroll,
		`🏠 City Apartment  •  Lv.{f.apartments.level or 0}`,
		f.apartments.owned and "Decorate, invite friends, and upgrade your city home." or "Own a place in Affogato City.",
		f.apartments.owned and "UPGRADE" or "BUY",
		function() lifeAction("Life/BuyApartment") end
	)

	addListRow(
		scroll,
		`🛵 Delivery Jobs  •  {f.deliveries.completed or 0} complete`,
		f.deliveries.active and `Deliver to {f.deliveries.active.destination}` or "Take café orders around the city.",
		f.deliveries.active and "COMPLETE" or "START",
		function()
			lifeAction(f.deliveries.active and "Life/CompleteDelivery" or "Life/StartDelivery")
		end
	)

	addListRow(
		scroll,
		`🎂 Private Events  •  {f.privateEvents.completed or 0} hosted`,
		f.privateEvents.active and `{f.privateEvents.active.name} • {f.privateEvents.active.guests} guests` or "Birthdays, date nights, creator meetups, and office parties.",
		f.privateEvents.active and "FINISH" or "BOOK",
		function()
			lifeAction(f.privateEvents.active and "Life/CompletePrivateEvent" or "Life/BookPrivateEvent")
		end
	)

	addListRow(
		scroll,
		`🍽 Catering  •  {f.catering.completed or 0} jobs`,
		f.catering.active and `{f.catering.active.name} • ${f.catering.active.reward}` or "Weddings, hotels, offices, festivals, and fundraisers.",
		f.catering.active and "COMPLETE" or "BOOK JOB",
		function()
			lifeAction(f.catering.active and "Life/CompleteCatering" or "Life/StartCatering")
		end
	)

	addListRow(
		scroll,
		`🏆 City Challenge  •  {f.serverContribution or 0}/25`,
		"Every order contributes to city-wide goals.",
		(f.serverContribution or 0) >= 25 and "CLAIM" or nil,
		(f.serverContribution or 0) >= 25 and function() lifeAction("Life/ClaimServerChallenge") end or nil,
		math.min(1, (f.serverContribution or 0) / 25)
	)

	addListRow(
		scroll,
		`💤 Managed income  •  ${f.offlineBank or 0}`,
		"Managers and franchise locations keep a limited business running while you are away.",
		(f.offlineBank or 0) > 0 and "COLLECT" or nil,
		(f.offlineBank or 0) > 0 and function() lifeAction("Life/ClaimOffline") end or nil
	)
end

local function openExpansionLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Café Expansion", "Build beyond the starter shop — indoors, outdoors, upstairs, downstairs, and drive-thru.")

	local scroll = scrollingList()
	addListRow(scroll, `🌷 Patio Lv.{f.patio.level or 0}`, "Outdoor tables, umbrellas, heaters, flower walls, and seasonal patio décor.", "UPGRADE", function() lifeAction("Life/UpgradePatio") end)
	addListRow(scroll, `🚗 Drive-Thru Lv.{f.driveThru.level or 0}`, "Car customers, menu boards, and a dedicated pickup lane.", f.driveThru.unlocked and "UPGRADE" or "BUILD", function() lifeAction("Life/UpgradeDriveThru") end)
	addListRow(scroll, `🌇 Rooftop Lv.{f.rooftop.level or 0}`, "Second-floor lounge, rooftop garden, VIP seating, dessert bar, and events.", "UPGRADE", function() lifeAction("Life/UpgradeRooftop") end)
	addListRow(scroll, `🧊 Basement Kitchen Lv.{f.basement.level or 0}`, "Professional kitchen, freezer, stockroom, employee room, office, and deliveries.", "UPGRADE", function() lifeAction("Life/UpgradeBasement") end)
	addListRow(scroll, `📦 Stockroom Lv.{f.stockroom.level or 1}`, `Boxes: {f.stockroom.boxes or 0}  •  Waste: {f.stockroom.waste or 0}`, "UPGRADE", function() lifeAction("Life/UpgradeStockroom") end)
	if (f.stockroom.waste or 0) > 0 then
		addListRow(scroll, "🥖 Food Rescue", "Donate surplus instead of throwing it away.", "DONATE", function() lifeAction("Life/DonateWaste") end)
	end

	for _, station in f.stations or {} do
		addListRow(
			scroll,
			`{station.icon} {station.name}`,
			station.owned and "Installed in your café." or `Unlock Lv.{station.unlock}  •  ${station.cost}`,
			station.owned and nil or "BUILD",
			station.owned and nil or function() lifeAction("Life/BuyStation", station.id) end
		)
	end
end

local function openBusinessLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Business Studio", "Run the café like a real business — reviews, pricing, suppliers, analytics, ads, and branding.")

	local scroll = scrollingList()
	addListRow(scroll, `⭐ Reviews  •  {string.format("%.2f", f.reviews.average or 5)} / 5`, `{f.reviews.total or 0} reviews  •  {f.regularCount or 0} regulars`, nil, nil)

	local report = f.dailyReport or {}
	addListRow(scroll, "📊 Today", `Revenue ${report.revenue or 0}  •  {report.orders or 0} orders  •  {report.customers or 0} guests`, "CLOSE DAY", function() lifeAction("Life/CloseDay") end)

	for _, investment in f.investments or {} do
		addListRow(
			scroll,
			`📈 {investment.name}  •  Lv.{investment.level}`,
			investment.description,
			`${investment.cost}`,
			function() lifeAction("Life/Invest", investment.id) end
		)
	end

	addListRow(scroll, "📣 Local Billboard", "Bring extra attention to your café.", "$750", function() lifeAction("Life/Advertise", "Billboard") end)
	addListRow(scroll, "📱 Social Campaign", "Push your café on Affogato social feeds.", "$1100", function() lifeAction("Life/Advertise", "Social") end)
	addListRow(scroll, "✨ Influencer Campaign", "High-cost campaign with stronger viral potential.", "$1800", function() lifeAction("Life/Advertise", "Influencer") end)

	addListRow(scroll, `🎁 Packaging  •  {f.packaging}`, "Upgrade cups, boxes, bags, ribbons, and branded takeout packaging.", "UPGRADE", function() lifeAction("Life/UpgradePackaging") end)

	for supplierId, rep in f.supplierReputation or {} do
		addListRow(scroll, `🚚 {supplierId} Supplier  •  Relationship {rep}`, "Build loyalty for better ingredient sourcing.", "IMPROVE", function() lifeAction("Life/UpgradeSupplier", supplierId) end)
	end
end

local function openStaffLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Team & Automation", "Schedules, talents, uniforms, breaks, leveling, managers, and specialist roles.")

	local scroll = scrollingList()
	local meta = f.staffMeta or {}
	for _, row in latestState.staff do
		if row.hired then
			local m = meta[row.id] or {}
			addListRow(
				scroll,
				`👤 {row.name}  •  {row.role}`,
				`{m.rarity or "Common"} • {m.trait or "Reliable"} • Lv.{m.level or 1} • Energy {m.energy or 100}% • {m.schedule or "All Day"} • {m.uniform or "Blush"}`,
				"BREAK",
				function() lifeAction("Life/StaffBreak", row.id) end
			)
			addListRow(
				scroll,
				`🕒 {row.name}'s shift`,
				`Current: {m.schedule or "All Day"}`,
				"NEXT SHIFT",
				function()
					local shifts = { "Morning", "Afternoon", "Evening", "Night", "All Day" }
					local current = m.schedule or "All Day"
					local index = table.find(shifts, current) or 5
					lifeAction("Life/SetStaffSchedule", { staffId = row.id, schedule = shifts[index % #shifts + 1] })
				end
			)
			addListRow(
				scroll,
				`🎀 {row.name}'s uniform`,
				`Current: {m.uniform or "Blush"}`,
				"CHANGE",
				function()
					local colors = { "Blush", "Sage", "Cream", "Cocoa", "Lavender", "Gold" }
					local index = table.find(colors, m.uniform or "Blush") or 1
					lifeAction("Life/CustomizeUniform", { staffId = row.id, color = colors[index % #colors + 1] })
				end
			)
		end
	end

	addListRow(scroll, "🧑‍💼 Manager Automation", "Managers optimize shifts, protect offline income, and reduce micromanagement.", nil, nil)
	addListRow(scroll, "🧹 Cleaner / Dishwasher", "Dirty tables and dishes become part of the café floor loop.", nil, nil)
	addListRow(scroll, "🚚 Delivery Driver", "Specialists support city deliveries and supplier logistics.", nil, nil)
	addListRow(scroll, "📱 Social Media Manager", "Trend-focused staff support viral café growth.", nil, nil)
end

local function openCollectionLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Collections", "Recipes, pets, stickers, secrets, titles, lore, and achievements.")

	local scroll = scrollingList()

	for _, pet in f.pets or {} do
		addListRow(
			scroll,
			`{pet.icon} {pet.name}`,
			pet.equipped and "Following you around the café ♡" or pet.owned and "Owned" or `Permanent café companion • ${pet.cost}`,
			pet.equipped and nil or (pet.owned and "EQUIP" or "ADOPT"),
			pet.equipped and nil or function() lifeAction("Life/BuyPet", pet.id) end
		)
	end

	for _, titleRow in f.titles or {} do
		addListRow(
			scroll,
			`🏅 {titleRow.name}`,
			`Unlocked at {titleRow.requirement} completed orders`,
			f.title == titleRow.id and nil or "EQUIP",
			f.title == titleRow.id and nil or function() lifeAction("Life/EquipTitle", titleRow.id) end
		)
	end

	local collectibleCount = 0
	for _ in f.collectibles or {} do collectibleCount += 1 end
	local stickerCount = 0
	for _ in f.stickers or {} do stickerCount += 1 end
	addListRow(scroll, `🔎 Secret Collectibles  •  {collectibleCount}`, "Golden beans, postcards, plushies, stamps, recipe books, and city secrets.", nil, nil)
	addListRow(scroll, `📒 Sticker Album  •  {stickerCount}`, "Earn stickers from recipes, events, quests, achievements, and exploration.", nil, nil)
	addListRow(scroll, "📖 Lore Journal", "NPC stories, recipe origins, city history, and secret discoveries are tracked here.", nil, nil)

	sectionLabel(scroll, "PET STYLE", COLORS.Green)
	addListRow(
		scroll,
		`🎀 {f.petCustomization and f.petCustomization.outfit or "Ribbon"} outfit`,
		`Bed: {f.petCustomization and f.petCustomization.bed or "Blush"} • Toy: {f.petCustomization and f.petCustomization.toy or "Ball"}`,
		"STYLE",
		function()
			lifeAction("Life/CustomizePet", { outfit = "Flower Bow", bed = "Sage Cloud", toy = "Macaron Toy" })
		end
	)

	sectionLabel(scroll, "COMMUNITY DÉCOR MARKET", COLORS.Gold)
	for _, listing in f.communityMarket or {} do
		addListRow(
			scroll,
			`🛍 {listing.itemId}`,
			`Seller: {listing.seller} • ${listing.price}`,
			"BUY",
			function() lifeAction("Life/MarketBuy", listing.id) end
		)
	end
end

local function openSocialLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Social Café", "Visit, like, rate, help, share, gift, and build with other café owners.")

	local scroll = scrollingList()
	addListRow(scroll, `♡ Café Likes  •  {f.likesReceived or 0}`, "Other players can favorite your café.", nil, nil)
	addListRow(scroll, `📖 Guestbook  •  {#(f.guestbook or {})} messages`, "Visitors can leave short preset compliments.", nil, nil)
	addListRow(scroll, "👥 Shared Café", f.groupCafe.enabled and "Co-op café ownership is enabled." or "Enable shared building/job permissions for trusted friends.", f.groupCafe.enabled and "DISABLE" or "ENABLE", function() lifeAction("Life/ToggleGroupCafe") end)
	addListRow(scroll, "🧑‍🍳 Job Permissions", "Assign friends as cashier, barista, manager, or decorator.", nil, nil)
	addListRow(scroll, "🎁 Gifting", "Gift café cash to friends in the current server.", nil, nil)
	addListRow(scroll, "🌟 Best Café Tours", "Visit other server cafés, earn a small visiting bonus, and rate décor.", nil, nil)

	sectionLabel(scroll, "SERVER CAFÉ TOURS", COLORS.Pink)
	for _, cafeRow in latestState.socialCafes or {} do
		addListRow(
			scroll,
			`☕ {cafeRow.name}  •  Lv.{cafeRow.level}`,
			`★ {string.format("%.2f", cafeRow.reputation)}  •  {cafeRow.orders} orders`,
			"VISIT",
			function() lifeAction("Life/VisitCafe", cafeRow.userId) end
		)
		addListRow(
			scroll,
			`♡ Like {cafeRow.name}`,
			"Support another café owner.",
			"LIKE",
			function() lifeAction("Life/LikeCafe", cafeRow.userId) end
		)
		addListRow(
			scroll,
			`⭐ Rate {cafeRow.name}`,
			"Leave a 5-star décor rating after your visit.",
			"5 STARS",
			function() lifeAction("Life/RateCafe", { userId = cafeRow.userId, stars = 5 }) end
		)
		addListRow(
			scroll,
			`📖 Guestbook • {cafeRow.name}`,
			"Leave a cute preset compliment.",
			"SIGN",
			function() lifeAction("Life/Guestbook", { userId = cafeRow.userId, message = "Absolutely adorable café! ♡" }) end
		)
	end

	sectionLabel(scroll, "DISTRICT TRANSIT", COLORS.Green)
	for _, district in (f.catalog and f.catalog.districts) or {} do
		addListRow(scroll, `🚋 {district}`, "Ride the city transit network.", "GO", function()
			lifeAction("Life/Transit", district)
		end)
	end
end

local function openEmpireLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Forever Café", "Prestige, franchises, investments, city milestones, and progression designed to keep expanding.")

	local scroll = scrollingList()
	addListRow(scroll, `✨ Prestige {f.prestige or 0}`, "Reopen stronger while keeping your long-term café legacy.", "PRESTIGE", function() lifeAction("Life/Prestige") end)
	for _, franchise in f.franchises or {} do
		addListRow(
			scroll,
			`{franchise.icon} {franchise.name}`,
			franchise.owned and "Owned • contributes managed income" or "Expand your brand into a new themed location.",
			franchise.owned and nil or `${franchise.cost}`,
			franchise.owned and nil or function() lifeAction("Life/BuyFranchise", franchise.id) end
		)
	end

	for _, milestone in { 100, 1000, 10000 } do
		addListRow(
			scroll,
			`🎊 {milestone} Orders`,
			"Physical café transformation + celebration reward.",
			(latestState.completedOrders or 0) >= milestone and "CLAIM" or nil,
			(latestState.completedOrders or 0) >= milestone and function() lifeAction("Life/ClaimMilestone", milestone) end or nil
		)
	end
end

local function openStoriesLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Stories & Live Ops", "NPC storylines, competitions, holidays, weekly events, trending recipes, and city challenges.")

	local scroll = scrollingList()
	addListRow(scroll, `🔥 Trending: {f.trendingItem or "Latte"}`, `Daily challenge: {f.dailySpecial or "Perfect Latte Day"}`, nil, nil)
	addListRow(scroll, "🏆 Café Competition", `Best score: {f.competition.bestScore or 0}`, f.competition.entered and nil or "ENTER", f.competition.entered and nil or function() lifeAction("Life/EnterCompetition") end)

	for _, quest in (f.catalog and f.catalog.quests) or {} do
		local progress = f.quests[quest.id] or 0
		local complete = progress >= #quest.steps
		addListRow(
			scroll,
			`📚 {quest.name}  •  {quest.npc}`,
			complete and "Story complete!" or `{progress}/${#quest.steps} • {quest.steps[math.min(progress + 1, #quest.steps)]}`,
			complete and nil or "CONTINUE",
			complete and nil or function() lifeAction("Life/AdvanceQuest", quest.id) end,
			#quest.steps > 0 and progress / #quest.steps or 0
		)
	end

	addListRow(scroll, "🎃🎄🌸 Seasonal City", `Current season: {latestState.season or "Spring"} • weather: {latestState.weather or "Sunny"}`, nil, nil)
	addListRow(scroll, "🌍 World Events", "Catering bosses, festivals, celebrity visits, school fundraisers, weddings, and server challenges rotate through the city.", nil, nil)

	if latestState.liveOps then
		sectionLabel(scroll, "ROTATING CITY STOCK", COLORS.Gold)
		addListRow(scroll, `🛋 Showroom • {latestState.liveOps.weeklyTheme}`, table.concat(latestState.liveOps.showroom or {}, " • "), nil, nil)
		if latestState.liveOps.auction then
			addListRow(
				scroll,
				`💎 Auction • {latestState.liveOps.auction.name}`,
				`Current city price: ${latestState.liveOps.auction.price}`,
				"BUY",
				function() lifeAction("Life/BuyAuctionItem") end
			)
		end
		local challenge = latestState.liveOps.serverChallenge
		if challenge then
			addListRow(scroll, `🌐 {challenge.name}`, `{challenge.progress}/{challenge.target} server progress`, nil, nil, math.min(1, challenge.progress / challenge.target))
		end
		if latestState.liveOps.holiday then
			addListRow(scroll, `{latestState.liveOps.holiday.icon} {latestState.liveOps.holiday.name}`, "Limited seasonal city theme and collectibles.", nil, nil)
		end
	end
end

local function openMenuLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Menu Lab", "Discover recipes, set prices, and create signature drinks.")

	local scroll = scrollingList()

	local creator = Instance.new("Frame")
	creator.Size = UDim2.new(1, -8, 0, 150)
	creator.BackgroundColor3 = COLORS.RoseLight
	creator.BorderSizePixel = 0
	creator.Parent = scroll
	corner(creator, 20)
	stroke(creator, COLORS.Pink, 2, 0.12)

	local heading = textLabel(creator, "✨ SIGNATURE DRINK", UDim2.new(1, -28, 0, 30), UDim2.fromOffset(14, 12), 18, true)
	heading.TextColor3 = COLORS.Ink

	local nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(1, -180, 0, 40)
	nameBox.Position = UDim2.fromOffset(14, 52)
	nameBox.BackgroundColor3 = COLORS.White
	nameBox.BorderSizePixel = 0
	nameBox.PlaceholderText = "Name your drink"
	nameBox.Text = ""
	nameBox.TextColor3 = COLORS.Ink
	nameBox.Font = Enum.Font.GothamBold
	nameBox.TextSize = 15
	nameBox.ClearTextOnFocus = false
	nameBox.Parent = creator
	corner(nameBox, 12)

	local flavorIndex = 1
	local flavors = { "Vanilla", "Caramel", "Strawberry", "Chocolate", "Matcha" }
	local flavorButton = button(creator, "Vanilla", UDim2.fromOffset(145, 40), UDim2.new(1, -160, 0, 52), COLORS.Cream2)
	flavorButton.Activated:Connect(function()
		flavorIndex = flavorIndex % #flavors + 1
		flavorButton.Text = flavors[flavorIndex]
	end)

	local create = button(creator, "CREATE DRINK", UDim2.fromOffset(180, 40), UDim2.fromOffset(14, 102), COLORS.Pink)
	create.TextColor3 = COLORS.White
	create.Activated:Connect(function()
		lifeAction("Life/CreateDrink", {
			name = nameBox.Text ~= "" and nameBox.Text or `My {flavors[flavorIndex]} Latte`,
			base = "Latte",
			flavor = flavors[flavorIndex],
			topping = "Cream",
			price = 10,
		})
	end)

	for _, drink in f.customDrinks or {} do
		addListRow(scroll, `🥤 {drink.name}`, `{drink.base} • {drink.flavor} • {drink.topping} • ${drink.price}`, nil, nil)
	end

	sectionLabel(scroll, "MENU PRICING", COLORS.Green)
	for _, recipe in Recipes.List do
		local currentPrice = (f.menuPrices and f.menuPrices[recipe.id]) or recipe.price
		addListRow(
			scroll,
			`{recipe.category == "Bakery" and "🥐" or recipe.category == "Affogato" and "🍨" or "☕"} {recipe.displayName}`,
			`{recipe.rarity or "Common"} • current price ${currentPrice}`,
			"+ $1",
			function()
				lifeAction("Life/SetPrice", { recipeId = recipe.id, price = currentPrice + 1 })
			end
		)
	end
end

local photoModeActive = false
local photoCorrection: ColorCorrectionEffect? = nil

local function setPhotoMode(enabled: boolean)
	photoModeActive = enabled
	leftNav.Visible = not enabled
	rightNav.Visible = not enabled
	topBar.Visible = not enabled
	orderCard.Visible = not enabled
	trayCard.Visible = not enabled
	eventBanner.Visible = not enabled

	local camera = workspace.CurrentCamera
	if camera then
		TweenService:Create(camera, TweenInfo.new(0.25), { FieldOfView = enabled and 55 or 70 }):Play()
	end

	if enabled then
		photoCorrection = Instance.new("ColorCorrectionEffect")
		photoCorrection.Name = "AffogatoPhotoFilter"
		photoCorrection.Saturation = 0.08
		photoCorrection.Contrast = 0.04
		photoCorrection.TintColor = Color3.fromRGB(255, 240, 232)
		photoCorrection.Parent = game:GetService("Lighting")
		showToast("📸 Photo mode • press P to exit", true)
	elseif photoCorrection then
		photoCorrection:Destroy()
		photoCorrection = nil
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.P then
		setPhotoMode(not photoModeActive)
	end
end)

local function openMediaLife()
	if not latestState or not latestState.features then return end
	local f = latestState.features
	showModal("Style & Media", "Music, branding, packaging, uniforms, photos, and café presentation.")

	local scroll = scrollingList()

	addListRow(scroll, "📸 Photo Mode", "Hide the HUD, widen the camera, and apply a warm café filter.", "OPEN", function()
		hideModal(false)
		setPhotoMode(true)
	end)

	sectionLabel(scroll, "CAFÉ PLAYLIST", COLORS.Lilac)
	for _, playlist in (f.catalog and f.catalog.music) or {} do
		addListRow(
			scroll,
			`🎵 {playlist}`,
			f.music == playlist and "Playing now" or "Café ambience playlist",
			f.music == playlist and nil or "PLAY",
			f.music == playlist and nil or function() lifeAction("Life/SetMusic", playlist) end
		)
	end

	sectionLabel(scroll, "BRAND", COLORS.Pink)
	addListRow(scroll, `♡ {f.brand.cafeName ~= "" and f.brand.cafeName or "Your Café"}`, `Color: {f.brand.primary} • Logo: {f.brand.logo} • Cup: {f.brand.cupStyle}`, "PINK BRAND", function()
		lifeAction("Life/SetBrand", { cafeName = f.brand.cafeName ~= "" and f.brand.cafeName or `{player.DisplayName}'s Café`, primary = "Blush", logo = "♡", cupStyle = "Pastel", bagStyle = "Cream" })
	end)
	addListRow(scroll, "🌿 Sage Brand", "Switch your brand accents to a soft sage collection.", "USE", function()
		lifeAction("Life/SetBrand", { primary = "Sage", logo = "✿", cupStyle = "Sage", bagStyle = "Natural" })
	end)
end

openLife = function()
	if not latestState or not latestState.features then
		showToast("Your city profile is still loading.", false)
		return
	end

	showModal("Affogato City", "Your café is only one part of the world.")
	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 23
	grid.Parent = content

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(205, 88)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Parent = grid

	local pages = {
		{ "☕ LIFE OVERVIEW", openLifeOverview },
		{ "🏗 EXPANSIONS", openExpansionLife },
		{ "📈 BUSINESS", openBusinessLife },
		{ "👥 TEAM+", openStaffLife },
		{ "🎀 COLLECTIONS", openCollectionLife },
		{ "💞 SOCIAL", openSocialLife },
		{ "🌟 FOREVER CAFÉ", openEmpireLife },
		{ "📚 STORIES", openStoriesLife },
		{ "🥤 MENU LAB", openMenuLife },
		{ "📸 STYLE & MEDIA", openMediaLife },
	}

	for _, entry in pages do
		local b = button(grid, entry[1], UDim2.fromOffset(205, 88), nil, COLORS.Cream2)
		b.TextSize = 15
		b.TextWrapped = true
		b.ZIndex = 24
		local callback = entry[2]
		if type(callback) == "function" then
			table.insert(connections, b.Activated:Connect(callback))
		else
			warn(`UI button "{entry[1]}" has no callback`)
			b.Active = false
			b.AutoButtonColor = false
		end
	end
end

-- =========================
-- NAV WIRING
-- =========================

dailyBtn.Activated:Connect(openDaily)
questsBtn.Activated:Connect(openChallenges)
codesBtn.Activated:Connect(openCodes)
eventsBtn.Activated:Connect(openEvents)
shopBtn.Activated:Connect(openShop)
upgradesBtn.Activated:Connect(openUpgrades)
staffBtn.Activated:Connect(openStaff)
buildBtn.Activated:Connect(openBuild)
inventoryBtn.Activated:Connect(openInventory)
lifeBtn.Activated:Connect(openLife)
phoneBtn.Activated:Connect(openManagement)

cashChip.Activated:Connect(openShop)
levelChip.Activated:Connect(openUpgrades)
repChip.Activated:Connect(openEmpire)
dayChip.Activated:Connect(openEvents)

-- =========================
-- WORLD PROMPTS + BUILD INPUT
-- =========================

local function connectPrompt(prompt: ProximityPrompt)
	if prompt:GetAttribute("AffogatoConnected") then return end
	prompt:SetAttribute("AffogatoConnected", true)

	prompt.Triggered:Connect(function()
		local ownerUserId = prompt:GetAttribute("OwnerUserId")
		if ownerUserId and ownerUserId ~= player.UserId then
			showToast("This station belongs to another player's café.", false)
			return
		end

		local openPanel = prompt:GetAttribute("OpenPanel")
		if openPanel == "Inventory" then
			openInventory()
			return
		elseif openPanel == "Suppliers" then
			openSuppliers()
			return
		elseif openPanel == "Shop" then
			openShop()
			return
		elseif openPanel == "Build" then
			openBuild()
			return
		elseif openPanel == "Daily" then
			openDaily()
			return
		elseif openPanel == "Events" then
			openEvents()
			return
		elseif openPanel == "Codes" then
			openCodes()
			return
		elseif openPanel == "Empire" then
			openEmpire()
			return
		elseif openPanel == "Life" then
			openLife()
			return
		end

		local lifePromptAction = prompt:GetAttribute("LifeAction")
		if lifePromptAction then
			local rawPayload = prompt:GetAttribute("LifePayload")
			actionRemote:InvokeServer(tostring(lifePromptAction), rawPayload)
			return
		end

		local customerOrderId = prompt:GetAttribute("CustomerOrderId")
		if customerOrderId then
			if ownerUserId ~= player.UserId then
				showToast("This customer belongs to another player's café.", false)
				return
			end
			actionRemote:InvokeServer("TakeOrder", customerOrderId)
			return
		end

		local serveOrderId = prompt:GetAttribute("ServeOrderId")
		if serveOrderId then
			actionRemote:InvokeServer("Serve", serveOrderId)
			return
		end

		local placementId = prompt:GetAttribute("BuildPlacementId")
		if placementId and ownerUserId == player.UserId then
			actionRemote:InvokeServer("EditFurniture", {
				edit = "Rotate",
				placementId = placementId,
			})
			return
		end

		local stationPart = prompt.Parent
		local station = stationPart and stationPart:GetAttribute("Station")
		if station == "Serve" then
			actionRemote:InvokeServer("Serve")
		elseif station == "Management" then
			openManagement()
		elseif station then
			openStation(station)
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Escape then
		if placementItem or movingPlacement then
			placementItem = nil
			movingPlacement = nil
			showToast("Build mode cancelled.", false)
			return
		end
		if modal.Visible then
			hideModal(true)
			return
		end
	end

	if processed or (not placementItem and not movingPlacement) then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch
	then
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then return end

	local position = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(position.X, position.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if player.Character then
		params.FilterDescendantsInstances = { player.Character }
	end

	local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if not result then return end

	local payload: any = {
		x = result.Position.X,
		z = result.Position.Z,
	}

	if placementItem then
		payload.itemId = placementItem
		actionRemote:InvokeServer("PlaceFurniture", payload)
		placementItem = nil
	else
		payload.edit = "Move"
		payload.placementId = movingPlacement
		actionRemote:InvokeServer("EditFurniture", payload)
		movingPlacement = nil
	end
end)

for _, descendant in workspace:GetDescendants() do
	if descendant:IsA("ProximityPrompt") then
		connectPrompt(descendant)
	end
end

workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") then
		connectPrompt(descendant)
	end
end)

-- =========================
-- STATE RENDERING
-- =========================

local cinematicPlayed = false
local lastMilestoneOrders = 0
local lastMusicKey = ""

local function playOpeningCinematic()
	if cinematicPlayed then return end
	cinematicPlayed = true
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then return end

	local originalType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	local shots = {
		CFrame.new(Vector3.new(0, 85, 115), Vector3.new(0, 5, 0)),
		CFrame.new(Vector3.new(-120, 45, 20), Vector3.new(0, 8, 0)),
		CFrame.new(Vector3.new(90, 28, -55), Vector3.new(0, 7, 0)),
	}
	task.spawn(function()
		for _, shot in shots do
			TweenService:Create(camera, TweenInfo.new(1.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = shot }):Play()
			task.wait(1.35)
		end
		camera.CameraType = originalType
		actionRemote:InvokeServer("Life/AdvanceTutorial")
		showToast("☕ Welcome to Affogato City!", true)
	end)
end

local function milestoneBurst(text: string)
	local burst = textLabel(gui, text, UDim2.fromOffset(430, 78), UDim2.new(0.5, -215, 0.35, 0), 28, true)
	burst.BackgroundTransparency = 0.05
	burst.BackgroundColor3 = COLORS.RoseLight
	burst.TextColor3 = COLORS.Ink
	burst.TextXAlignment = Enum.TextXAlignment.Center
	burst.TextYAlignment = Enum.TextYAlignment.Center
	burst.ZIndex = 100
	corner(burst, 24)
	stroke(burst, COLORS.Gold, 2, 0.05)
	burst.Size = UDim2.fromOffset(320, 58)
	TweenService:Create(burst, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(430, 78) }):Play()
	task.delay(2.4, function()
		TweenService:Create(burst, TweenInfo.new(0.25), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.delay(0.3, function() if burst.Parent then burst:Destroy() end end)
	end)
end

local function renderState(state)
	latestState = state
	interactionLevel = state.interactionLevel or 0
	local attention = state.dailyClaimable == true or state.event ~= nil
	for _, challenge in state.challenges or {} do
		if not challenge.claimed and challenge.progress >= challenge.target then attention = true break end
	end
	for _, item in state.inventory or {} do
		if item.amount <= 5 then attention = true break end
	end
	phoneBadge.Visible = attention
	local musicKey = `{state.settings and state.settings.music ~= false}:{state.event and state.event.id or "Cafe"}`
	if musicKey ~= lastMusicKey then
		lastMusicKey = musicKey
		local playlist = state.event and (SoundConfig.Playlists[state.event.id] and state.event.id) or "Cafe"
		startMusicPlaylist(playlist, not state.settings or state.settings.music ~= false)
	end

	cashChip.Text = `💵 ${state.cash}`
	local xpNow, xpNeeded, xpAlpha = xpProgress(state.xp, state.level)
	levelChip.Text = `⭐ Lv. {state.level}  •  {xpNow}/{xpNeeded}`
	xpBarFill.Size = UDim2.fromScale(xpAlpha, 1)
	dayChip.Text = `☕ D{state.day} • {state.period}`
	repChip.Text = `★ {string.format("%.2f", state.reputation)}`

	if state.event then
		eventBanner.Visible = true
		eventIcon.Text = state.event.icon or "✨"
		local minutes = math.floor(state.event.endsIn / 60)
		local seconds = state.event.endsIn % 60
		eventText.Text = `{string.upper(state.event.name)}  •  {minutes}:{string.format("%02d", seconds)}\n{state.event.description}`
	else
		eventBanner.Visible = false
	end

	local first = state.orders[1]
	local hiredStaff = {}
	for _, employee in state.staff or {} do if employee.hired then table.insert(hiredStaff, employee) end end
	orderCard.Visible = first ~= nil or #hiredStaff > 0
	ordersTab.BackgroundColor3 = workTab == "Orders" and COLORS.Pink or COLORS.Cream2
	staffTab.BackgroundColor3 = workTab == "Staff" and COLORS.Pink or COLORS.Cream2
	if workTab == "Staff" then
		local lines = {}
		for _, employee in hiredStaff do
			table.insert(lines, `<b>{employee.name}</b> • {employee.role}\n{employee.activity or "Waiting for Task"}  ⚡ {employee.energy or 100}%`)
		end
		orderBody.Text = #lines > 0 and table.concat(lines, "\n\n") or "No staff hired yet."
	elseif first then
		local lines = {
			`<b>TABLE {first.tableNumber or "—"}  •  {first.customerName or first.customerType}</b>\n<font color="#9A756D">Ticket #{first.id} • {first.groupType or first.customerType} • {first.personality or "Guest"}</font>`,
			`☺ {first.happiness}%`,
			`{first.state or "WaitingForFood"}`,
			"",
		}
		for _, item in first.items do
			table.insert(lines, `• {item}`)
		end
		if #state.orders > 1 then
			table.insert(lines, "")
			table.insert(lines, `<font color="#9C8176">+{#state.orders - 1} accepted ticket(s)</font>`)
		end
		orderBody.Text = table.concat(lines, "\n")
	else
		orderBody.Text = "Customers will show Ready to Order. Use TAKE ORDER when you choose."
	end

	local capacity = 4 + (state.upgrades and (function()
		for _, upgrade in state.upgrades do
			if upgrade.id == "Carry" then return upgrade.level end
		end
		return 0
	end)() or 0)
	trayCard.Text = `🍽 Tray {#state.held}/{capacity}`
	trayCard.BackgroundColor3 = #state.held > 0 and COLORS.Cream2 or COLORS.Cream

	-- Refresh an open page without forcibly closing the player's current modal.
	if state.features and (state.features.tutorialStep or 0) == 1 and not cinematicPlayed then
		task.defer(playOpeningCinematic)
	end

	local completed = state.completedOrders or 0
	for _, milestone in { 100, 1000, 10000 } do
		if completed >= milestone and lastMilestoneOrders < milestone then
			task.defer(milestoneBurst, `🎊 {milestone} ORDERS!  CAFÉ MILESTONE 🎊`)
		end
	end
	lastMilestoneOrders = completed
end

stateRemote.OnClientEvent:Connect(renderState)
notifyRemote.OnClientEvent:Connect(showToast)

local ok, initial = actionRemote:InvokeServer("GetState")
if ok and initial then
	renderState(initial)
end
