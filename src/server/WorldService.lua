--!strict

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meta = require(ReplicatedStorage.Affogato.Meta)
local Economy = require(ReplicatedStorage.Affogato.Economy)

local WorldService = {}

local CREAM = Color3.fromRGB(255, 245, 232)
local BLUSH = Color3.fromRGB(241, 199, 207)
local ROSE = Color3.fromRGB(215, 137, 154)
local COCOA = Color3.fromRGB(91, 61, 49)
local WOOD = Color3.fromRGB(153, 105, 73)
local DARK_WOOD = Color3.fromRGB(87, 56, 43)
local SAGE = Color3.fromRGB(123, 157, 120)
local GOLD = Color3.fromRGB(214, 178, 103)
local WHITE = Color3.fromRGB(255, 252, 248)
local GLASS = Color3.fromRGB(214, 234, 238)
local METAL = Color3.fromRGB(164, 166, 170)
local ROAD = Color3.fromRGB(70, 70, 76)
local SIDEWALK = Color3.fromRGB(185, 184, 180)
local GRASS = Color3.fromRGB(126, 160, 113)

local addPartyHat: ((Model) -> ())? = nil

local lotAssignments: { [Player]: Model } = {}
local lotOwners: { [Model]: Player } = {}

local function part(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CFrame = cf
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function cylinder(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = part(parent, name, cf, size, color, material)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	return p
end

local function surfaceText(adornee: BasePart, text: string, face: Enum.NormalId?, color: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 38
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color or COCOA
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.Parent = gui
end

local function billboard(root: BasePart, text: string, offset: Vector3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(190, 50)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = true
	gui.MaxDistance = 45
	gui.LightInfluence = 0.15
	gui.Parent = root

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = CREAM
	label.BackgroundTransparency = 0.06
	label.TextColor3 = COCOA
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui

	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 12)
	return label
end

local function addPrompt(root: BasePart, station: string, ownerUserId: number)
	root:SetAttribute("Station", station)
	root:SetAttribute("OwnerUserId", ownerUserId)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = station == "Serve" and "Serve next order"
		or station == "Management" and "Manage café"
		or "Prepare item"
	prompt.ObjectText = station .. " Station"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt:SetAttribute("OwnerUserId", ownerUserId)
	prompt.Parent = root
end

local function lotRoot(player: Player): CFrame?
	local lot = lotAssignments[player]
	if not lot then return nil end
	local anchor = lot:FindFirstChild("Anchor")
	return anchor and anchor:IsA("BasePart") and anchor.CFrame or nil
end

function WorldService.LocalToWorld(player: Player, x: number, y: number, z: number): Vector3
	local root = lotRoot(player) or CFrame.new()
	return (root * CFrame.new(x, y, z)).Position
end

function WorldService.WorldToLocal(player: Player, x: number, z: number): (number, number)
	local root = lotRoot(player) or CFrame.new()
	local localPoint = root:PointToObjectSpace(Vector3.new(x, root.Position.Y, z))
	return localPoint.X, localPoint.Z
end

local function worldCF(player: Player, x: number, y: number, z: number, yaw: number?): CFrame
	local root = lotRoot(player) or CFrame.new()
	return root * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

local function setLighting()
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.Ambient = Color3.fromRGB(150, 139, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 165, 155)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.45

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = 0.18
	atmosphere.Color = Color3.fromRGB(255, 239, 226)
	atmosphere.Decay = Color3.fromRGB(196, 174, 165)
end


local function buildCutePlant(parent: Instance, cf: CFrame, flowerColor: Color3?, scale: number?)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = "CutePlant"
	model.Parent = parent

	local pot = cylinder(
		model,
		"Pot",
		cf * CFrame.new(0, 0.75 * s, 0),
		Vector3.new(1.5 * s, 1.7 * s, 1.7 * s),
		Color3.fromRGB(247, 235, 222),
		Enum.Material.SmoothPlastic
	)
	part(model, "PotBand", cf * CFrame.new(0, 1.25 * s, 0), Vector3.new(1.9 * s, 0.28 * s, 1.9 * s), BLUSH, Enum.Material.SmoothPlastic)

	for i = 1, 5 do
		local angle = i / 5 * math.pi * 2
		local stem = part(
			model,
			"Stem",
			cf * CFrame.new(math.cos(angle) * 0.28 * s, 2.0 * s, math.sin(angle) * 0.28 * s)
				* CFrame.Angles(math.rad(math.cos(angle) * 8), 0, math.rad(math.sin(angle) * -8)),
			Vector3.new(0.14 * s, 2.15 * s, 0.14 * s),
			Color3.fromRGB(78, 121, 75),
			Enum.Material.SmoothPlastic
		)
		stem.CanCollide = false

		local leaf = part(
			model,
			"Leaf",
			cf * CFrame.new(math.cos(angle) * 0.7 * s, 2.55 * s, math.sin(angle) * 0.7 * s),
			Vector3.new(1.15 * s, 0.42 * s, 1.65 * s),
			i % 2 == 0 and Color3.fromRGB(105, 154, 101) or Color3.fromRGB(128, 176, 117),
			Enum.Material.SmoothPlastic
		)
		leaf.Shape = Enum.PartType.Ball
		leaf.CanCollide = false

		if flowerColor and i <= 3 then
			local flower = part(
				model,
				"Flower",
				cf * CFrame.new(math.cos(angle) * 0.72 * s, 3.35 * s, math.sin(angle) * 0.72 * s),
				Vector3.new(0.72 * s, 0.72 * s, 0.72 * s),
				flowerColor,
				Enum.Material.SmoothPlastic
			)
			flower.Shape = Enum.PartType.Ball
			flower.CanCollide = false
		end
	end

	return model
end

local function buildTree(parent: Instance, position: Vector3)
	local tree = Instance.new("Model")
	tree.Name = "CityTree"
	tree.Parent = parent

	cylinder(tree, "Trunk", CFrame.new(position + Vector3.new(0, 3.4, 0)), Vector3.new(6.8, 1.05, 1.05), Color3.fromRGB(137, 92, 64), Enum.Material.Wood)
	for _, branch in {
		{ Vector3.new(0, 7.4, 0), 4.5 },
		{ Vector3.new(2.3, 6.9, 0), 3.6 },
		{ Vector3.new(-2.3, 6.9, 0), 3.6 },
		{ Vector3.new(0, 6.9, 2.2), 3.6 },
		{ Vector3.new(0, 6.9, -2.2), 3.6 },
		{ Vector3.new(1.5, 8.7, 1.1), 3.0 },
	} do
		local leaf = part(tree, "Canopy", CFrame.new(position + branch[1]), Vector3.new(branch[2], branch[2], branch[2]), Color3.fromRGB(118, 160, 111), Enum.Material.Grass)
		leaf.Shape = Enum.PartType.Ball
	end

	-- Some city trees get tiny pastel blossoms.
	if math.floor(math.abs(position.X + position.Z)) % 3 == 0 then
		for i = 1, 7 do
			local angle = i / 7 * math.pi * 2
			local bloom = part(
				tree,
				"Blossom",
				CFrame.new(position + Vector3.new(math.cos(angle) * 2.5, 8.2 + (i % 2) * 0.6, math.sin(angle) * 2.5)),
				Vector3.new(0.75, 0.75, 0.75),
				i % 2 == 0 and BLUSH or Color3.fromRGB(248, 218, 158),
				Enum.Material.SmoothPlastic
			)
			bloom.Shape = Enum.PartType.Ball
			bloom.CanCollide = false
		end
	end

	-- Circular flower bed prevents the tree from looking dropped on flat grass.
	local bed = cylinder(tree, "TreeBed", CFrame.new(position + Vector3.new(0, 0.25, 0)), Vector3.new(0.45, 6.5, 6.5), Color3.fromRGB(217, 200, 183), Enum.Material.Cobblestone)
	bed.CanCollide = false
end

local function buildBench(parent: Instance, cf: CFrame)
	part(parent, "BenchSeat", cf * CFrame.new(0, 1.5, 0), Vector3.new(6, 0.35, 2), WOOD, Enum.Material.Wood)
	part(parent, "BenchBack", cf * CFrame.new(0, 2.8, 0.8), Vector3.new(6, 2.4, 0.3), WOOD, Enum.Material.Wood)
	for _, x in { -2.2, 2.2 } do
		part(parent, "BenchLeg", cf * CFrame.new(x, 0.7, 0), Vector3.new(0.3, 1.4, 1.5), DARK_WOOD, Enum.Material.Metal)
	end
end

local function buildLamp(parent: Instance, position: Vector3)
	part(parent, "LampPost", CFrame.new(position + Vector3.new(0, 5, 0)), Vector3.new(0.35, 10, 0.35), DARK_WOOD, Enum.Material.Metal)
	local head = part(parent, "LampHead", CFrame.new(position + Vector3.new(0, 10.4, 0)), Vector3.new(2, 1.2, 2), Color3.fromRGB(55, 55, 60), Enum.Material.Metal)
	local light = Instance.new("PointLight")
	light.Brightness = 1.2
	light.Range = 22
	light.Color = Color3.fromRGB(255, 226, 178)
	light.Shadows = true
	light.Parent = head
end

local function buildMarket(parent: Instance, center: Vector3)
	local market = Instance.new("Model")
	market.Name = "PastelMarket"
	market.Parent = parent

	part(market, "Floor", CFrame.new(center + Vector3.new(0, 0.6, 0)), Vector3.new(54, 1.2, 38), Color3.fromRGB(232, 222, 208), Enum.Material.WoodPlanks)
	part(market, "BackWall", CFrame.new(center + Vector3.new(0, 9, 18.5)), Vector3.new(54, 18, 1), CREAM, Enum.Material.Plaster)
	part(market, "LeftWall", CFrame.new(center + Vector3.new(-26.5, 9, 0)), Vector3.new(1, 18, 38), CREAM, Enum.Material.Plaster)
	part(market, "RightWall", CFrame.new(center + Vector3.new(26.5, 9, 0)), Vector3.new(1, 18, 38), CREAM, Enum.Material.Plaster)
	part(market, "Roof", CFrame.new(center + Vector3.new(0, 18, 0)), Vector3.new(54, 1, 38), BLUSH, Enum.Material.SmoothPlastic)

	local sign = part(market, "Sign", CFrame.new(center + Vector3.new(0, 12.4, -19.2)), Vector3.new(29, 4.2, 0.5), ROSE, Enum.Material.Wood)
	surfaceText(sign, "MIRA'S MARKET\nSUPPLIES • FLOWERS", Enum.NormalId.Front, WHITE)

	-- Front awning / candy stripes.
	part(market, "Awning", CFrame.new(center + Vector3.new(0, 10.6, -17.2)) * CFrame.Angles(math.rad(-10), 0, 0), Vector3.new(42, 0.55, 6.2), Color3.fromRGB(246, 204, 218), Enum.Material.Fabric)
	for x = -18, 18, 6 do
		part(market, "AwningStripe", CFrame.new(center + Vector3.new(x, 10.55, -17.15)) * CFrame.Angles(math.rad(-10), 0, 0), Vector3.new(2.5, 0.6, 5.8), x % 12 == 0 and CREAM or ROSE, Enum.Material.Fabric)
	end

	-- Cute floral displays.
	for row = -1, 1 do
		for col = -2, 2 do
			local planter = part(
				market,
				"Planter",
				CFrame.new(center + Vector3.new(col * 8, 1.8, row * 7)),
				Vector3.new(5.5, 2.2, 3.4),
				row % 2 == 0 and Color3.fromRGB(209, 228, 202) or Color3.fromRGB(221, 215, 196),
				Enum.Material.WoodPlanks
			)
			for itemIndex = -1, 1 do
				local stem = part(
					market,
					"Stem",
					CFrame.new(center + Vector3.new(col * 8 + itemIndex * 1.5, 3.2, row * 7)),
					Vector3.new(0.18, 1.2, 0.18),
					Color3.fromRGB(80, 120, 72),
					Enum.Material.SmoothPlastic
				)
				local bloom = part(
					market,
					"Bloom",
					CFrame.new(center + Vector3.new(col * 8 + itemIndex * 1.5, 4.0, row * 7)),
					Vector3.new(0.95, 0.95, 0.95),
					(itemIndex == 0 and BLUSH) or SAGE,
					Enum.Material.SmoothPlastic
				)
				bloom.Shape = Enum.PartType.Ball
			end
		end
	end

	-- Side dessert stands to make the market feel useful and cute.
	for _, x in { -16, 0, 16 } do
		local stand = part(market, "DessertStand", CFrame.new(center + Vector3.new(x, 2, 12.4)), Vector3.new(8, 4, 3.6), Color3.fromRGB(207, 154, 118), Enum.Material.WoodPlanks)
		local top = part(market, "StandTop", stand.CFrame * CFrame.new(0, 2.2, 0), Vector3.new(8.4, 0.35, 4), CREAM, Enum.Material.Marble)
		for i = -2, 2 do
			local sweet = part(market, "Sweet", top.CFrame * CFrame.new(i * 1.3, 0.52, 0), Vector3.new(0.9, 0.9, 0.9), i % 2 == 0 and BLUSH or SAGE, Enum.Material.SmoothPlastic)
			sweet.Shape = Enum.PartType.Ball
		end
	end

	-- Vendor silhouette + interaction prompt.
	local vendor = Instance.new("Model")
	vendor.Name = "MarketVendor"
	vendor.Parent = market
	local root = part(vendor, "HumanoidRootPart", CFrame.new(center + Vector3.new(0, 3.1, 14)), Vector3.new(2, 3, 1.5), COCOA)
	vendor.PrimaryPart = root
	local head = part(vendor, "Head", CFrame.new(center + Vector3.new(0, 5.3, 14)), Vector3.new(1.7, 1.7, 1.7), Color3.fromRGB(232, 200, 180))
	head.Shape = Enum.PartType.Ball
	local apron = part(vendor, "Apron", CFrame.new(center + Vector3.new(0, 3.8, 14)), Vector3.new(2.2, 2.2, 1.2), Color3.fromRGB(239, 197, 209))
	local hat = part(vendor, "Hat", CFrame.new(center + Vector3.new(0, 6.15, 14)), Vector3.new(1.9, 0.55, 1.9), SAGE)
	hat.Shape = Enum.PartType.Cylinder

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Shop Ingredients"
	prompt.ObjectText = "Mira • Supplier"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenPanel", "Suppliers")
	prompt.Parent = root

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 48)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 40
	gui.Parent = root

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = CREAM
	label.BackgroundTransparency = 0.08
	label.BorderSizePixel = 0
	label.TextColor3 = COCOA
	label.Text = "Mira\nMarket Vendor"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, 12)
	uiCorner.Parent = label

	-- Balloons and hanging bulbs for extra cuteness.
	for _, pos in {
		Vector3.new(-22, 6, -15), Vector3.new(-19.5, 7.4, -14.2),
		Vector3.new(22, 6, -15), Vector3.new(19.5, 7.4, -14.2),
	} do
		local balloon = part(market, "Balloon", CFrame.new(center + pos), Vector3.new(1.5, 1.8, 1.5), (pos.X < 0 and BLUSH) or SAGE, Enum.Material.SmoothPlastic)
		balloon.Shape = Enum.PartType.Ball
		part(market, "String", balloon.CFrame * CFrame.new(0, -1.4, 0), Vector3.new(0.06, 1.8, 0.06), Color3.fromRGB(150, 140, 130), Enum.Material.SmoothPlastic)
	end

	for x = -20, 20, 5 do
		local bulb = part(market, "Bulb", CFrame.new(center + Vector3.new(x, 13, -16)), Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(255, 226, 178), Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
	end
end


local function buildPhotoSpot(parent: Instance, center: Vector3, titleText: string)
	local model = Instance.new("Model")
	model.Name = "PhotoSpot"
	model.Parent = parent

	part(model, "Platform", CFrame.new(center + Vector3.new(0, 0.45, 0)), Vector3.new(28, 0.9, 14), Color3.fromRGB(238, 224, 211), Enum.Material.Marble)
	for _, x in { -12, 12 } do
		part(model, "ArchPost", CFrame.new(center + Vector3.new(x, 6.4, 2)), Vector3.new(1.6, 12.8, 1.6), CREAM, Enum.Material.Marble)
	end
	part(model, "ArchTop", CFrame.new(center + Vector3.new(0, 12.3, 2)), Vector3.new(25.5, 1.8, 1.8), ROSE, Enum.Material.Marble)

	local sign = part(model, "PhotoSign", CFrame.new(center + Vector3.new(0, 9.5, 1.05)), Vector3.new(17, 3.2, 0.35), COCOA, Enum.Material.Wood)
	surfaceText(sign, titleText, Enum.NormalId.Front, CREAM)

	-- Heart made from bubbly parts.
	for _, offset in {
		Vector3.new(-2.1, 6.7, 1), Vector3.new(2.1, 6.7, 1),
		Vector3.new(-3.8, 4.8, 1), Vector3.new(3.8, 4.8, 1),
		Vector3.new(-2.4, 2.8, 1), Vector3.new(2.4, 2.8, 1),
		Vector3.new(0, 1.1, 1),
	} do
		local heart = part(model, "HeartBloom", CFrame.new(center + offset), Vector3.new(2.2, 2.2, 0.65), BLUSH, Enum.Material.SmoothPlastic)
		heart.Shape = Enum.PartType.Ball
	end

	for x = -10, 10, 4 do
		local bulb = part(model, "PhotoBulb", CFrame.new(center + Vector3.new(x, 12.2, 0.8)), Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(255, 225, 162), Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
	end
end

local function buildFlowerCart(parent: Instance, center: Vector3)
	local cart = Instance.new("Model")
	cart.Name = "FlowerCart"
	cart.Parent = parent

	part(cart, "Cart", CFrame.new(center + Vector3.new(0, 2.4, 0)), Vector3.new(9, 3.8, 4.5), Color3.fromRGB(191, 139, 101), Enum.Material.WoodPlanks)
	part(cart, "Canopy", CFrame.new(center + Vector3.new(0, 7.3, 0)), Vector3.new(11, 0.5, 5.5), BLUSH, Enum.Material.Fabric)
	for _, x in { -3.5, 3.5 } do
		cylinder(cart, "Wheel", CFrame.new(center + Vector3.new(x, 1.1, -2.25)), Vector3.new(0.45, 2.7, 2.7), COCOA, Enum.Material.Wood)
	end
	for row = -1, 1 do
		for col = -2, 2 do
			local bloom = part(cart, "Flower", CFrame.new(center + Vector3.new(col * 1.35, 4.7, row * 0.9)), Vector3.new(1.05, 1.05, 1.05), (col + row) % 2 == 0 and BLUSH or SAGE, Enum.Material.SmoothPlastic)
			bloom.Shape = Enum.PartType.Ball
		end
	end
end

local function buildBobaLandmark(parent: Instance, center: Vector3)
	local landmark = Instance.new("Model")
	landmark.Name = "GiantAffogatoCup"
	landmark.Parent = parent

	cylinder(landmark, "Cup", CFrame.new(center + Vector3.new(0, 6, 0)), Vector3.new(10, 8.5, 8.5), CREAM, Enum.Material.SmoothPlastic)
	cylinder(landmark, "Coffee", CFrame.new(center + Vector3.new(0, 11, 0)), Vector3.new(0.45, 7.2, 7.2), Color3.fromRGB(103, 64, 44), Enum.Material.SmoothPlastic)
	local scoop = part(landmark, "Scoop", CFrame.new(center + Vector3.new(0, 13.2, 0)), Vector3.new(6.2, 6.2, 6.2), Color3.fromRGB(245, 220, 183), Enum.Material.SmoothPlastic)
	scoop.Shape = Enum.PartType.Ball
	part(landmark, "Spoon", CFrame.new(center + Vector3.new(3.4, 16, 0)) * CFrame.Angles(0, 0, math.rad(-24)), Vector3.new(0.7, 10, 0.7), GOLD, Enum.Material.Metal)
end

local function buildLeaderboardPlaza(parent: Instance)
	local plaza = Instance.new("Model")
	plaza.Name = "LeaderboardPlaza"
	plaza.Parent = parent

	-- Raised social stage.
	part(plaza, "Podium", CFrame.new(0, 0.9, 2), Vector3.new(92, 1.8, 60), Color3.fromRGB(235, 225, 214), Enum.Material.Marble)
	part(plaza, "StageInset", CFrame.new(0, 1.85, 10), Vector3.new(74, 0.18, 32), Color3.fromRGB(220, 203, 185), Enum.Material.WoodPlanks)

	-- Grand rose/gold leaderboard pavilion.
	for _, x in { -40, 40 } do
		part(plaza, "PavilionColumn", CFrame.new(x, 10.5, 24), Vector3.new(3.2, 19, 3.2), CREAM, Enum.Material.Marble)
		local cap = part(plaza, "PavilionCap", CFrame.new(x, 20, 24), Vector3.new(5, 1.5, 5), GOLD, Enum.Material.Metal)
		local light = Instance.new("PointLight")
		light.Brightness = 0.9
		light.Range = 17
		light.Color = Color3.fromRGB(255, 221, 164)
		light.Parent = cap
	end
	part(plaza, "PavilionBeam", CFrame.new(0, 20.2, 24), Vector3.new(83, 2.6, 3), ROSE, Enum.Material.Marble)

	local header = part(plaza, "LeaderboardHeader", CFrame.new(0, 17.3, 23.1), Vector3.new(37, 4.6, 0.6), COCOA, Enum.Material.Wood)
	surfaceText(header, "★ AFFOGATO CITY ★\nCAFÉ HALL OF FAME", Enum.NormalId.Front, CREAM)

	local boardColors = {
		Color3.fromRGB(92, 72, 65),
		Color3.fromRGB(84, 76, 88),
		Color3.fromRGB(77, 89, 78),
	}
	for index, title in { "TOP CASH", "TOP LEVEL", "TOP REPUTATION" } do
		local x = (index - 2) * 23
		-- Decorative backing / trim.
		part(plaza, `{title}_Back`, CFrame.new(x, 8.3, 22.65), Vector3.new(20.4, 12.8, 0.9), index == 2 and BLUSH or CREAM, Enum.Material.Marble)
		local board = part(plaza, title, CFrame.new(x, 8.3, 22.15), Vector3.new(18.5, 11.3, 0.45), boardColors[index], Enum.Material.Wood)
		board:SetAttribute("LeaderboardType", title)
		surfaceText(board, title .. "\n\n1. ---\n2. ---\n3. ---\n4. ---\n5. ---", Enum.NormalId.Front, CREAM)

		for starIndex = -1, 1 do
			local star = part(plaza, "BoardStar", CFrame.new(x + starIndex * 3.2, 14.3, 21.85), Vector3.new(0.7, 0.7, 0.22), GOLD, Enum.Material.Neon)
			star.Shape = Enum.PartType.Ball
		end
	end

	-- 1/2/3 winner podiums become a photo/social target even before boards fill.
	local podiumInfo = {
		{ x = 0, h = 4.2, n = "1", color = GOLD },
		{ x = -7, h = 3.0, n = "2", color = Color3.fromRGB(188, 193, 199) },
		{ x = 7, h = 2.3, n = "3", color = Color3.fromRGB(185, 128, 84) },
	}
	for _, info in podiumInfo do
		local podium = part(plaza, `Winner_{info.n}`, CFrame.new(info.x, 2 + info.h / 2, -7), Vector3.new(6, info.h, 6), info.color, Enum.Material.Metal)
		surfaceText(podium, info.n, Enum.NormalId.Front, WHITE)
	end

	-- Trophy statue.
	local trophyStem = cylinder(plaza, "TrophyStem", CFrame.new(0, 5.2, -18), Vector3.new(5.8, 1.1, 1.1), GOLD, Enum.Material.Metal)
	local trophyCup = part(plaza, "TrophyCup", CFrame.new(0, 8.2, -18), Vector3.new(4.4, 3.6, 2.4), GOLD, Enum.Material.Metal)
	trophyCup.Shape = Enum.PartType.Ball
	part(plaza, "TrophyBase", CFrame.new(0, 2.2, -18), Vector3.new(7.2, 1.2, 5.4), COCOA, Enum.Material.Marble)

	-- Social seating.
	for _, data in {
		{ CFrame.new(-36, 0, -20), 18 },
		{ CFrame.new(36, 0, -20), -18 },
		{ CFrame.new(-36, 0, 8), 0 },
		{ CFrame.new(36, 0, 8), 180 },
	} do
		buildBench(plaza, data[1] * CFrame.Angles(0, math.rad(data[2]), 0))
	end
end

local function buildWorldHub(world: Folder)
	-- Large grass map with roads and a true center plaza.
	part(world, "WorldFloor", CFrame.new(0, -1.2, 0), Vector3.new(1240, 2.4, 1240), GRASS, Enum.Material.Grass)

	-- Main roads.
	part(world, "MainRoadNS", CFrame.new(0, 0.02, 0), Vector3.new(46, 0.3, 1240), ROAD, Enum.Material.Pavement)
	part(world, "MainRoadEW", CFrame.new(0, 0.03, 0), Vector3.new(1240, 0.3, 46), ROAD, Enum.Material.Pavement)

	-- Road markings: visible lane centers make traffic placement immediately readable.
	for x = -600, 600, 18 do
		local stripe = part(
			world, "MainRoadCenterLineEW",
			CFrame.new(x, 0.205, 0),
			Vector3.new(9, 0.035, 0.32),
			Color3.fromRGB(245, 220, 143),
			Enum.Material.SmoothPlastic
		)
		stripe.CanCollide = false
	end
	for z = -600, 600, 18 do
		local stripe = part(
			world, "MainRoadCenterLineNS",
			CFrame.new(0, 0.205, z),
			Vector3.new(0.32, 0.035, 9),
			Color3.fromRGB(245, 220, 143),
			Enum.Material.SmoothPlastic
		)
		stripe.CanCollide = false
	end

	-- Outer boulevard center markings.
	for x = -500, 500, 20 do
		for _, z in { -430, 430 } do
			local stripe = part(
				world, "OuterRoadCenterLineEW",
				CFrame.new(x, 0.205, z),
				Vector3.new(10, 0.035, 0.28),
				Color3.fromRGB(245, 220, 143),
				Enum.Material.SmoothPlastic
			)
			stripe.CanCollide = false
		end
	end
	for z = -410, 410, 20 do
		for _, x in { -470, 470 } do
			local stripe = part(
				world, "OuterRoadCenterLineNS",
				CFrame.new(x, 0.205, z),
				Vector3.new(0.28, 0.035, 10),
				Color3.fromRGB(245, 220, 143),
				Enum.Material.SmoothPlastic
			)
			stripe.CanCollide = false
		end
	end

	-- Sidewalk borders around roads.
	for _, x in { -28, 28 } do
		part(world, "SidewalkNS", CFrame.new(x, 0.16, 0), Vector3.new(10, 0.32, 1240), SIDEWALK, Enum.Material.Concrete)
	end
	for _, z in { -28, 28 } do
		part(world, "SidewalkEW", CFrame.new(0, 0.17, z), Vector3.new(1240, 0.32, 10), SIDEWALK, Enum.Material.Concrete)
	end

	-- Outer boulevard ring keeps the large districts well away from player café lots.
	part(world, "OuterBoulevardNorth", CFrame.new(0, 0.025, -430), Vector3.new(1030, 0.3, 34), ROAD, Enum.Material.Pavement)
	part(world, "OuterBoulevardSouth", CFrame.new(0, 0.025, 430), Vector3.new(1030, 0.3, 34), ROAD, Enum.Material.Pavement)
	part(world, "OuterBoulevardWest", CFrame.new(-470, 0.025, 0), Vector3.new(34, 0.3, 900), ROAD, Enum.Material.Pavement)
	part(world, "OuterBoulevardEast", CFrame.new(470, 0.025, 0), Vector3.new(34, 0.3, 900), ROAD, Enum.Material.Pavement)

	for _, z in { -451, -409, 409, 451 } do
		part(world, "OuterSidewalkEW", CFrame.new(0, 0.17, z), Vector3.new(1040, 0.32, 8), SIDEWALK, Enum.Material.Concrete)
	end
	for _, x in { -491, -449, 449, 491 } do
		part(world, "OuterSidewalkNS", CFrame.new(x, 0.17, 0), Vector3.new(8, 0.32, 910), SIDEWALK, Enum.Material.Concrete)
	end

	-- Central town square.
	part(world, "CentralPlaza", CFrame.new(0, 0.2, 0), Vector3.new(128, 0.4, 128), Color3.fromRGB(227, 216, 201), Enum.Material.Cobblestone)

	-- Fountain shifted forward so the leaderboard plaza owns the center.
	cylinder(world, "FountainBase", CFrame.new(0, 1.2, -40), Vector3.new(2.4, 18, 18), Color3.fromRGB(195, 187, 178), Enum.Material.Marble)
	cylinder(world, "FountainWater", CFrame.new(0, 2.45, -40), Vector3.new(0.25, 14, 14), Color3.fromRGB(125, 188, 211), Enum.Material.Glass)
	cylinder(world, "FountainColumn", CFrame.new(0, 5, -40), Vector3.new(5, 2.2, 2.2), Color3.fromRGB(206, 196, 184), Enum.Material.Marble)

	buildLeaderboardPlaza(world)

	-- Decorative grand entrance to the social plaza.
	for _, x in { -48, 48 } do
		part(world, "PlazaColumn", CFrame.new(x, 9, 42), Vector3.new(4, 18, 4), CREAM, Enum.Material.Marble)
		local cap = part(world, "PlazaColumnCap", CFrame.new(x, 18.5, 42), Vector3.new(6, 2, 6), GOLD, Enum.Material.Metal)
		local glow = Instance.new("PointLight")
		glow.Brightness = 0.8
		glow.Range = 16
		glow.Color = Color3.fromRGB(255, 218, 154)
		glow.Parent = cap
	end
	part(world, "PlazaArch", CFrame.new(0, 19, 42), Vector3.new(100, 4, 4), ROSE, Enum.Material.Marble)
	local plazaWelcome = part(world, "PlazaWelcome", CFrame.new(0, 18.8, 39.8), Vector3.new(36, 3.2, 0.4), COCOA, Enum.Material.Wood)
	surfaceText(plazaWelcome, "AFFOGATO CITY • CREATE YOUR CAFÉ EMPIRE", Enum.NormalId.Front, CREAM)

	-- Flower islands + glowing stars around the leaderboards.
	for _, pos in {
		Vector3.new(-62, 1, 18), Vector3.new(62, 1, 18),
		Vector3.new(-62, 1, -18), Vector3.new(62, 1, -18),
	} do
		cylinder(world, "PlazaPlanter", CFrame.new(pos), Vector3.new(2, 10, 10), CREAM, Enum.Material.Marble)
		for index = 1, 8 do
			local angle = index / 8 * math.pi * 2
			local bloom = part(world, "PlazaBloom", CFrame.new(pos + Vector3.new(math.cos(angle) * 3, 2.4, math.sin(angle) * 3)), Vector3.new(1.7, 1.7, 1.7), index % 2 == 0 and BLUSH or SAGE, Enum.Material.SmoothPlastic)
			bloom.Shape = Enum.PartType.Ball
		end
	end

	for x = -70, 70, 10 do
		local star = part(world, "PlazaLight", CFrame.new(x, 12.5, 58), Vector3.new(0.7, 0.7, 0.7), Color3.fromRGB(255, 220, 141), Enum.Material.Neon)
		star.Shape = Enum.PartType.Ball
	end

	-- A real accessible market in the southwest of the center.
	buildMarket(world, Vector3.new(-108, 0, -84))
	buildPhotoSpot(world, Vector3.new(102, 0, 132), "♡ CAFÉ BESTIES ♡")
	buildPhotoSpot(world, Vector3.new(-102, 0, 132), "★ OWNER OF THE DAY ★")
	buildFlowerCart(world, Vector3.new(73, 0, -55))
	buildFlowerCart(world, Vector3.new(-73, 0, 55))
	buildBobaLandmark(world, Vector3.new(132, 0, 25))
	-- Tiny pink code kiosk: another useful town destination.
	local codeKiosk = Instance.new("Model")
	codeKiosk.Name = "CodeKiosk"
	codeKiosk.Parent = world
	part(codeKiosk, "KioskBody", CFrame.new(-132, 3.5, 25), Vector3.new(13, 7, 8), Color3.fromRGB(240, 196, 210), Enum.Material.WoodPlanks)
	part(codeKiosk, "KioskRoof", CFrame.new(-132, 7.4, 25), Vector3.new(15, 0.8, 10), CREAM, Enum.Material.SmoothPlastic)
	local codeSign = part(codeKiosk, "CodeSign", CFrame.new(-132, 5.5, 20.8), Vector3.new(9, 2.4, 0.3), COCOA, Enum.Material.Wood)
	surfaceText(codeSign, "CODES ♡", Enum.NormalId.Front, CREAM)
	local codePrompt = Instance.new("ProximityPrompt")
	codePrompt.ActionText = "Enter Codes"
	codePrompt.ObjectText = "Code Booth"
	codePrompt.MaxActivationDistance = 9
	codePrompt.RequiresLineOfSight = false
	codePrompt:SetAttribute("OpenPanel", "Codes")
	codePrompt.Parent = codeSign


	-- Cute oversized dessert statue as a playful town landmark.
	local dessertBase = cylinder(world, "DessertPedestal", CFrame.new(-6, 2, 58), Vector3.new(1.2, 8, 8), CREAM, Enum.Material.Marble)
	local cone = part(world, "DessertCone", CFrame.new(-6, 5.7, 58) * CFrame.Angles(math.rad(180), 0, 0), Vector3.new(3.8, 5.2, 3.8), Color3.fromRGB(207, 165, 99), Enum.Material.SmoothPlastic)
	cone.Shape = Enum.PartType.Cylinder
	local scoopA = part(world, "DessertScoopA", CFrame.new(-6, 9.3, 58), Vector3.new(3.3, 3.3, 3.3), BLUSH, Enum.Material.SmoothPlastic)
	scoopA.Shape = Enum.PartType.Ball
	local scoopB = part(world, "DessertScoopB", CFrame.new(-4.5, 10.8, 58.4), Vector3.new(2.6, 2.6, 2.6), SAGE, Enum.Material.SmoothPlastic)
	scoopB.Shape = Enum.PartType.Ball
	

	-- Bakery-supply storefront with open entry and display counters.
	local supply = Instance.new("Model")
	supply.Name = "BakerySupply"
	supply.Parent = world
	part(supply, "Floor", CFrame.new(108, 0.6, -84), Vector3.new(46, 1.2, 32), Color3.fromRGB(221, 210, 196), Enum.Material.WoodPlanks)
	part(supply, "BackWall", CFrame.new(108, 9, -68), Vector3.new(46, 18, 1), CREAM, Enum.Material.Plaster)
	part(supply, "LeftWall", CFrame.new(85.5, 9, -84), Vector3.new(1, 18, 32), CREAM, Enum.Material.Plaster)
	part(supply, "RightWall", CFrame.new(130.5, 9, -84), Vector3.new(1, 18, 32), CREAM, Enum.Material.Plaster)
	local supplySign = part(supply, "Sign", CFrame.new(108, 12, -100.5), Vector3.new(28, 4.5, 0.5), SAGE, Enum.Material.Wood)
	surfaceText(supplySign, "BAKERY SUPPLY\nFRESH DAILY", Enum.NormalId.Front, WHITE)
	for i = -2, 2 do
		local crate = part(supply, "Crate", CFrame.new(108 + i * 7, 2, -77), Vector3.new(5, 4, 5), Color3.fromRGB(185, 135, 87), Enum.Material.WoodPlanks)
		for j = -1, 1 do
			local loaf = part(supply, "DisplayLoaf", crate.CFrame * CFrame.new(j * 1.2, 2.3, 0), Vector3.new(1.0, 0.7, 1.6), Color3.fromRGB(218, 158, 84), Enum.Material.SmoothPlastic)
			loaf.Shape = Enum.PartType.Ball
		end
	end
	local supplyCounter = part(supply, "SupplierCounter", CFrame.new(108, 2.6, -71.5), Vector3.new(16, 4.2, 3.0), CREAM, Enum.Material.WoodPlanks)
	local supplyPrompt = Instance.new("ProximityPrompt")
	supplyPrompt.ActionText = "Order Ingredients"
	supplyPrompt.ObjectText = "Bakery Supply"
	supplyPrompt.MaxActivationDistance = 10
	supplyPrompt.RequiresLineOfSight = false
	supplyPrompt:SetAttribute("OpenPanel", "Suppliers")
	supplyPrompt.Parent = supplyCounter

	-- Furniture showroom you can walk through.
	local showroom = Instance.new("Model")
	showroom.Name = "FurnitureShowroom"
	showroom.Parent = world
	part(showroom, "Floor", CFrame.new(-108, 0.6, 84), Vector3.new(46, 1.2, 32), Color3.fromRGB(223, 212, 198), Enum.Material.WoodPlanks)
	part(showroom, "BackWall", CFrame.new(-108, 9, 100), Vector3.new(46, 18, 1), Color3.fromRGB(218, 232, 210), Enum.Material.Plaster)
	local furnitureSign = part(showroom, "Sign", CFrame.new(-108, 12, 67.5), Vector3.new(30, 4.5, 0.5), COCOA, Enum.Material.Wood)
	surfaceText(furnitureSign, "COZY HOME\nFURNITURE & DECOR", Enum.NormalId.Front, WHITE)
	for index, x in { -120, -108, -96 } do
		local tableTop = cylinder(showroom, "DisplayTable", CFrame.new(x, 3, 82), Vector3.new(0.4, 5, 5), CREAM, Enum.Material.Marble)
		cylinder(showroom, "DisplayPedestal", CFrame.new(x, 1.55, 82), Vector3.new(3.0, 0.5, 0.5), GOLD, Enum.Material.Metal)
		local vase = cylinder(showroom, "DisplayVase", CFrame.new(x, 3.6, 82), Vector3.new(0.9, 0.75, 0.75), index % 2 == 0 and BLUSH or SAGE, Enum.Material.SmoothPlastic)
	end
	buildCutePlant(showroom, CFrame.new(-126, 0.7, 91), BLUSH, 1.1)
	buildCutePlant(showroom, CFrame.new(-90, 0.7, 91), nil, 1.1)
	local decorPromptPart = part(showroom, "DecorDesk", CFrame.new(-108, 2.6, 94), Vector3.new(12, 4.2, 3), Color3.fromRGB(172, 119, 83), Enum.Material.WoodPlanks)
	local decorPrompt = Instance.new("ProximityPrompt")
	decorPrompt.ActionText = "Design Café"
	decorPrompt.ObjectText = "Furniture & Décor"
	decorPrompt.MaxActivationDistance = 10
	decorPrompt.RequiresLineOfSight = false
	decorPrompt:SetAttribute("OpenPanel", "Build")
	decorPrompt.Parent = decorPromptPart

	-- City event pavilion: open-fronted, useful, and visually distinct.
	local hall = Instance.new("Model")
	hall.Name = "CityHall"
	hall.Parent = world
	part(hall, "HallFloor", CFrame.new(108, 0.6, 84), Vector3.new(52, 1.2, 36), Color3.fromRGB(229, 219, 235), Enum.Material.Marble)
	part(hall, "HallBack", CFrame.new(108, 9, 101), Vector3.new(52, 18, 1), Color3.fromRGB(225, 216, 237), Enum.Material.Plaster)
	for _, x in { 84, 132 } do
		part(hall, "HallColumn", CFrame.new(x, 9, 84), Vector3.new(3.2, 18, 3.2), CREAM, Enum.Material.Marble)
	end
	part(hall, "HallRoof", CFrame.new(108, 18, 84), Vector3.new(52, 1, 36), BLUSH, Enum.Material.SmoothPlastic)
	local hallSign = part(hall, "Sign", CFrame.new(108, 13.5, 66.5), Vector3.new(31, 4.8, 0.5), COCOA, Enum.Material.Wood)
	surfaceText(hallSign, "AFFOGATO CITY\nEVENT PAVILION", Enum.NormalId.Front, WHITE)

	local dailyDesk = part(hall, "DailyDesk", CFrame.new(98, 2.5, 92), Vector3.new(12, 4, 3), Color3.fromRGB(191, 139, 102), Enum.Material.WoodPlanks)
	local dailyPrompt = Instance.new("ProximityPrompt")
	dailyPrompt.ActionText = "Daily Rewards"
	dailyPrompt.ObjectText = "Daily Gift Desk"
	dailyPrompt.MaxActivationDistance = 10
	dailyPrompt.RequiresLineOfSight = false
	dailyPrompt:SetAttribute("OpenPanel", "Daily")
	dailyPrompt.Parent = dailyDesk

	local eventDesk = part(hall, "EventDesk", CFrame.new(118, 2.5, 92), Vector3.new(12, 4, 3), SAGE, Enum.Material.WoodPlanks)
	local eventPrompt = Instance.new("ProximityPrompt")
	eventPrompt.ActionText = "View Events"
	eventPrompt.ObjectText = "City Events"
	eventPrompt.MaxActivationDistance = 10
	eventPrompt.RequiresLineOfSight = false
	eventPrompt:SetAttribute("OpenPanel", "Events")
	eventPrompt.Parent = eventDesk

	for x = 88, 128, 8 do
		local pennant = part(hall, "Pennant", CFrame.new(x, 14.5, 82), Vector3.new(3.5, 2.2, 0.25), x % 16 == 0 and BLUSH or SAGE, Enum.Material.Fabric)
	end

	-- Trees, lamps, benches make the center feel populated.
	for x = -170, 170, 34 do
		buildTree(world, Vector3.new(x, 0, -150))
		buildTree(world, Vector3.new(x, 0, 150))
	end
	for z = -150, 150, 34 do
		buildTree(world, Vector3.new(-170, 0, z))
		buildTree(world, Vector3.new(170, 0, z))
	end

	for _, pos in {
		Vector3.new(-55, 0, -55), Vector3.new(55, 0, -55),
		Vector3.new(-55, 0, 55), Vector3.new(55, 0, 55),
		Vector3.new(-78, 0, 0), Vector3.new(78, 0, 0),
		Vector3.new(0, 0, -78), Vector3.new(0, 0, 78),
	} do
		buildTree(world, pos)
	end

	for _, pos in {
		Vector3.new(-42, 0, -42), Vector3.new(42, 0, -42),
		Vector3.new(-42, 0, 42), Vector3.new(42, 0, 42),
		Vector3.new(-84, 0, -30), Vector3.new(-84, 0, 30),
		Vector3.new(84, 0, -30), Vector3.new(84, 0, 30),
	} do
		buildLamp(world, pos)
	end

	for _, cf in {
		CFrame.new(-52, 0, 8),
		CFrame.new(52, 0, 8) * CFrame.Angles(0, math.rad(180), 0),
		CFrame.new(-52, 0, -12),
		CFrame.new(52, 0, -12) * CFrame.Angles(0, math.rad(180), 0),
	} do
		buildBench(world, cf)
	end

	-- Crosswalk stripes.
	for i = -4, 4 do
		part(world, "Crosswalk", CFrame.new(i * 4.5, 0.22, -24), Vector3.new(2.2, 0.05, 8), WHITE, Enum.Material.SmoothPlastic)
		part(world, "Crosswalk", CFrame.new(i * 4.5, 0.22, 24), Vector3.new(2.2, 0.05, 8), WHITE, Enum.Material.SmoothPlastic)
	end
end

local LOT_CFRAMES = {
	CFrame.new(-230, 0, -150) * CFrame.Angles(0, math.rad(25), 0),
	CFrame.new(-80, 0, -220) * CFrame.Angles(0, math.rad(8), 0),
	CFrame.new(80, 0, -220) * CFrame.Angles(0, math.rad(-8), 0),
	CFrame.new(230, 0, -150) * CFrame.Angles(0, math.rad(-25), 0),
	CFrame.new(-230, 0, 150) * CFrame.Angles(0, math.rad(155), 0),
	CFrame.new(-80, 0, 220) * CFrame.Angles(0, math.rad(172), 0),
	CFrame.new(80, 0, 220) * CFrame.Angles(0, math.rad(188), 0),
	CFrame.new(230, 0, 150) * CFrame.Angles(0, math.rad(205), 0),
}

local function buildLots(world: Folder)
	local lots = Instance.new("Folder")
	lots.Name = "CafeLots"
	lots.Parent = world

	for index, cf in LOT_CFRAMES do
		local lot = Instance.new("Model")
		lot.Name = string.format("Lot%02d", index)
		lot.Parent = lots

		local anchor = part(lot, "Anchor", cf, Vector3.new(1, 1, 1), Color3.new(1, 1, 1))
		anchor.Transparency = 1
		anchor.CanCollide = false
		lot.PrimaryPart = anchor

		local pad = part(lot, "LotPad", cf * CFrame.new(0, 0.15, 0), Vector3.new(94, 0.3, 78), Color3.fromRGB(224, 215, 204), Enum.Material.Cobblestone)
		pad:SetAttribute("LotIndex", index)

		-- Soft landscaping around each café lot.
		for _, offset in {
			Vector3.new(-43, 0.8, -32), Vector3.new(43, 0.8, -32),
			Vector3.new(-43, 0.8, 32), Vector3.new(43, 0.8, 32),
		} do
			local planter = part(lot, "LotPlanter", cf * CFrame.new(offset), Vector3.new(5, 1.6, 5), CREAM, Enum.Material.SmoothPlastic)
			local shrub = part(lot, "LotShrub", planter.CFrame * CFrame.new(0, 2.2, 0), Vector3.new(4, 4, 4), SAGE, Enum.Material.Grass)
			shrub.Shape = Enum.PartType.Ball
		end

		-- Side-mounted lot marker: visible from the road without blocking the storefront.
		local sign = part(lot, "LotSign", cf * CFrame.new(-37, 4.2, 31.5) * CFrame.Angles(0, math.rad(18), 0), Vector3.new(15, 6.2, 0.75), COCOA, Enum.Material.Wood)
		sign:SetAttribute("LotIndex", index)
		surfaceText(sign, "AVAILABLE\nCAFÉ LOT", Enum.NormalId.Front, WHITE)
	end
end

local function buildCoffeeMachine(parent: Instance, player: Player)
	local m = Instance.new("Model")
	m.Name = "EspressoMachine"
	m.Parent = parent

	local body = part(m, "Body", worldCF(player, -10, 6.3, -14.55), Vector3.new(6.8, 3.0, 2.7), Color3.fromRGB(224, 219, 214), Enum.Material.Metal)
	m.PrimaryPart = body

	-- FRONT = +Z / -13.1. This is the side the player can actually see/use.
	part(m, "FrontPanel", worldCF(player, -10, 6.35, -13.15), Vector3.new(6.2, 2.05, 0.16), Color3.fromRGB(217, 151, 168), Enum.Material.Metal)
	part(m, "TopRail", worldCF(player, -10, 7.9, -14.55), Vector3.new(7.1, 0.22, 2.95), GOLD, Enum.Material.Metal)
	part(m, "CupWarmer", worldCF(player, -10, 8.08, -14.45), Vector3.new(6.5, 0.12, 2.3), CREAM, Enum.Material.Marble)

	for _, dx in { -1.5, 0, 1.5 } do
		local gauge = cylinder(m, "Gauge", worldCF(player, -10 + dx, 6.95, -13.04) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(0.14, 0.64, 0.64), Color3.fromRGB(46, 48, 52), Enum.Material.Metal)
		gauge.CanCollide = false
		local face = cylinder(m, "GaugeFace", worldCF(player, -10 + dx, 6.95, -12.95) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(0.05, 0.47, 0.47), CREAM, Enum.Material.SmoothPlastic)
		face.CanCollide = false
	end

	local display = part(m, "Display", worldCF(player, -10, 7.52, -13.02), Vector3.new(2.7, 0.5, 0.1), Color3.fromRGB(68, 101, 83), Enum.Material.Neon)
	display.CanCollide = false
	surfaceText(display, "AFFOGATO", Enum.NormalId.Back, CREAM)

	for _, dx in { -1.7, 0, 1.7 } do
		local head = cylinder(m, "GroupHead", worldCF(player, -10 + dx, 5.48, -13.03), Vector3.new(0.42, 0.78, 0.78), DARK_WOOD, Enum.Material.Metal)
		head.CanCollide = false

		local portafilter = part(m, "Portafilter", worldCF(player, -9.2 + dx, 5.34, -12.83, -8), Vector3.new(1.55, 0.17, 0.17), COCOA, Enum.Material.Wood)
		portafilter.CanCollide = false

		local saucer = cylinder(m, "Saucer", worldCF(player, -10 + dx, 4.86, -12.98), Vector3.new(0.1, 1.0, 1.0), CREAM, Enum.Material.SmoothPlastic)
		saucer.CanCollide = false
		local cup = cylinder(m, "Cup", worldCF(player, -10 + dx, 5.17, -12.98), Vector3.new(0.58, 0.74, 0.74), WHITE, Enum.Material.SmoothPlastic)
		cup.CanCollide = false
		local coffee = cylinder(m, "Coffee", worldCF(player, -10 + dx, 5.48, -12.98), Vector3.new(0.05, 0.57, 0.57), Color3.fromRGB(76, 43, 29), Enum.Material.SmoothPlastic)
		coffee.CanCollide = false
	end

	local wand = part(m, "SteamWand", worldCF(player, -6.85, 5.55, -13.08, -12), Vector3.new(0.16, 2.2, 0.16), Color3.fromRGB(123, 127, 130), Enum.Material.Metal)
	wand.CanCollide = false
	local pitcher = cylinder(m, "MilkPitcher", worldCF(player, -6.55, 5.0, -12.55), Vector3.new(1.1, 0.9, 0.9), Color3.fromRGB(199, 203, 205), Enum.Material.Metal)
	pitcher.CanCollide = false

	for index = -2, 2 do
		local warmCup = cylinder(m, "WarmCup", worldCF(player, -10 + index * 1.08, 8.48, -14.2), Vector3.new(0.55, 0.60, 0.60), index % 2 == 0 and CREAM or BLUSH, Enum.Material.SmoothPlastic)
		warmCup.CanCollide = false
	end

	for _, dx in { -2.2, 2.2 } do
		local hopper = cylinder(m, "BeanHopper", worldCF(player, -10 + dx, 9.0, -14.5), Vector3.new(1.25, 1.35, 1.35), Color3.fromRGB(96, 68, 55), Enum.Material.Glass)
		hopper.Transparency = 0.2
		hopper.CanCollide = false
	end

	return m
end

local function buildGelatoDisplay(parent: Instance, player: Player)
	local m = Instance.new("Model")
	m.Name = "GelatoDisplay"
	m.Parent = parent

	local base = part(m, "Base", worldCF(player, 0, 5.25, -14.4), Vector3.new(8.4, 1.85, 3.35), Color3.fromRGB(237, 229, 218), Enum.Material.Marble)
	m.PrimaryPart = base
	part(m, "BaseTrim", worldCF(player, 0, 4.55, -16.05), Vector3.new(8.6, 0.26, 0.18), GOLD, Enum.Material.Metal)

	local glass = part(m, "Glass", worldCF(player, 0, 6.75, -14.4), Vector3.new(8.2, 1.55, 3.15), GLASS, Enum.Material.Glass)
	glass.Transparency = 0.58
	glass.CanCollide = false
	part(m, "GlassTop", worldCF(player, 0, 7.58, -14.4), Vector3.new(8.25, 0.14, 3.2), Color3.fromRGB(236, 225, 214), Enum.Material.Metal)

	local flavors = {
		{ "Vanilla", Color3.fromRGB(246, 233, 194) },
		{ "Chocolate", Color3.fromRGB(112, 73, 56) },
		{ "Strawberry", Color3.fromRGB(239, 174, 190) },
		{ "Pistachio", Color3.fromRGB(173, 201, 151) },
	}
	for index, flavor in flavors do
		local x = -2.7 + (index - 1) * 1.8
		part(m, "GelatoTub", worldCF(player, x, 5.95, -14.42), Vector3.new(1.5, 0.42, 2.15), Color3.fromRGB(170, 166, 158), Enum.Material.Metal)
		local gelato = part(m, flavor[1], worldCF(player, x, 6.27, -14.42), Vector3.new(1.36, 0.42, 2.0), flavor[2], Enum.Material.SmoothPlastic)
		gelato.CanCollide = false
		for scoopIndex = -1, 1 do
			local ridge = part(m, "GelatoRidge", worldCF(player, x + scoopIndex * 0.35, 6.51, -14.42), Vector3.new(0.55, 0.3, 1.6), flavor[2], Enum.Material.SmoothPlastic)
			ridge.Shape = Enum.PartType.Ball
			ridge.CanCollide = false
		end
	end

	-- Cone holder.
	for i = 0, 3 do
		local cone = part(m, "Cone", worldCF(player, 3.35 + (i % 2) * 0.45, 6.1 + math.floor(i / 2) * 0.5, -16.0), Vector3.new(0.36, 0.75, 0.36), Color3.fromRGB(213, 164, 101), Enum.Material.SmoothPlastic)
		cone.Shape = Enum.PartType.Cylinder
		cone.CanCollide = false
	end
end

local function buildBakeryDisplay(parent: Instance, player: Player)
	local m = Instance.new("Model")
	m.Name = "BakeryDisplay"
	m.Parent = parent

	local base = part(m, "Base", worldCF(player, 10, 5.05, -14.35), Vector3.new(9.2, 1.95, 3.6), Color3.fromRGB(162, 108, 76), Enum.Material.WoodPlanks)
	m.PrimaryPart = base
	part(m, "MarbleLip", worldCF(player, 10, 6.08, -14.35), Vector3.new(9.45, 0.22, 3.8), CREAM, Enum.Material.Marble)

	local glass = part(m, "Glass", worldCF(player, 10, 7.15, -14.35), Vector3.new(9.0, 2.05, 3.25), GLASS, Enum.Material.Glass)
	glass.Transparency = 0.68
	glass.CanCollide = false
	glass.CanTouch = false
	part(m, "TopFrame", worldCF(player, 10, 8.25, -14.35), Vector3.new(9.25, 0.18, 3.45), GOLD, Enum.Material.Metal)

	for shelfY = 6.45, 7.25, 0.8 do
		local shelf = part(m, "Shelf", worldCF(player, 10, shelfY, -14.35), Vector3.new(8.5, 0.12, 2.75), Color3.fromRGB(228, 213, 197), Enum.Material.Wood)
		shelf.CanCollide = false
	end

	for col = -3, -1 do
		local cx = 10 + col * 1.05
		for seg = -1, 1 do
			local crumb = part(m, "Croissant", worldCF(player, cx + seg * 0.21, 6.72, -14.25 + math.abs(seg) * 0.06), Vector3.new(0.54, 0.42, 0.72), seg == 0 and Color3.fromRGB(228, 164, 84) or Color3.fromRGB(198, 130, 63), Enum.Material.SmoothPlastic)
			crumb.Shape = Enum.PartType.Ball
			crumb.CanCollide = false
			crumb.CanTouch = false
		end
	end

	for col = 0, 2 do
		local mx = 10 + col * 1.05
		local wrapper = part(m, "MuffinWrapper", worldCF(player, mx, 6.56, -14.35), Vector3.new(0.82, 0.58, 0.82), Color3.fromRGB(218, 190, 171), Enum.Material.Fabric)
		wrapper.CanCollide = false
		local top = part(m, "MuffinTop", worldCF(player, mx, 6.9, -14.35), Vector3.new(0.92, 0.62, 0.92), Color3.fromRGB(178, 113, 69), Enum.Material.SmoothPlastic)
		top.Shape = Enum.PartType.Ball
		top.CanCollide = false
		for dx = -0.24, 0.24, 0.24 do
			local berry = part(m, "Blueberry", worldCF(player, mx + dx, 7.1, -14.55), Vector3.new(0.18, 0.18, 0.18), Color3.fromRGB(74, 78, 132), Enum.Material.SmoothPlastic)
			berry.Shape = Enum.PartType.Ball
			berry.CanCollide = false
		end
	end

	for col = -3, 3 do
		local x = 10 + col * 1.05
		local cookie = cylinder(m, "Cookie", worldCF(player, x, 7.56, -14.3), Vector3.new(0.16, 0.78, 0.78), Color3.fromRGB(195, 133, 76), Enum.Material.SmoothPlastic)
		cookie.CanCollide = false
		for chip = -1, 1 do
			local dot = part(m, "ChocolateChip", worldCF(player, x + chip * 0.18, 7.66, -14.68), Vector3.new(0.11, 0.11, 0.11), Color3.fromRGB(82, 49, 36), Enum.Material.SmoothPlastic)
			dot.Shape = Enum.PartType.Ball
			dot.CanCollide = false
		end
	end

	local plate = cylinder(m, "CakePlate", worldCF(player, 7.3, 8.45, -14.35), Vector3.new(0.1, 2.5, 2.5), CREAM, Enum.Material.Marble)
	plate.CanCollide = false
	local cake = cylinder(m, "StrawberryCake", worldCF(player, 7.3, 8.8, -14.35), Vector3.new(0.64, 1.8, 1.8), Color3.fromRGB(247, 211, 219), Enum.Material.SmoothPlastic)
	cake.CanCollide = false
	local berry = part(m, "CakeBerry", worldCF(player, 7.3, 9.22, -14.35), Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(211, 93, 117), Enum.Material.SmoothPlastic)
	berry.Shape = Enum.PartType.Ball
	berry.CanCollide = false

	local dome = cylinder(m, "CakeDome", worldCF(player, 7.3, 9.0, -14.35), Vector3.new(1.4, 2.5, 2.5), GLASS, Enum.Material.Glass)
	dome.Transparency = 0.76
	dome.CanCollide = false

	local basket = part(m, "BreadBasket", worldCF(player, 12.7, 8.52, -14.35), Vector3.new(3.0, 0.55, 2.2), Color3.fromRGB(176, 125, 84), Enum.Material.WoodPlanks)
	basket.CanCollide = false
	for i = -1, 1 do
		local loaf = part(m, "MiniLoaf", worldCF(player, 12.7 + i * 0.8, 8.95, -14.35, i * 9), Vector3.new(0.75, 0.62, 1.45), Color3.fromRGB(220, 159, 83), Enum.Material.SmoothPlastic)
		loaf.Shape = Enum.PartType.Ball
		loaf.CanCollide = false
	end

	local label = part(m, "BakeryLabel", worldCF(player, 10, 5.25, -12.48), Vector3.new(4.6, 1.1, 0.12), BLUSH, Enum.Material.Wood)
	label.CanCollide = false
	surfaceText(label, "FRESH ♡", Enum.NormalId.Back, WHITE)
end

local function buildCafe(player: Player, lot: Model)
	local old = lot:FindFirstChild("Cafe")
	if old then old:Destroy() end

	local cafe = Instance.new("Model")
	cafe.Name = "Cafe"
	cafe:SetAttribute("OwnerUserId", player.UserId)
	cafe.Parent = lot

	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	shell.Parent = cafe
	local equipment = Instance.new("Folder")
	equipment.Name = "Equipment"
	equipment.Parent = cafe
	local stations = Instance.new("Folder")
	stations.Name = "Stations"
	stations.Parent = cafe
	local customers = Instance.new("Folder")
	customers.Name = "Customers"
	customers.Parent = cafe
	local customerSeats = Instance.new("Folder")
	customerSeats.Name = "CustomerSeats"
	customerSeats.Parent = cafe
	local dirtyDishes = Instance.new("Folder")
	dirtyDishes.Name = "DirtyDishes"
	dirtyDishes.Parent = cafe
	local staff = Instance.new("Folder")
	staff.Name = "Staff"
	staff.Parent = cafe
	local builds = Instance.new("Folder")
	builds.Name = "PlayerBuilds"
	builds.Parent = cafe

	-- Layered café floor. The base is warm stone; seating/prep areas use smaller
	-- insets so the room reads as designed rather than one giant slab.
	part(shell, "CafeFloor", worldCF(player, 0, 0.55, 0), Vector3.new(76, 1, 58), Color3.fromRGB(235, 225, 213), Enum.Material.Marble)
	part(shell, "DiningFloorInset", worldCF(player, -17, 1.07, 13), Vector3.new(34, 0.08, 26), Color3.fromRGB(230, 209, 196), Enum.Material.WoodPlanks)
	part(shell, "ServiceFloorInset", worldCF(player, 0, 1.08, -13), Vector3.new(38, 0.08, 13), Color3.fromRGB(226, 216, 203), Enum.Material.Cobblestone)

	-- Cute checker border around the dining zone without creating hundreds of parts.
	for x = -32, -2, 5 do
		local tileA = part(shell, "FloorAccent", worldCF(player, x, 1.13, 0.2), Vector3.new(2.4, 0.05, 2.4), BLUSH, Enum.Material.Marble)
		local tileB = part(shell, "FloorAccent", worldCF(player, x + 2.5, 1.13, 0.2), Vector3.new(2.4, 0.05, 2.4), CREAM, Enum.Material.Marble)
		tileA.CanCollide = false
		tileB.CanCollide = false
	end
	local mat = part(shell, "WelcomeMat", worldCF(player, 0, 1.14, 24.2), Vector3.new(11, 0.08, 5), Color3.fromRGB(126, 91, 72), Enum.Material.Fabric)
	surfaceText(mat, "WELCOME ♡", Enum.NormalId.Top, CREAM)
	part(shell, "BackWall", worldCF(player, 0, 9, -28.5), Vector3.new(76, 18, 1), CREAM, Enum.Material.Plaster)
	part(shell, "LeftWall", worldCF(player, -37.5, 9, 0), Vector3.new(1, 18, 58), CREAM, Enum.Material.Plaster)
	part(shell, "RightWall", worldCF(player, 37.5, 9, 0), Vector3.new(1, 18, 58), CREAM, Enum.Material.Plaster)

	-- Full glass storefront: framed windows + a clearly openable center entrance.
	-- The old lot sign was moved away from this facade so nothing blocks the doors.
	for _, x in { -28.5, -19, 19, 28.5 } do
		local pane = part(shell, "FrontGlass", worldCF(player, x, 7.2, 28.35), Vector3.new(8.2, 12.2, 0.3), GLASS, Enum.Material.Glass)
		pane.Transparency = 0.24
		pane.CanCollide = false
		part(shell, "WindowBase", worldCF(player, x, 1.2, 28.45), Vector3.new(8.5, 1.0, 0.8), Color3.fromRGB(177, 121, 86), Enum.Material.Wood)
		part(shell, "WindowTop", worldCF(player, x, 13.35, 28.45), Vector3.new(8.5, 0.7, 0.8), ROSE, Enum.Material.Wood)
	end

	for _, x in { -33.2, -23.7, -14.3, 14.3, 23.7, 33.2 } do
		part(shell, "FrontMullion", worldCF(player, x, 7.3, 28.5), Vector3.new(0.55, 12.7, 0.75), ROSE, Enum.Material.Wood)
	end

	-- Double glass door with visible pink frames; the glass is intentionally darker
	-- than the windows so it reads as a door instead of an empty hole.
	for _, side in { -1, 1 } do
		local x = side * 3.0
		part(shell, "DoorFrameSide", worldCF(player, side * 6.1, 5.3, 28.5), Vector3.new(0.75, 10.6, 0.8), ROSE, Enum.Material.Wood)
		local door = part(shell, side == -1 and "GlassDoorLeft" or "GlassDoorRight", worldCF(player, x, 5.2, 28.28), Vector3.new(5.4, 9.8, 0.34), Color3.fromRGB(190, 222, 225), Enum.Material.Glass)
		door.Transparency = 0.18
		door.CanCollide = false
		part(shell, "DoorHandle", worldCF(player, x - side * 1.55, 5.25, 27.95), Vector3.new(0.18, 2.0, 0.18), GOLD, Enum.Material.Metal)
	end
	part(shell, "DoorHeader", worldCF(player, 0, 10.55, 28.5), Vector3.new(13, 0.9, 0.85), ROSE, Enum.Material.Wood)

	-- Large candy-striped awning.
	part(shell, "Awning", worldCF(player, 0, 13.2, 31.4) * CFrame.Angles(math.rad(-11), 0, 0), Vector3.new(48, 0.7, 7.2), BLUSH, Enum.Material.Fabric)
	for x = -21, 21, 6 do
		part(shell, "AwningStripe", worldCF(player, x, 13.05, 31.55) * CFrame.Angles(math.rad(-11), 0, 0), Vector3.new(2.6, 0.74, 6.75), x % 12 == 0 and CREAM or Color3.fromRGB(219, 148, 164), Enum.Material.Fabric)
	end

	part(shell, "FacadeTrimTop", worldCF(player, 0, 16.8, 28.0), Vector3.new(76, 1.25, 1.35), ROSE, Enum.Material.Wood)
	part(shell, "FacadeTrimLow", worldCF(player, 0, 0.85, 28.0), Vector3.new(76, 0.65, 1.1), Color3.fromRGB(151, 96, 69), Enum.Material.Wood)

	-- Side flower boxes.
	for _, x in { -31, 31 } do
		local planter = part(shell, "FlowerBox", worldCF(player, x, 2.1, 30.1), Vector3.new(9, 1.45, 2.8), Color3.fromRGB(248, 237, 223), Enum.Material.SmoothPlastic)
		for flowerX = -3.2, 3.2, 1.6 do
			local flower = part(shell, "FacadeFlower", planter.CFrame * CFrame.new(flowerX, 1.65, 0), Vector3.new(1.25, 1.25, 1.25), flowerX % 3.2 == 0 and BLUSH or Color3.fromRGB(245, 207, 128), Enum.Material.SmoothPlastic)
			flower.Shape = Enum.PartType.Ball
		end
	end

	-- Warm exterior string lights.
	for x = -30, 30, 5 do
		local bulb = part(shell, "FacadeBulb", worldCF(player, x, 14.4, 29.25), Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(255, 223, 160), Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
		local light = Instance.new("PointLight")
		light.Brightness = 0.38
		light.Range = 7
		light.Color = bulb.Color
		light.Parent = bulb
	end

	-- Main counter: marble top, warm wood body, rose paneling and gold kick rail.
	part(equipment, "MainCounter", worldCF(player, 0, 2.6, -4), Vector3.new(34, 4.2, 4.3), Color3.fromRGB(179, 124, 87), Enum.Material.WoodPlanks)
	part(equipment, "MainCounterTop", worldCF(player, 0, 4.82, -4), Vector3.new(35.4, 0.34, 4.8), Color3.fromRGB(245, 238, 228), Enum.Material.Marble)
	part(equipment, "CounterKick", worldCF(player, 0, 0.78, -2.0), Vector3.new(32, 0.18, 0.22), GOLD, Enum.Material.Metal)
	for x = -15, 15, 3 do
		part(equipment, "CounterSlat", worldCF(player, x, 2.55, -1.82), Vector3.new(0.28, 3.5, 0.22), x % 6 == 0 and ROSE or Color3.fromRGB(136, 89, 66), Enum.Material.Wood)
	end

	-- Rear work counter with café-green cabinet fronts.
	part(equipment, "BackCounter", worldCF(player, 0, 2.5, -14.7), Vector3.new(34, 4, 4), Color3.fromRGB(124, 151, 126), Enum.Material.WoodPlanks)
	part(equipment, "BackCounterTop", worldCF(player, 0, 4.64, -14.7), Vector3.new(35.2, 0.3, 4.5), Color3.fromRGB(244, 236, 225), Enum.Material.Marble)
	for x = -15, 15, 5 do
		part(equipment, "CabinetDoor", worldCF(player, x, 2.5, -12.65), Vector3.new(4.2, 3.25, 0.18), Color3.fromRGB(104, 133, 106), Enum.Material.Wood)
		local knob = part(equipment, "CabinetKnob", worldCF(player, x + 1.3, 2.65, -12.45), Vector3.new(0.22, 0.22, 0.22), GOLD, Enum.Material.Metal)
		knob.Shape = Enum.PartType.Ball
	end

	buildCoffeeMachine(equipment, player)
	buildGelatoDisplay(equipment, player)
	buildBakeryDisplay(equipment, player)

	-- Decorative café shelving: cups, syrup bottles, jars and soft lighting.
	for _, shelfY in { 10.2, 13.0 } do
		part(equipment, "BackShelf", worldCF(player, 0, shelfY, -27.8), Vector3.new(30, 0.35, 2.2), Color3.fromRGB(157, 105, 74), Enum.Material.WoodPlanks)
		for x = -13, 13, 2.6 do
			local cup = cylinder(equipment, "ShelfCup", worldCF(player, x, shelfY + 0.58, -27.35), Vector3.new(0.72, 0.72, 0.72), (math.floor(x) % 2 == 0) and CREAM or BLUSH, Enum.Material.SmoothPlastic)
			cup.CanCollide = false
		end
	end

	-- Syrup bottle row.
	for index, color in {
		Color3.fromRGB(112, 72, 48),
		Color3.fromRGB(193, 126, 85),
		Color3.fromRGB(113, 79, 99),
		Color3.fromRGB(117, 147, 104),
		Color3.fromRGB(213, 151, 119),
	} do
		local x = -5 + (index - 1) * 2.5
		local bottle = part(equipment, "SyrupBottle", worldCF(player, x, 8.4, -27.45), Vector3.new(1.05, 2.3, 1.05), color, Enum.Material.Glass)
		bottle.Transparency = 0.14
		part(equipment, "BottlePump", worldCF(player, x, 9.75, -27.45), Vector3.new(0.18, 0.65, 0.18), Color3.fromRGB(68, 61, 58), Enum.Material.Metal)
	end

	-- Glowing menu boards behind the work counter.
	for _, data in {
		{ -22, "COFFEE\\nEspresso • Latte\\nIced Latte" },
		{ 0, "AFFOGATO\\nVanilla • Chocolate\\nSeasonal" },
		{ 22, "BAKERY\\nCroissant • Cookie\\nMuffin" },
	} do
		local menu = part(shell, "MenuBoard", worldCF(player, data[1], 10.7, -28.0), Vector3.new(18, 7.2, 0.22), Color3.fromRGB(65, 57, 55), Enum.Material.Slate)
		surfaceText(menu, data[2], Enum.NormalId.Front, CREAM)
	end

	-- Countertop little details.
	for x = -14, 14, 7 do
		local jar = cylinder(equipment, "CookieJar", worldCF(player, x, 5.45, -4.2), Vector3.new(1.15, 1.0, 1.0), Color3.fromRGB(230, 220, 207), Enum.Material.Glass)
		jar.Transparency = 0.25
	end

	-- Premium POS register with customer-facing display.
	local register = part(equipment, "Register", worldCF(player, 12, 5.55, -4), Vector3.new(3.3, 1.35, 2.3), Color3.fromRGB(222, 213, 205), Enum.Material.Metal)
	part(equipment, "RegisterStand", worldCF(player, 12, 6.4, -4.1), Vector3.new(0.55, 1.2, 0.55), GOLD, Enum.Material.Metal)
	local screen = part(equipment, "RegisterScreen", worldCF(player, 12, 7.25, -4.15, -12), Vector3.new(3.3, 2.0, 0.24), Color3.fromRGB(45, 48, 53), Enum.Material.Glass)
	surfaceText(screen, "AFFOGATO\n♡", Enum.NormalId.Front, Color3.fromRGB(244, 194, 207))
	local customerScreen = part(equipment, "CustomerScreen", worldCF(player, 12, 5.85, -2.7, 180), Vector3.new(1.8, 1.05, 0.18), Color3.fromRGB(55, 59, 61), Enum.Material.Glass)
	surfaceText(customerScreen, "♡", Enum.NormalId.Front, Color3.fromRGB(255, 219, 229))

	-- Station anchors; invisible, but prompts are attached to the real work areas.
	local stationData = {
		{ "Coffee", -10, 5.2, -11.7 },
		{ "Affogato", 0, 5.2, -11.7 },
		{ "Bakery", 10, 5.2, -11.7 },
		{ "Serve", 7, 5.2, -1.5 },
		{ "Management", 27, 2.2, -20 },
	}
	for _, data in stationData do
		local anchor = part(stations, data[1] .. "Station", worldCF(player, data[2], data[3], data[4]), Vector3.new(4, 1, 2.5), WHITE)
		anchor.Transparency = 1
		anchor.CanCollide = false
		addPrompt(anchor, data[1], player.UserId)
	end

	-- Pendant lights and a soft ceiling frame give the café vertical detail.
	for _, x in { -24, -12, 0, 12, 24 } do
		part(equipment, "PendantCable", worldCF(player, x, 15.2, 2), Vector3.new(0.08, 4.2, 0.08), COCOA, Enum.Material.Metal)
		local shade = cylinder(equipment, "PendantShade", worldCF(player, x, 12.8, 2), Vector3.new(1.1, 2.2, 2.2), x % 24 == 0 and BLUSH or CREAM, Enum.Material.SmoothPlastic)
		local bulb = part(equipment, "PendantBulb", worldCF(player, x, 12.15, 2), Vector3.new(0.48, 0.48, 0.48), Color3.fromRGB(255, 221, 160), Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
		local light = Instance.new("PointLight")
		light.Brightness = 0.7
		light.Range = 16
		light.Color = bulb.Color
		light.Parent = bulb
	end

	-- Real dining seats: customers are seated first and the order prompt stays
	-- on the table group, so players can take orders at the table.
	local seatNumber = 0
	local tableNumber = 0
	for _, localPos in {
		Vector3.new(-25, 0, 10), Vector3.new(-14, 0, 10),
		Vector3.new(-25, 0, 21), Vector3.new(-14, 0, 21),
		Vector3.new(13, 0, 10), Vector3.new(24, 0, 10),
		Vector3.new(13, 0, 21), Vector3.new(24, 0, 21),
	} do
		tableNumber += 1
		cylinder(equipment, "TableTop", worldCF(player, localPos.X, 3.1, localPos.Z), Vector3.new(0.35, 4.5, 4.5), CREAM, Enum.Material.Marble)
		cylinder(equipment, "TableLeg", worldCF(player, localPos.X, 1.6, localPos.Z), Vector3.new(3, 0.5, 0.5), GOLD, Enum.Material.Metal)

		local vase = cylinder(equipment, "TableVase", worldCF(player, localPos.X, 3.62, localPos.Z), Vector3.new(0.7, 0.52, 0.52), BLUSH, Enum.Material.SmoothPlastic)
		vase.CanCollide = false
		local flower = part(equipment, "TableFlower", worldCF(player, localPos.X, 4.05, localPos.Z), Vector3.new(0.5, 0.5, 0.5), SAGE, Enum.Material.SmoothPlastic)
		flower.Shape = Enum.PartType.Ball
		flower.CanCollide = false
		local numberStand = part(equipment, `TableNumberStand_{tableNumber}`, worldCF(player, localPos.X, 3.72, localPos.Z - 0.82), Vector3.new(0.16, 1.15, 0.16), GOLD, Enum.Material.Metal)
		numberStand.CanCollide = false
		local numberCard = part(equipment, `TableNumber_{tableNumber}`, worldCF(player, localPos.X, 4.48, localPos.Z - 0.82), Vector3.new(2.1, 1.05, 0.16), COCOA, Enum.Material.Wood)
		numberCard.CanCollide = false
		surfaceText(numberCard, `TABLE {tableNumber}`, Enum.NormalId.Front, CREAM)
		surfaceText(numberCard, `TABLE {tableNumber}`, Enum.NormalId.Back, CREAM)

		for glassIndex = -1, 1, 2 do
			local water = cylinder(
				equipment, "WaterGlass",
				worldCF(player, localPos.X + glassIndex * 0.8, 3.72, localPos.Z + 0.65),
				Vector3.new(0.65, 0.52, 0.52),
				Color3.fromRGB(188, 222, 231),
				Enum.Material.Glass
			)
			water.Transparency = 0.42
			water.CanCollide = false
		end

		for _, side in { -1, 1 } do
			seatNumber += 1
			local chairX = localPos.X + side * 3.35
			local seat = Instance.new("Seat")
			seat.Name = `Seat_{seatNumber}`
			seat.Anchored = true
			seat.CanCollide = true
			seat.Size = Vector3.new(2.1, 0.38, 2.1)
			seat.CFrame = worldCF(player, chairX, 1.72, localPos.Z, side == 1 and -90 or 90)
			seat.Color = BLUSH
			seat.Material = Enum.Material.Fabric
			seat:SetAttribute("SeatIndex", seatNumber)
			seat:SetAttribute("TableNumber", tableNumber)
			seat:SetAttribute("ReservedOrderId", 0)
			seat:SetAttribute("Cleanliness", 100)
			seat.Parent = customerSeats

			part(
				equipment, "ChairBack",
				worldCF(player, chairX + side * 0.9, 2.95, localPos.Z, side == 1 and 90 or -90),
				Vector3.new(2.15, 2.45, 0.34),
				Color3.fromRGB(221, 171, 185),
				Enum.Material.Fabric
			)
			for _, zOffset in { -0.75, 0.75 } do
				part(
					equipment, "ChairLeg",
					worldCF(player, chairX + side * 0.58, 0.82, localPos.Z + zOffset),
					Vector3.new(0.18, 1.5, 0.18),
					DARK_WOOD,
					Enum.Material.Wood
				)
			end
		end
	end

	-- Rounded, anchored potted plants; avoids the old long green "fallen bars" look.
	for _, localPos in {
		Vector3.new(28, 0, 15),
		Vector3.new(28, 0, 22),
		Vector3.new(-31, 0, -22),
	} do
		buildCutePlant(equipment, worldCF(player, localPos.X, 0.55, localPos.Z), math.random() < 0.5 and BLUSH or nil, 0.95)
	end

	for _, data in {
		{ -24, -27.7, "FRESHLY BAKED" },
		{ 0, -27.7, "COFFEE • GELATO • PASTRY" },
		{ 24, -27.7, "COZY EVERY DAY" },
	} do
		local art = part(shell, "WallArt", worldCF(player, data[1], 9, data[2]), Vector3.new(16, 5, 0.3), Color3.fromRGB(74, 61, 56), Enum.Material.Wood)
		surfaceText(art, data[3], Enum.NormalId.Front, CREAM)
	end

	-- Owner sign sits high above the front doors and never intersects the entrance.
	local sign = part(shell, "CafeSign", worldCF(player, 0, 15.3, 27.55), Vector3.new(28, 3.0, 0.42), COCOA, Enum.Material.Wood)
	surfaceText(sign, `{player.DisplayName}'s  ♡  AFFOGATO CAFÉ`, Enum.NormalId.Front, CREAM)

	-- Front patio gives visitors a reason to stop outside each player's café.
	local deliveryPad = part(shell, "DeliveryPickupPad", worldCF(player, -29, 0.68, 32), Vector3.new(13, 0.18, 8), Color3.fromRGB(224, 198, 156), Enum.Material.Cobblestone)
	deliveryPad.CanCollide = false
	local deliverySign = part(shell, "DeliveryPickupSign", worldCF(player, -34.5, 3.1, 34), Vector3.new(0.35, 4.6, 7), SAGE, Enum.Material.Wood)
	surfaceText(deliverySign, "📦\nDELIVERIES", Enum.NormalId.Left, CREAM)
	for stripe = -5, 5, 2 do
		local mark = part(shell, "DeliveryPadMark", worldCF(player, -29 + stripe, 0.8, 35.2), Vector3.new(0.8, 0.04, 1.2), CREAM, Enum.Material.Neon)
		mark.CanCollide = false
	end

	-- Front patio gives visitors a reason to stop outside each player's café.
	for _, x in { -20, 20 } do
		local tableTop = cylinder(shell, "PatioTable", worldCF(player, x, 2.6, 35), Vector3.new(0.32, 4.0, 4.0), CREAM, Enum.Material.Marble)
		cylinder(shell, "PatioPedestal", worldCF(player, x, 1.35, 35), Vector3.new(2.5, 0.45, 0.45), GOLD, Enum.Material.Metal)
		for _, dx in { -3, 3 } do
			part(shell, "PatioChair", worldCF(player, x + dx, 1.6, 35), Vector3.new(2, 2.5, 2), BLUSH, Enum.Material.Fabric)
		end
		buildCutePlant(shell, worldCF(player, x, 0.65, 39.5), BLUSH, 0.75)
	end

	-- Spawn marker
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CafeSpawn"
	spawn.Anchored = true
	spawn.CFrame = worldCF(player, 0, 1.1, 23)
	spawn.Size = Vector3.new(5, 1, 5)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Parent = cafe

	return cafe
end


local function buildProductPicture(parent: Instance, cf: CFrame, icon: string, caption: string, accent: Color3)
	local frame = part(parent, "ProductPictureFrame", cf, Vector3.new(6.4, 7.2, 0.45), CREAM, Enum.Material.Wood)
	frame.CanCollide = false
	local inset = part(parent, "ProductPictureInset", cf * CFrame.new(0, 0, -0.28), Vector3.new(5.7, 6.5, 0.16), accent:Lerp(CREAM, 0.55), Enum.Material.SmoothPlastic)
	inset.CanCollide = false

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 44
	gui.Parent = inset

	local art = Instance.new("TextLabel")
	art.Size = UDim2.new(1, -14, 0.64, -8)
	art.Position = UDim2.fromOffset(7, 7)
	art.BackgroundTransparency = 1
	art.Text = icon
	art.TextColor3 = COCOA
	art.Font = Enum.Font.FredokaOne
	art.TextScaled = true
	art.Parent = gui

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 0.28, 0)
	label.Position = UDim2.new(0, 8, 0.69, 0)
	label.BackgroundTransparency = 1
	label.Text = caption
	label.TextColor3 = COCOA
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	label.Parent = gui
end

local function buildScallopedAwning(parent: Instance, center: Vector3, width: number, z: number, colorA: Color3, colorB: Color3)
	local awning = part(
		parent, "StoreAwning",
		CFrame.new(center.X, center.Y + 10.7, z) * CFrame.Angles(math.rad(-8), 0, 0),
		Vector3.new(width, 0.55, 6.2),
		colorA,
		Enum.Material.Fabric
	)
	awning.CanCollide = false

	for x = -width / 2 + 2, width / 2 - 2, 4 do
		local stripe = part(
			parent, "AwningStripe",
			CFrame.new(center.X + x, center.Y + 10.62, z - 0.05) * CFrame.Angles(math.rad(-8), 0, 0),
			Vector3.new(1.7, 0.58, 5.8),
			math.floor((x + width / 2) / 4) % 2 == 0 and colorA or colorB,
			Enum.Material.Fabric
		)
		stripe.CanCollide = false
	end

	for x = -width / 2 + 1.8, width / 2 - 1.8, 3.6 do
		local scallop = part(
			parent, "AwningScallop",
			CFrame.new(center.X + x, center.Y + 9.95, z - 2.55),
			Vector3.new(1.7, 1.7, 0.65),
			math.floor((x + width / 2) / 3.6) % 2 == 0 and colorA or colorB,
			Enum.Material.Fabric
		)
		scallop.Shape = Enum.PartType.Ball
		scallop.CanCollide = false
	end
end

local function lifePrompt(root: BasePart, text: string, panel: string?, action: string?, payload: any?)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.ObjectText = "Affogato City"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	if panel then prompt:SetAttribute("OpenPanel", panel) end
	if action then prompt:SetAttribute("LifeAction", action) end
	if payload ~= nil then prompt:SetAttribute("LifePayload", tostring(payload)) end
	prompt.Parent = root
	return prompt
end

local function districtSign(parent: Instance, position: Vector3, text: string, color: Color3)
	local post = part(parent, "DistrictPost", CFrame.new(position + Vector3.new(0, 4.3, 0)), Vector3.new(0.55, 8.6, 0.55), COCOA, Enum.Material.Wood)
	local sign = part(parent, "DistrictSign", CFrame.new(position + Vector3.new(0, 8.2, 0)), Vector3.new(15, 3.2, 0.45), color, Enum.Material.Wood)
	surfaceText(sign, text, Enum.NormalId.Front, CREAM)
	for _, x in { -6.2, 6.2 } do
		local bulb = part(parent, "DistrictBulb", CFrame.new(position + Vector3.new(x, 9.6, -0.35)), Vector3.new(0.42, 0.42, 0.42), GOLD, Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
		bulb.CanCollide = false
	end
	return post
end

local function buildParkDistrict(parent: Instance)
	local park = Instance.new("Model")
	park.Name = "CityParkDistrict"
	park.Parent = parent
	local center = Vector3.new(-470, 0, 430)

	part(park, "ParkLawn", CFrame.new(center + Vector3.new(0, -0.1, 0)), Vector3.new(150, 0.4, 125), Color3.fromRGB(119, 159, 104), Enum.Material.Grass)
	local pond = cylinder(park, "DuckPond", CFrame.new(center + Vector3.new(-25, 0.25, 10)), Vector3.new(0.35, 42, 42), Color3.fromRGB(132, 198, 217), Enum.Material.Glass)
	pond.Transparency = 0.2
	pond.CanCollide = false

	-- Pond stones + ducks.
	for i = 1, 18 do
		local angle = i / 18 * math.pi * 2
		local stone = part(park, "PondStone", CFrame.new(center + Vector3.new(-25 + math.cos(angle) * 23, 0.4, 10 + math.sin(angle) * 23)), Vector3.new(3.5, 0.8, 2.5), Color3.fromRGB(190, 181, 167), Enum.Material.Rock)
		stone.Shape = Enum.PartType.Ball
		stone.CanCollide = false
	end
	for _, offset in { Vector3.new(-32, 0.8, 5), Vector3.new(-20, 0.8, 15), Vector3.new(-28, 0.8, 19) } do
		local duck = part(park, "Duck", CFrame.new(center + offset), Vector3.new(1.5, 1.0, 2.1), Color3.fromRGB(247, 231, 172), Enum.Material.SmoothPlastic)
		duck.Shape = Enum.PartType.Ball
		duck.CanCollide = false
		local head = part(park, "DuckHead", CFrame.new(center + offset + Vector3.new(0, 0.55, -0.8)), Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(247, 231, 172), Enum.Material.SmoothPlastic)
		head.Shape = Enum.PartType.Ball
		head.CanCollide = false
	end

	-- Gazebo.
	cylinder(park, "GazeboFloor", CFrame.new(center + Vector3.new(28, 0.7, -8)), Vector3.new(1.0, 20, 20), CREAM, Enum.Material.WoodPlanks)
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		part(park, "GazeboPost", CFrame.new(center + Vector3.new(28 + math.cos(angle) * 8, 5.7, -8 + math.sin(angle) * 8)), Vector3.new(0.55, 10, 0.55), CREAM, Enum.Material.Wood)
	end
	cylinder(park, "GazeboRoof", CFrame.new(center + Vector3.new(28, 11.0, -8)), Vector3.new(1.1, 22, 22), BLUSH, Enum.Material.SmoothPlastic)

	for _, pos in {
		center + Vector3.new(50, 0, 35), center + Vector3.new(50, 0, -35),
		center + Vector3.new(5, 0, 45), center + Vector3.new(5, 0, -45),
	} do buildTree(park, pos) end

	for x = -45, 45, 15 do
		local picnic = part(park, "PicnicTable", CFrame.new(center + Vector3.new(x, 1.8, -45)), Vector3.new(8, 0.5, 3), Color3.fromRGB(163, 112, 77), Enum.Material.WoodPlanks)
		part(park, "PicnicBench", CFrame.new(center + Vector3.new(x, 1.2, -48)), Vector3.new(8, 0.45, 1.4), Color3.fromRGB(163, 112, 77), Enum.Material.WoodPlanks)
	end

	districtSign(park, center + Vector3.new(0, 0, -63), "CITY PARK  🌷", SAGE)
	buildProductPicture(park, CFrame.new(center + Vector3.new(55, 7.5, 56)), "📸", "PICNIC\nPHOTO", BLUSH)
	lifePrompt(pond, "Feed the ducks", "Life", "Life/CollectSecret", "City Postcard")
end

local function buildWaterfrontDistrict(parent: Instance)
	local water = Instance.new("Model")
	water.Name = "WaterfrontDistrict"
	water.Parent = parent
	local center = Vector3.new(470, 0, 430)

	part(water, "Boardwalk", CFrame.new(center), Vector3.new(155, 1.2, 82), Color3.fromRGB(177, 131, 91), Enum.Material.WoodPlanks)
	part(water, "River", CFrame.new(center + Vector3.new(0, -0.55, 72)), Vector3.new(190, 1.0, 58), Color3.fromRGB(126, 193, 218), Enum.Material.Glass).Transparency = 0.24

	for x = -65, 65, 13 do
		part(water, "RailPost", CFrame.new(center + Vector3.new(x, 2.0, 40)), Vector3.new(0.3, 3.0, 0.3), GOLD, Enum.Material.Metal)
		local lamp = part(water, "BoardwalkLamp", CFrame.new(center + Vector3.new(x, 6.0, -27)), Vector3.new(0.22, 8, 0.22), COCOA, Enum.Material.Metal)
		local bulb = part(water, "BoardwalkGlow", CFrame.new(center + Vector3.new(x, 10.0, -27)), Vector3.new(0.75, 0.75, 0.75), Color3.fromRGB(255, 224, 160), Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
		bulb.CanCollide = false
	end
	part(water, "Rail", CFrame.new(center + Vector3.new(0, 3.4, 40)), Vector3.new(145, 0.25, 0.25), GOLD, Enum.Material.Metal)

	-- Dessert stands.
	for _, info in {
		{ -45, BLUSH, "ICE CREAM", "🍨" },
		{ -15, SAGE, "BOBA", "🧋" },
		{ 15, Color3.fromRGB(236, 213, 153), "WAFFLES", "🧇" },
		{ 45, Color3.fromRGB(215, 197, 234), "TEA", "🫖" },
	} do
		local stall = part(water, "DessertStall", CFrame.new(center + Vector3.new(info[1], 3.0, 8)), Vector3.new(16, 6, 10), info[2], Enum.Material.WoodPlanks)
		part(water, "StallTop", CFrame.new(center + Vector3.new(info[1], 6.3, 8)), Vector3.new(17, 0.5, 11), CREAM, Enum.Material.Marble)
		local sign = part(water, "StallSign", CFrame.new(center + Vector3.new(info[1], 5.5, 2.8)), Vector3.new(11, 2.1, 0.25), COCOA, Enum.Material.Wood)
		surfaceText(sign, `{info[4]} {info[3]}`, Enum.NormalId.Front, CREAM)
	end

	districtSign(water, center + Vector3.new(0, 0, -48), "RIVERSIDE  ✨", BLUSH)
	local photo = part(water, "WaterfrontPhoto", CFrame.new(center + Vector3.new(0, 7.5, 33)), Vector3.new(20, 8, 0.4), ROSE, Enum.Material.Neon)
	surfaceText(photo, "♡ AFFOGATO\nBY THE WATER ♡", Enum.NormalId.Front, WHITE)
	lifePrompt(photo, "Photo Mode", "Life", nil, nil)
end

local function buildResidentialDistrict(parent: Instance)
	local residential = Instance.new("Model")
	residential.Name = "ResidentialDistrict"
	residential.Parent = parent
	local center = Vector3.new(-470, 0, -430)

	part(
		residential,
		"NeighborhoodGround",
		CFrame.new(center + Vector3.new(0, -0.18, 0)),
		Vector3.new(170, 0.5, 136),
		Color3.fromRGB(129, 163, 109),
		Enum.Material.Grass
	)

	-- Curving-feeling neighborhood lanes instead of a dense box grid.
	part(residential, "NeighborhoodLaneA", CFrame.new(center + Vector3.new(0, 0.08, 5)), Vector3.new(150, 0.28, 18), Color3.fromRGB(184, 180, 174), Enum.Material.Pavement)
	part(residential, "NeighborhoodLaneB", CFrame.new(center + Vector3.new(0, 0.09, -42)), Vector3.new(150, 0.28, 14), Color3.fromRGB(184, 180, 174), Enum.Material.Pavement)

	local houseData = {
		{ -60, -24, BLUSH, 0 },
		{ -30, -24, SAGE, 0 },
		{  30, -24, Color3.fromRGB(224, 205, 238), 0 },
		{  60, -24, Color3.fromRGB(241, 214, 158), 0 },
		{ -48,  35, Color3.fromRGB(216, 194, 228), 180 },
		{ -16,  35, BLUSH, 180 },
		{  16,  35, SAGE, 180 },
		{  48,  35, Color3.fromRGB(235, 218, 177), 180 },
	}

	local function buildCottage(x: number, z: number, accent: Color3, yaw: number)
		local house = Instance.new("Model")
		house.Name = "Cottage"
		house.Parent = residential

		local baseCF = CFrame.new(center + Vector3.new(x, 0, z)) * CFrame.Angles(0, math.rad(yaw), 0)
		part(house, "Foundation", baseCF * CFrame.new(0, 0.55, 0), Vector3.new(24, 1.1, 20), Color3.fromRGB(215, 206, 196), Enum.Material.Cobblestone)
		part(house, "Walls", baseCF * CFrame.new(0, 7.0, 0), Vector3.new(22, 13, 18), CREAM, Enum.Material.Plaster)

		-- Peaked roof built from two wedges, so the neighborhood no longer reads as pastel blocks.
		for _, side in { -1, 1 } do
			local wedge = Instance.new("WedgePart")
			wedge.Name = "RoofSlope"
			wedge.Anchored = true
			wedge.CanCollide = true
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Color = accent
			wedge.Size = Vector3.new(12.5, 5.0, 21.0)
			wedge.CFrame = baseCF
				* CFrame.new(side * 5.8, 15.0, 0)
				* CFrame.Angles(0, side == 1 and math.rad(180) or 0, 0)
			wedge.Parent = house
		end

		local door = part(house, "Door", baseCF * CFrame.new(0, 4.0, -9.15), Vector3.new(4.2, 7.1, 0.35), Color3.fromRGB(143, 95, 70), Enum.Material.Wood)
		door.CanCollide = false

		for _, wx in { -6.3, 6.3 } do
			local window = part(house, "Window", baseCF * CFrame.new(wx, 7.1, -9.22), Vector3.new(4.7, 4.3, 0.2), GLASS, Enum.Material.Glass)
			window.Transparency = 0.38
			window.CanCollide = false
			local sill = part(house, "WindowSill", baseCF * CFrame.new(wx, 4.8, -9.38), Vector3.new(5.1, 0.35, 0.55), accent, Enum.Material.Wood)
			sill.CanCollide = false
		end

		-- Porch, mailbox, hedge and flower cluster.
		part(house, "Porch", baseCF * CFrame.new(0, 0.9, -11.2), Vector3.new(9, 0.5, 4.5), Color3.fromRGB(180, 135, 95), Enum.Material.WoodPlanks)
		part(house, "MailboxPost", baseCF * CFrame.new(-9.0, 1.5, -12.0), Vector3.new(0.28, 3.0, 0.28), COCOA, Enum.Material.Wood)
		local mailbox = part(house, "Mailbox", baseCF * CFrame.new(-9.0, 3.0, -12.0), Vector3.new(2.1, 1.2, 1.4), accent, Enum.Material.Metal)
		mailbox.CanCollide = false

		for hx = -8, 8, 4 do
			local hedge = part(house, "Hedge", baseCF * CFrame.new(hx, 1.25, 8.0), Vector3.new(3.2, 2.2, 1.8), Color3.fromRGB(105, 145, 91), Enum.Material.Grass)
			hedge.Shape = Enum.PartType.Ball
			hedge.CanCollide = false
		end

		for fx = -6, 6, 3 do
			local flower = part(house, "Flower", baseCF * CFrame.new(fx, 0.75, -12.8), Vector3.new(0.65, 0.65, 0.65), fx % 2 == 0 and BLUSH or Color3.fromRGB(246, 218, 133), Enum.Material.SmoothPlastic)
			flower.Shape = Enum.PartType.Ball
			flower.CanCollide = false
		end
	end

	for _, info in houseData do
		buildCottage(info[1], info[2], info[3], info[4])
	end

	-- Small community garden gives the neighborhood a destination.
	for gx = -2, 2 do
		for gz = -1, 1 do
			local planter = part(
				residential,
				"CommunityPlanter",
				CFrame.new(center + Vector3.new(gx * 5.2, 0.9, 61 + gz * 4.8)),
				Vector3.new(4.3, 1.4, 3.8),
				Color3.fromRGB(164, 116, 80),
				Enum.Material.WoodPlanks
			)
			planter.CanCollide = false
			for bloomIndex = 1, 3 do
				local bloom = part(
					residential,
					"GardenBloom",
					planter.CFrame * CFrame.new(-1.2 + bloomIndex * 0.8, 1.0, 0),
					Vector3.new(0.6, 0.6, 0.6),
					bloomIndex == 1 and BLUSH or bloomIndex == 2 and SAGE or Color3.fromRGB(245, 211, 123),
					Enum.Material.SmoothPlastic
				)
				bloom.Shape = Enum.PartType.Ball
				bloom.CanCollide = false
			end
		end
	end

	-- Apartment building at the far edge, not jammed into café lots.
	part(residential, "ApartmentBody", CFrame.new(center + Vector3.new(0, 11, -63)), Vector3.new(50, 22, 20), Color3.fromRGB(235, 226, 239), Enum.Material.Brick)
	part(residential, "ApartmentTrim", CFrame.new(center + Vector3.new(0, 18.5, -73.2)), Vector3.new(48, 3.2, 0.4), BLUSH, Enum.Material.SmoothPlastic)
	local lobby = part(residential, "ApartmentLobby", CFrame.new(center + Vector3.new(0, 4.8, -73.4)), Vector3.new(11, 8.6, 0.5), GLASS, Enum.Material.Glass)
	lobby.Transparency = 0.32
	lobby.CanCollide = false
	local sign = part(residential, "ApartmentSign", CFrame.new(center + Vector3.new(0, 15.0, -73.45)), Vector3.new(25, 3.2, 0.3), COCOA, Enum.Material.Wood)
	surfaceText(sign, "CITY APARTMENTS  🏠", Enum.NormalId.Front, CREAM)
	lifePrompt(sign, "Apartment", "Life", "Life/BuyApartment", nil)

	districtSign(residential, center + Vector3.new(0, 0, 70), "RESIDENTIAL  🏠", Color3.fromRGB(221, 195, 236))
end

local function buildDowntownDistrict(parent: Instance)
	local downtown = Instance.new("Model")
	downtown.Name = "DowntownDistrict"
	downtown.Parent = parent
	local center = Vector3.new(470, 0, -430)
	part(downtown, "DowntownGround", CFrame.new(center + Vector3.new(0, -0.1, 0)), Vector3.new(165, 0.4, 135), Color3.fromRGB(211, 207, 201), Enum.Material.Cobblestone)

	local buildingInfo = {
		{ -55, -30, 25, 28, BLUSH, "STYLE BOUTIQUE", "👗" },
		{ -18, -30, 29, 34, SAGE, "ARCADE", "🕹️" },
		{ 20, -30, 27, 30, Color3.fromRGB(225, 205, 239), "RARE DECOR", "💎" },
		{ 55, -30, 24, 26, Color3.fromRGB(241, 213, 151), "CITY BANK", "🏦" },
	}
	for _, info in buildingInfo do
		part(downtown, "ShopBuilding", CFrame.new(center + Vector3.new(info[1], info[4] / 2, info[2])), Vector3.new(info[3], info[4], 28), CREAM, Enum.Material.Brick)
		part(downtown, "ShopTrim", CFrame.new(center + Vector3.new(info[1], info[4] - 2, info[2] - 14.2)), Vector3.new(info[3] + 1, 3.0, 0.4), info[5], Enum.Material.Neon)
		local sign = part(downtown, "ShopSign", CFrame.new(center + Vector3.new(info[1], 11.0, info[2] - 14.3)), Vector3.new(info[3] - 5, 3.0, 0.3), COCOA, Enum.Material.Wood)
		surfaceText(sign, `{info[7]} {info[6]}`, Enum.NormalId.Front, CREAM)
		buildProductPicture(downtown, CFrame.new(center + Vector3.new(info[1], 18.0, info[2] - 14.55)), info[7], info[6], info[5])
	end

	-- Transit stop / little tram.
	local tram = part(downtown, "CityTram", CFrame.new(center + Vector3.new(0, 3.8, 38)), Vector3.new(30, 6.5, 10), Color3.fromRGB(238, 174, 194), Enum.Material.Metal)
	for _, x in { -11, -4, 4, 11 } do
		local window = part(downtown, "TramWindow", CFrame.new(center + Vector3.new(x, 4.6, 32.9)), Vector3.new(5, 2.8, 0.2), GLASS, Enum.Material.Glass)
		window.Transparency = 0.35
	end
	for _, x in { -10, 10 } do
		local wheel = cylinder(downtown, "TramWheel", CFrame.new(center + Vector3.new(x, 0.7, 34)) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.1, 2.5, 2.5), COCOA, Enum.Material.Metal)
		wheel.CanCollide = false
	end
	lifePrompt(tram, "Ride to Central Plaza", nil, "Life/Transit", "Central Plaza")
	districtSign(downtown, center + Vector3.new(0, 0, 62), "DOWNTOWN  🏙️", BLUSH)
end

local function buildFestivalSquare(parent: Instance)
	local square = Instance.new("Model")
	square.Name = "FestivalSquare"
	square.Parent = parent
	local center = Vector3.new(0, 0, 520)
	part(square, "SquareFloor", CFrame.new(center), Vector3.new(150, 1.0, 110), Color3.fromRGB(235, 224, 211), Enum.Material.Cobblestone)
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		local stallPos = center + Vector3.new(math.cos(angle) * 52, 0, math.sin(angle) * 34)
		local stall = part(square, "FestivalStall", CFrame.new(stallPos + Vector3.new(0, 3, 0)), Vector3.new(14, 6, 10), i % 2 == 0 and BLUSH or SAGE, Enum.Material.WoodPlanks)
		part(square, "FestivalCanopy", CFrame.new(stallPos + Vector3.new(0, 6.5, 0)), Vector3.new(16, 0.5, 11), i % 2 == 0 and CREAM or Color3.fromRGB(246, 211, 220), Enum.Material.Fabric)
	end
	local stage = part(square, "FestivalStage", CFrame.new(center + Vector3.new(0, 2, 0)), Vector3.new(32, 4, 20), Color3.fromRGB(137, 92, 69), Enum.Material.WoodPlanks)
	local stageSign = part(square, "StageSign", CFrame.new(center + Vector3.new(0, 11, 9.8)), Vector3.new(26, 5.0, 0.4), ROSE, Enum.Material.Neon)
	surfaceText(stageSign, "AFFOGATO\nFESTIVAL STAGE", Enum.NormalId.Front, WHITE)
	districtSign(square, center + Vector3.new(0, 0, -60), "FESTIVAL SQUARE  🎪", ROSE)
	lifePrompt(stage, "City Challenge", "Life", nil, nil)
end

local function buildShoppingStreet(parent: Instance)
	local street = Instance.new("Model")
	street.Name = "ShoppingStreet"
	street.Parent = parent
	local center = Vector3.new(0, 0, -520)
	part(street, "StreetWalk", CFrame.new(center), Vector3.new(175, 1.0, 90), Color3.fromRGB(229, 217, 204), Enum.Material.Cobblestone)

	local names = {
		{ -65, "UNIFORMS", "👕", BLUSH },
		{ -38, "PETS", "🐱", SAGE },
		{ -11, "PACKAGING", "🎁", Color3.fromRGB(238, 214, 154) },
		{ 16, "PHOTO", "📸", Color3.fromRGB(218, 201, 239) },
		{ 43, "MUSIC", "🎵", Color3.fromRGB(196, 215, 237) },
		{ 70, "COLLECTIBLES", "✨", BLUSH },
	}
	for _, info in names do
		local shop = part(street, "MicroShop", CFrame.new(center + Vector3.new(info[1], 5.5, 0)), Vector3.new(22, 11, 28), CREAM, Enum.Material.Brick)
		buildScallopedAwning(street, center + Vector3.new(info[1], 0, 0), 19, -14.3 + center.Z, info[4], CREAM)
		local sign = part(street, "MicroSign", CFrame.new(center + Vector3.new(info[1], 8.0, -14.3)), Vector3.new(16, 2.4, 0.3), COCOA, Enum.Material.Wood)
		surfaceText(sign, `{info[3]} {info[2]}`, Enum.NormalId.Front, CREAM)
		lifePrompt(shop, info[2], "Life", nil, nil)
	end
	districtSign(street, center + Vector3.new(0, 0, 48), "SHOPPING STREET  🎀", SAGE)
end

local function buildTraffic(parent: Instance)
	local traffic = Instance.new("Folder")
	traffic.Name = "Traffic"
	traffic.Parent = parent

	-- Cute, compact city vehicles. They are intentionally decorative/non-colliding
	-- so traffic can never shove players or block café entrances.
	local function vehiclePart(
		model: Model,
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?,
		shape: Enum.PartType?
	): BasePart
		local value = Instance.new("Part")
		value.Name = name
		value.Anchored = true
		value.CanCollide = false
		value.CanTouch = false
		value.CanQuery = false
		value.Size = size
		value.CFrame = offset
		value.Color = color
		value.Material = material or Enum.Material.SmoothPlastic
		value.Shape = shape or Enum.PartType.Block
		value.Parent = model
		return value
	end

	local function makeWheel(model: Model, offset: Vector3, scale: number)
		local tire = vehiclePart(
			model,
			"Wheel",
			Vector3.new(0.72 * scale, 1.55 * scale, 1.55 * scale),
			CFrame.new(offset) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(55, 52, 51),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)

		local hub = vehiclePart(
			model,
			"Hubcap",
			Vector3.new(0.76 * scale, 0.72 * scale, 0.72 * scale),
			tire.CFrame,
			Color3.fromRGB(216, 204, 190),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		return tire, hub
	end

	local function buildVehicle(kind: string, color: Color3): Model
		local model = Instance.new("Model")
		model.Name = kind
		model.Parent = traffic

		local scale = kind == "Scooter" and 0.62 or kind == "Van" and 1.10 or 1
		local bodyLength = kind == "Van" and 9.5 or 7.7
		local bodyWidth = kind == "Scooter" and 1.8 or 4.4
		local bodyHeight = kind == "Scooter" and 1.1 or 2.15

		local root = vehiclePart(
			model,
			"Root",
			Vector3.new(bodyLength * scale, bodyHeight * scale, bodyWidth * scale),
			CFrame.new(),
			color,
			Enum.Material.SmoothPlastic
		)
		root.Transparency = 1
		model.PrimaryPart = root

		if kind == "Scooter" then
			local deck = vehiclePart(
				model, "ScooterDeck",
				Vector3.new(4.0 * scale, 0.45 * scale, 1.25 * scale),
				CFrame.new(0, 0.05, 0),
				color, Enum.Material.Metal
			)
			vehiclePart(
				model, "FrontStem",
				Vector3.new(0.22 * scale, 3.2 * scale, 0.22 * scale),
				CFrame.new(1.55 * scale, 1.35 * scale, 0),
				Color3.fromRGB(205, 177, 110), Enum.Material.Metal
			)
			vehiclePart(
				model, "Handlebar",
				Vector3.new(0.28 * scale, 0.28 * scale, 2.2 * scale),
				CFrame.new(1.55 * scale, 2.88 * scale, 0),
				Color3.fromRGB(205, 177, 110), Enum.Material.Metal
			)
			vehiclePart(
				model, "SeatStem",
				Vector3.new(0.20 * scale, 1.55 * scale, 0.20 * scale),
				CFrame.new(-0.65 * scale, 1.08 * scale, 0),
				Color3.fromRGB(83, 72, 67), Enum.Material.Metal
			)
			local seat = vehiclePart(
				model, "Seat",
				Vector3.new(1.55 * scale, 0.42 * scale, 1.25 * scale),
				CFrame.new(-0.72 * scale, 1.88 * scale, 0),
				Color3.fromRGB(92, 76, 69), Enum.Material.Fabric
			)
			seat.Shape = Enum.PartType.Ball

			makeWheel(model, Vector3.new(-1.55 * scale, -0.45 * scale, 0), scale)
			makeWheel(model, Vector3.new(1.62 * scale, -0.45 * scale, 0), scale)

			local headlight = vehiclePart(
				model, "Headlight",
				Vector3.new(0.42 * scale, 0.42 * scale, 0.42 * scale),
				CFrame.new(1.88 * scale, 1.92 * scale, 0),
				Color3.fromRGB(255, 232, 166), Enum.Material.Neon, Enum.PartType.Ball
			)
			headlight.Shape = Enum.PartType.Ball
		else
			-- Lower rounded body.
			local lower = vehiclePart(
				model, "Body",
				Vector3.new(bodyLength * scale, 1.75 * scale, bodyWidth * scale),
				CFrame.new(0, 0.2 * scale, 0),
				color, Enum.Material.SmoothPlastic
			)

			-- Front/rear bubble bumpers soften the silhouette.
			for _, x in { -bodyLength * 0.46, bodyLength * 0.46 } do
				local bumper = vehiclePart(
					model, "RoundedBumper",
					Vector3.new(1.35 * scale, 1.45 * scale, (bodyWidth - 0.25) * scale),
					CFrame.new(x * scale, 0.2 * scale, 0),
					color:Lerp(Color3.new(1, 1, 1), 0.05),
					Enum.Material.SmoothPlastic,
					Enum.PartType.Ball
				)
				bumper.Shape = Enum.PartType.Ball
			end

			local cabinLength = kind == "Van" and 5.9 or 4.5
			local cabin = vehiclePart(
				model, "Cabin",
				Vector3.new(cabinLength * scale, 2.1 * scale, (bodyWidth - 0.45) * scale),
				CFrame.new(kind == "Van" and -0.35 * scale or -0.2 * scale, 1.75 * scale, 0),
				Color3.fromRGB(218, 237, 240),
				Enum.Material.Glass
			)
			cabin.Transparency = 0.22

			-- Roof cap.
			vehiclePart(
				model, "Roof",
				Vector3.new((cabinLength + 0.45) * scale, 0.30 * scale, (bodyWidth - 0.1) * scale),
				CFrame.new(kind == "Van" and -0.35 * scale or -0.2 * scale, 2.88 * scale, 0),
				CREAM, Enum.Material.SmoothPlastic
			)

			-- Windshield/front glass detail.
			local windshieldX = bodyLength * 0.22 * scale
			vehiclePart(
				model, "Windshield",
				Vector3.new(0.18 * scale, 1.45 * scale, (bodyWidth - 0.85) * scale),
				CFrame.new(windshieldX, 1.72 * scale, 0),
				Color3.fromRGB(145, 195, 207), Enum.Material.Glass
			).Transparency = 0.18

			-- Mirrors.
			for _, z in { -bodyWidth * 0.54, bodyWidth * 0.54 } do
				local mirror = vehiclePart(
					model, "Mirror",
					Vector3.new(0.45 * scale, 0.45 * scale, 0.32 * scale),
					CFrame.new(bodyLength * 0.12 * scale, 1.48 * scale, z * scale),
					Color3.fromRGB(230, 219, 206),
					Enum.Material.Metal,
					Enum.PartType.Ball
				)
				mirror.Shape = Enum.PartType.Ball
			end

			-- Wheels sit at road height.
			for _, x in { -bodyLength * 0.31, bodyLength * 0.31 } do
				for _, z in { -bodyWidth * 0.51, bodyWidth * 0.51 } do
					makeWheel(model, Vector3.new(x * scale, -0.86 * scale, z * scale), scale)
				end
			end

			-- Headlights/taillights.
			for _, z in { -bodyWidth * 0.30, bodyWidth * 0.30 } do
				local head = vehiclePart(
					model, "Headlight",
					Vector3.new(0.30 * scale, 0.50 * scale, 0.72 * scale),
					CFrame.new(bodyLength * 0.51 * scale, 0.32 * scale, z * scale),
					Color3.fromRGB(255, 236, 175), Enum.Material.Neon
				)
				local tail = vehiclePart(
					model, "Taillight",
					Vector3.new(0.30 * scale, 0.42 * scale, 0.62 * scale),
					CFrame.new(-bodyLength * 0.51 * scale, 0.35 * scale, z * scale),
					Color3.fromRGB(234, 111, 124), Enum.Material.Neon
				)
			end

			-- Cute plate and tiny café decal-style badge.
			local plate = vehiclePart(
				model, "Plate",
				Vector3.new(0.12 * scale, 0.58 * scale, 1.55 * scale),
				CFrame.new(-bodyLength * 0.515 * scale, -0.05 * scale, 0),
				CREAM, Enum.Material.SmoothPlastic
			)
			surfaceText(plate, "AFF ♡", Enum.NormalId.Left, COCOA)

			if kind == "Van" then
				local badge = vehiclePart(
					model, "DeliveryBadge",
					Vector3.new(0.10 * scale, 1.65 * scale, 2.9 * scale),
					CFrame.new(-0.75 * scale, 0.58 * scale, -bodyWidth * 0.515 * scale),
					BLUSH, Enum.Material.SmoothPlastic
				)
				surfaceText(badge, "CAFÉ\nDELIVERY", Enum.NormalId.Front, WHITE)
			end
		end

		return model
	end

	-- Routes use actual lane centers. MainRoadEW is z=-23..23, MainRoadNS
	-- is x=-23..23; outer boulevards are centered at +/-430 and +/-470.
	-- Keeping these positions explicit prevents decorative traffic drifting into grass.
	local routes = {
		-- Main east/west road.
		{ from = CFrame.new(-590, 1.65, -9), to = CFrame.new(590, 1.65, -9), yaw = 0, kind = "Car", color = Color3.fromRGB(239, 177, 197), seconds = 54 },
		{ from = CFrame.new(590, 1.65, 9), to = CFrame.new(-590, 1.65, 9), yaw = 180, kind = "Car", color = Color3.fromRGB(172, 205, 168), seconds = 57 },

		-- Main north/south road.
		{ from = CFrame.new(-9, 1.65, 590), to = CFrame.new(-9, 1.65, -590), yaw = 90, kind = "Van", color = Color3.fromRGB(213, 196, 232), seconds = 58 },
		{ from = CFrame.new(9, 1.65, -590), to = CFrame.new(9, 1.65, 590), yaw = -90, kind = "Car", color = Color3.fromRGB(242, 210, 142), seconds = 56 },

		-- Outer north/south boulevards.
		{ from = CFrame.new(-500, 1.65, -424), to = CFrame.new(500, 1.65, -424), yaw = 0, kind = "Van", color = Color3.fromRGB(237, 189, 203), seconds = 51 },
		{ from = CFrame.new(500, 1.65, 424), to = CFrame.new(-500, 1.65, 424), yaw = 180, kind = "Car", color = Color3.fromRGB(177, 207, 190), seconds = 52 },

		-- A couple of little scooters, still inside the main-road lanes.
		{ from = CFrame.new(-560, 1.15, -14), to = CFrame.new(560, 1.15, -14), yaw = 0, kind = "Scooter", color = Color3.fromRGB(246, 191, 207), seconds = 43 },
		{ from = CFrame.new(14, 1.15, 560), to = CFrame.new(14, 1.15, -560), yaw = 90, kind = "Scooter", color = Color3.fromRGB(201, 219, 169), seconds = 45 },
	}

	local function placeModel(model: Model, cf: CFrame)
		if model.PrimaryPart then
			model:PivotTo(cf)
		end
	end

	for routeIndex, route in routes do
		local model = buildVehicle(route.kind, route.color)
		model.Name = `Traffic_{routeIndex}_{route.kind}`

		local orientation = CFrame.Angles(0, math.rad(route.yaw), 0)
		local from = route.from * orientation
		local to = route.to * orientation

		task.spawn(function()
			-- Spread vehicles across the city instead of spawning as a clump.
			task.wait((routeIndex - 1) * 1.35)
			while model.Parent do
				local duration = route.seconds
				local started = os.clock()
				while model.Parent do
					local elapsed = os.clock() - started
					if elapsed >= duration then break end

					local alpha = math.clamp(elapsed / duration, 0, 1)
					placeModel(model, from:Lerp(to, alpha))
					task.wait(0.06)
				end

				-- Despawn-like reset occurs at road edge, outside the active town center.
				placeModel(model, from)
				task.wait(1.1)
			end
		end)
	end
end

local DISTRICT_POINTS = {
	["Central Plaza"] = CFrame.new(0, 4, 20),
	["Bakery Row"] = CFrame.new(108, 4, -75),
	["Downtown"] = CFrame.new(470, 4, -365),
	["Riverside"] = CFrame.new(470, 4, 375),
	["Residential"] = CFrame.new(-470, 4, -365),
	["Shopping Street"] = CFrame.new(0, 4, -475),
	["Festival Square"] = CFrame.new(0, 4, 475),
	["City Park"] = CFrame.new(-470, 4, 375),
}

function WorldService.TeleportDistrict(player: Player, district: string): boolean
	local target = DISTRICT_POINTS[district]
	local character = player.Character
	if not target or not character then return false end
	character:PivotTo(target)
	return true
end

local function buildStoryNPC(parent: Instance, name: string, position: Vector3, outfit: Color3, dialogue: string)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent

	local root = part(model, "Root", CFrame.new(position + Vector3.new(0, 2.5, 0)), Vector3.new(1.8, 3.2, 1.1), outfit, Enum.Material.Fabric)
	root.CanCollide = false
	model.PrimaryPart = root

	local head = part(model, "Head", CFrame.new(position + Vector3.new(0, 4.7, 0)), Vector3.new(1.7, 1.7, 1.7), Color3.fromRGB(220, 180, 153), Enum.Material.SmoothPlastic)
	head.Shape = Enum.PartType.Ball
	head.CanCollide = false

	local hair = part(model, "Hair", CFrame.new(position + Vector3.new(0, 5.35, 0.05)), Vector3.new(1.85, 0.9, 1.75), Color3.fromRGB(93, 66, 53), Enum.Material.SmoothPlastic)
	hair.Shape = Enum.PartType.Ball
	hair.CanCollide = false

	billboard(head, name, Vector3.new(0, 2.0, 0))
	local prompt = lifePrompt(root, "Talk", "Life", nil, nil)
	prompt.ObjectText = dialogue
end

local function buildRivalCafe(parent: Instance)
	local rival = Instance.new("Model")
	rival.Name = "RivalCafe"
	rival.Parent = parent
	local center = Vector3.new(390, 0, -430)

	part(rival, "Floor", CFrame.new(center + Vector3.new(0, 0.6, 0)), Vector3.new(46, 1.2, 40), Color3.fromRGB(220, 211, 199), Enum.Material.Marble)
	part(rival, "Back", CFrame.new(center + Vector3.new(0, 9, 19)), Vector3.new(46, 18, 1), Color3.fromRGB(226, 214, 235), Enum.Material.Plaster)
	part(rival, "Roof", CFrame.new(center + Vector3.new(0, 18, 0)), Vector3.new(46, 1, 40), Color3.fromRGB(155, 119, 181), Enum.Material.SmoothPlastic)
	for _, x in { -22, 22 } do
		part(rival, "Post", CFrame.new(center + Vector3.new(x, 8, -19)), Vector3.new(1.3, 16, 1.3), CREAM, Enum.Material.Marble)
	end
	local sign = part(rival, "Sign", CFrame.new(center + Vector3.new(0, 13.5, -19.8)), Vector3.new(28, 4.4, 0.35), Color3.fromRGB(89, 69, 100), Enum.Material.Neon)
	surfaceText(sign, "MOONBEAN CAFÉ\nYOUR FRIENDLY RIVAL", Enum.NormalId.Front, WHITE)
	buildProductPicture(rival, CFrame.new(center + Vector3.new(-12, 8, 18.2)), "🌙", "RIVAL", Color3.fromRGB(206, 190, 231))
	buildProductPicture(rival, CFrame.new(center + Vector3.new(12, 8, 18.2)), "🏆", "BEAT\nTODAY", GOLD)
	buildStoryNPC(rival, "Luna", center + Vector3.new(0, 0, -8), Color3.fromRGB(195, 178, 223), "Rival Owner")
end

local function buildLifeWorld(parent: Instance)
	buildParkDistrict(parent)
	buildWaterfrontDistrict(parent)
	buildResidentialDistrict(parent)
	buildDowntownDistrict(parent)
	buildFestivalSquare(parent)
	buildShoppingStreet(parent)
	buildTraffic(parent)
	buildRivalCafe(parent)

	buildStoryNPC(parent, "Mira", Vector3.new(-108, 0, -68), BLUSH, "Market Owner")
	buildStoryNPC(parent, "Celeste", Vector3.new(-108, 0, 72), SAGE, "Decorator")
	buildStoryNPC(parent, "Chef Ren", Vector3.new(108, 0, -72), Color3.fromRGB(238, 213, 154), "Pastry Chef")
	buildStoryNPC(parent, "Theo Critic", Vector3.new(18, 0, 50), Color3.fromRGB(205, 196, 225), "Food Critic")
end

function WorldService.AddCustomerCompanions(player: Player, leader: Model, count: number, customerType: string, orderId: number)
	local root = leader.PrimaryPart
	if not root then return end
	local palette = { BLUSH, SAGE, Color3.fromRGB(223, 204, 238), Color3.fromRGB(242, 218, 166) }

	for index = 1, math.clamp(count, 0, 4) do
		local companion = Instance.new("Model")
		companion.Name = `Companion_{index}`
		companion.Parent = leader

		local side = index % 2 == 0 and 1 or -1
		local row = math.floor((index - 1) / 2)
		local offset = Vector3.new(side * (2.0 + row * 0.4), 0.1, 1.0 + row * 1.3)

		local body = Instance.new("Part")
		body.Name = "Body"
		body.Size = Vector3.new(1.8, 2.5, 1.1)
		body.Color = palette[(index - 1) % #palette + 1]
		body.Material = Enum.Material.Fabric
		body.CanCollide = false
		body.Massless = true
		body.CFrame = root.CFrame * CFrame.new(offset + Vector3.new(0, 1.6, 0))
		body.Parent = companion
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = body
		weld.Parent = body

		local head = Instance.new("Part")
		head.Name = "Head"
		head.Size = Vector3.new(1.5, 1.5, 1.5)
		head.Shape = Enum.PartType.Ball
		head.Color = index % 2 == 0 and Color3.fromRGB(225, 188, 164) or Color3.fromRGB(194, 145, 113)
		head.Material = Enum.Material.SmoothPlastic
		head.CanCollide = false
		head.Massless = true
		head.CFrame = root.CFrame * CFrame.new(offset + Vector3.new(0, 3.6, 0))
		head.Parent = companion
		local headWeld = Instance.new("WeldConstraint")
		headWeld.Part0 = root
		headWeld.Part1 = head
		headWeld.Parent = head

		local hair = Instance.new("Part")
		hair.Name = "Hair"
		hair.Size = Vector3.new(1.6, 0.75, 1.55)
		hair.Shape = Enum.PartType.Ball
		hair.Color = index % 2 == 0 and Color3.fromRGB(91, 68, 57) or Color3.fromRGB(174, 124, 84)
		hair.CanCollide = false
		hair.Massless = true
		hair.CFrame = root.CFrame * CFrame.new(offset + Vector3.new(0, 4.05, 0.05))
		hair.Parent = companion
		local hairWeld = Instance.new("WeldConstraint")
		hairWeld.Part0 = root
		hairWeld.Part1 = hair
		hairWeld.Parent = hair

		if workspace:GetAttribute("AffogatoEventId") == "BirthdayParty" and addPartyHat then
			-- addPartyHat expects a model containing a Head. Companion is welded,
			-- so the hat follows the group naturally.
			addPartyHat(companion)
		end
	end
end

function WorldService.CreateDirtyDishes(player: Player, seatIndex: number?)
	local cafe = WorldService.GetCafe(player)
	if not cafe or not seatIndex then return end
	local seats = cafe:FindFirstChild("CustomerSeats")
	if not seats then return end
	local seat: Seat? = nil
	for _, child in seats:GetChildren() do
		if child:IsA("Seat") and child:GetAttribute("SeatIndex") == seatIndex then
			seat = child
			break
		end
	end
	if not seat then return end

	local dirty = cafe:FindFirstChild("DirtyDishes")
	if not dirty then
		dirty = Instance.new("Folder")
		dirty.Name = "DirtyDishes"
		dirty.Parent = cafe
	end

	local dish = cylinder(dirty, `Dish_{seatIndex}_{os.time()}`, CFrame.new(seat.Position + Vector3.new(2.1, 2.25, 0)), Vector3.new(0.15, 1.8, 1.8), CREAM, Enum.Material.Marble)
	dish.CanCollide = false
	dish:SetAttribute("OwnerUserId", player.UserId)
	local cup = cylinder(dirty, `Cup_{dish.Name}`, CFrame.new(seat.Position + Vector3.new(2.1, 2.75, 0)), Vector3.new(0.8, 0.72, 0.72), Color3.fromRGB(229, 220, 208), Enum.Material.SmoothPlastic)
	cup.CanCollide = false
	local napkin = part(dirty, `Mess_{dish.Name}_Napkin`, CFrame.new(seat.Position + Vector3.new(1.25, 2.32, 0.75)) * CFrame.Angles(0, math.rad(18), math.rad(7)), Vector3.new(1.2, 0.05, 0.9), Color3.fromRGB(247, 239, 225), Enum.Material.Fabric)
	napkin.CanCollide = false
	for index = 1, 7 do
		local angle = index * 2.39
		local crumb = part(dirty, `Mess_{dish.Name}_Crumb`, CFrame.new(seat.Position + Vector3.new(2.1 + math.cos(angle) * 1.05, 2.38, math.sin(angle) * 0.85)), Vector3.new(0.13, 0.09, 0.13), Color3.fromRGB(139, 92, 54), Enum.Material.SmoothPlastic)
		crumb.Shape = Enum.PartType.Ball
		crumb.CanCollide = false
	end
	if math.random() < 0.4 then
		local spill = cylinder(dirty, `Mess_{dish.Name}_Spill`, CFrame.new(seat.Position + Vector3.new(2.7, 2.36, -0.7)), Vector3.new(0.035, 1.5, 1.1), Color3.fromRGB(133, 88, 61), Enum.Material.SmoothPlastic)
		spill.Transparency = 0.25
		spill.CanCollide = false
	end
	billboard(dish, `🫧 DIRTY • TABLE {seat:GetAttribute("TableNumber") or seatIndex}`, Vector3.new(0, 2.2, 0))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Clear Table"
	prompt.ObjectText = "Dirty Dishes"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OwnerUserId", player.UserId)
	prompt:SetAttribute("LifeAction", "Life/CleanDishes")
	prompt:SetAttribute("LifePayload", dish.Name)
	prompt.Parent = dish
end

function WorldService.CleanDishes(player: Player, dishName: string): boolean
	local cafe = WorldService.GetCafe(player)
	local dirty = cafe and cafe:FindFirstChild("DirtyDishes")
	if not dirty then return false end
	local dish = dirty:FindFirstChild(dishName)
	if not dish then return false end
	local cup = dirty:FindFirstChild(`Cup_{dishName}`)
	if cup then cup:Destroy() end
	for _, visual in dirty:GetChildren() do
		if string.find(visual.Name, `Mess_{dishName}_`, 1, true) == 1 then visual:Destroy() end
	end
	dish:Destroy()
	local seatIndex = tonumber(string.match(dishName, "^Dish_(%d+)_"))
	local seats = cafe and cafe:FindFirstChild("CustomerSeats")
	if seatIndex and seats then
		for _, seat in seats:GetChildren() do
			if seat:IsA("Seat") and seat:GetAttribute("SeatIndex") == seatIndex then
				seat:SetAttribute("Cleanliness", 100)
				break
			end
		end
	end
	return true
end

function WorldService.CleanAnyDish(player: Player): boolean
	local cafe = WorldService.GetCafe(player)
	local dirty = cafe and cafe:FindFirstChild("DirtyDishes")
	if not dirty then return false end
	for _, child in dirty:GetChildren() do
		if child:IsA("BasePart") and string.match(child.Name, "^Dish_") then
			local cup = dirty:FindFirstChild(`Cup_{child.Name}`)
			if cup then cup:Destroy() end
			for _, visual in dirty:GetChildren() do
				if string.find(visual.Name, `Mess_{child.Name}_`, 1, true) == 1 then visual:Destroy() end
			end
			child:Destroy()

			local seats = cafe and cafe:FindFirstChild("CustomerSeats")
			if seats then
				for _, seat in seats:GetChildren() do
					if seat:IsA("Seat") then
						seat:SetAttribute("Cleanliness", math.min(100, (seat:GetAttribute("Cleanliness") or 100) + 12))
					end
				end
			end
			return true
		end
	end
	return false
end

function WorldService.GetTableNumber(player: Player, seatIndex: number?): number?
	if not seatIndex then return nil end
	local cafe = WorldService.GetCafe(player)
	local seats = cafe and cafe:FindFirstChild("CustomerSeats")
	if not seats then return nil end
	for _, seat in seats:GetChildren() do
		if seat:IsA("Seat") and seat:GetAttribute("SeatIndex") == seatIndex then
			return tonumber(seat:GetAttribute("TableNumber"))
		end
	end
	return nil
end

function WorldService.PeekDirtyTable(player: Player): number?
	local cafe = WorldService.GetCafe(player)
	local dirty = cafe and cafe:FindFirstChild("DirtyDishes")
	if not dirty then return nil end
	for _, child in dirty:GetChildren() do
		local seatIndex = child:IsA("BasePart") and tonumber(string.match(child.Name, "^Dish_(%d+)_")) or nil
		if seatIndex then return WorldService.GetTableNumber(player, seatIndex) end
	end
	return nil
end

function WorldService.StaffChatBubble(player: Player, staffId: string, text: string)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	local root = model and model:IsA("Model") and model.PrimaryPart
	if not root then return end

	local existing = root:FindFirstChild("StaffChat")
	if existing then existing:Destroy() end

	local gui = Instance.new("BillboardGui")
	gui.Name = "StaffChat"
	gui.Size = UDim2.fromOffset(170, 44)
	gui.StudsOffset = Vector3.new(0, 5.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 34
	gui.Parent = root

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = CREAM
	label.BackgroundTransparency = 0.04
	label.TextColor3 = COCOA
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 13)

	task.delay(3.5, function()
		if gui.Parent then gui:Destroy() end
	end)
end

function WorldService.StaffCarryProp(player: Player, staffId: string, kind: string, seconds: number?)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	if not model or not model:IsA("Model") then return end
	local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then return end

	local old = model:FindFirstChild("StaffCarryProp")
	if old then old:Destroy() end

	local prop = Instance.new("Part")
	prop.Name = "StaffCarryProp"
	prop.Size = kind == "Tray" and Vector3.new(2.2, 0.16, 1.6)
		or kind == "Broom" and Vector3.new(0.16, 3.8, 0.16)
		or kind == "Box" and Vector3.new(1.8, 1.8, 1.8)
		or Vector3.new(0.8, 1.0, 0.8)
	prop.Color = kind == "Tray" and Color3.fromRGB(132, 91, 67)
		or kind == "Broom" and Color3.fromRGB(177, 129, 83)
		or kind == "Box" and Color3.fromRGB(184, 132, 84)
		or CREAM
	prop.Material = kind == "Tray" and Enum.Material.Wood
		or kind == "Broom" and Enum.Material.Wood
		or kind == "Box" and Enum.Material.WoodPlanks
		or Enum.Material.SmoothPlastic
	prop.CanCollide = false
	prop.Massless = true
	prop.CFrame = hand.CFrame * CFrame.new(0, -0.65, -0.45)
	prop.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = prop
	weld.Parent = prop
	task.delay(seconds or 3, function()
		if prop.Parent then prop:Destroy() end
	end)
end

function WorldService.RefreshFeatures(player: Player, profile)
	local cafe = WorldService.GetCafe(player)
	if not cafe or not profile or not profile.features then return end
	local old = cafe:FindFirstChild("LifestyleFeatures")
	if old then old:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "LifestyleFeatures"
	folder.Parent = cafe
	local f = profile.features

	-- Physical tip jar fills visually and can be collected directly in the café.
	local jar = cylinder(
		folder, "PhysicalTipJar",
		worldCF(player, 6.8, 5.45, -4.0),
		Vector3.new(1.65, 1.25, 1.25),
		Color3.fromRGB(222, 235, 233),
		Enum.Material.Glass
	)
	jar.Transparency = 0.38
	jar.CanCollide = false
	local jarLid = cylinder(folder, "TipJarLid", worldCF(player, 7.63, 5.45, -4.0), Vector3.new(0.16, 1.28, 1.28), GOLD, Enum.Material.Metal)
	jarLid.CanCollide = false
	billboard(jar, `💰 TIPS\n${f.tipJar or 0}`, Vector3.new(0, 2.1, 0))
	lifePrompt(jar, "Collect Tips", nil, "Life/ClaimTipJar", nil)

	-- Stockroom / fridge / freezer.
	local stockroom = part(folder, "Stockroom", worldCF(player, -30, 4.5, -21), Vector3.new(13, 8, 10), Color3.fromRGB(224, 214, 199), Enum.Material.WoodPlanks)
	for shelfY = 2.0, 6.5, 2.25 do
		part(folder, "StockShelf", worldCF(player, -30, shelfY, -16.2), Vector3.new(11, 0.25, 2), Color3.fromRGB(157, 108, 78), Enum.Material.WoodPlanks)
		for x = -34, -26, 2 do
			local jar = cylinder(folder, "StockJar", worldCF(player, x, shelfY + 0.7, -16.2), Vector3.new(1.0, 0.75, 0.75), x % 4 == 0 and BLUSH or SAGE, Enum.Material.Glass)
			jar.Transparency = 0.18
			jar.CanCollide = false
		end
	end
	local fridge = part(folder, "Fridge", worldCF(player, -35, 5.0, -22), Vector3.new(5, 8, 4), Color3.fromRGB(213, 221, 221), Enum.Material.Metal)
	local freezer = part(folder, "Freezer", worldCF(player, -25, 5.0, -22), Vector3.new(5, 8, 4), Color3.fromRGB(223, 212, 234), Enum.Material.Metal)
	lifePrompt(fridge, "Open Fridge", "Inventory", nil, nil)
	lifePrompt(freezer, "Open Freezer", "Inventory", nil, nil)

	-- Staff room and office.
	part(folder, "BreakRoomRug", worldCF(player, 29, 1.2, -21), Vector3.new(12, 0.08, 8), Color3.fromRGB(237, 204, 215), Enum.Material.Fabric)
	part(folder, "BreakSofa", worldCF(player, 29, 2.0, -23), Vector3.new(9, 2, 3), CREAM, Enum.Material.Fabric)
	part(folder, "OfficeDesk", worldCF(player, 29, 2.8, -17), Vector3.new(9, 4, 3), Color3.fromRGB(151, 103, 76), Enum.Material.WoodPlanks)

	-- Special station pods. They appear only after purchase.
	local stationPositions = {
		Tea = Vector3.new(-22, 5.0, -10), Boba = Vector3.new(-15, 5.0, -10),
		Smoothie = Vector3.new(-8, 5.0, -10), Cake = Vector3.new(8, 5.0, -10),
		Waffle = Vector3.new(15, 5.0, -10), Pancake = Vector3.new(22, 5.0, -10),
		Sandwich = Vector3.new(-22, 5.0, -2), Seasonal = Vector3.new(22, 5.0, -2),
	}
	local catalog = require(game.ReplicatedStorage.Affogato.FeatureCatalog)
	for id, owned in f.stations do
		local data = catalog.SpecialStations[id]
		local pos = stationPositions[id]
		if owned and data and pos then
			local pod = part(folder, `{id}Station`, worldCF(player, pos.X, pos.Y, pos.Z), Vector3.new(5.2, 3.2, 3.5), id == "Tea" and SAGE or id == "Boba" and BLUSH or CREAM, Enum.Material.SmoothPlastic)
			pod:SetAttribute("Station", id)
			pod:SetAttribute("OwnerUserId", player.UserId)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Prepare"
			prompt.ObjectText = data.name
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("OwnerUserId", player.UserId)
			prompt.Parent = pod
			billboard(pod, `{data.icon} {data.name}`, Vector3.new(0, 3.0, 0))
		end
	end

	-- Patio / outdoor heaters / umbrellas.
	if (f.patio.level or 0) > 0 then
		for _, x in { -25, -12, 12, 25 } do
			local tableTop = cylinder(folder, "PatioUpgradeTable", worldCF(player, x, 2.4, 37), Vector3.new(0.3, 4.2, 4.2), CREAM, Enum.Material.Marble)
			local umbrella = cylinder(folder, "Umbrella", worldCF(player, x, 7.3, 37), Vector3.new(0.45, 7.5, 7.5), x % 2 == 0 and BLUSH or SAGE, Enum.Material.Fabric)
			umbrella.CanCollide = false
			part(folder, "UmbrellaPole", worldCF(player, x, 4.5, 37), Vector3.new(0.22, 6.0, 0.22), GOLD, Enum.Material.Metal)
		end
	end

	-- Drive-thru lane with menu board and pickup window.
	if f.driveThru.unlocked then
		local lane = part(folder, "DriveThruLane", worldCF(player, 42, 0.7, 0), Vector3.new(10, 0.25, 70), Color3.fromRGB(84, 88, 91), Enum.Material.Pavement)
		lane.CanCollide = false
		local menuBoard = part(folder, "DriveThruMenu", worldCF(player, 37, 6, 10), Vector3.new(9, 10, 0.6), COCOA, Enum.Material.Wood)
		surfaceText(menuBoard, "DRIVE-THRU\n☕ 🥐 🧋", Enum.NormalId.Front, CREAM)
	end

	-- Rooftop / VIP lounge.
	if (f.rooftop.level or 0) > 0 then
		part(folder, "RooftopDeck", worldCF(player, 0, 22.8, 2), Vector3.new(56, 0.8, 35), Color3.fromRGB(204, 168, 130), Enum.Material.WoodPlanks)
		for _, x in { -20, 0, 20 } do
			buildCutePlant(folder, worldCF(player, x, 23.4, -8), BLUSH, 0.9)
		end
		local vip = part(folder, "VIPLoungeSign", worldCF(player, 0, 28, -14), Vector3.new(22, 4.0, 0.3), ROSE, Enum.Material.Neon)
		surfaceText(vip, "ROOFTOP VIP ♡", Enum.NormalId.Front, WHITE)
	end

	-- Basement entrance marker / professional kitchen unlock.
	if (f.basement.level or 0) > 0 then
		local basement = part(folder, "BasementEntrance", worldCF(player, -33, 1.3, -6), Vector3.new(7, 0.5, 7), Color3.fromRGB(87, 77, 70), Enum.Material.Metal)
		surfaceText(basement, "KITCHEN ↓", Enum.NormalId.Top, CREAM)
	end

	-- Neighborhood reputation and order milestones physically upgrade the lot.
	local neighborhood = part(
		folder, "NeighborhoodPrestige",
		worldCF(player, -30, 1.25, 31.5),
		Vector3.new(15, 0.55, 5),
		profile.reputation >= 4.5 and GOLD or profile.reputation >= 3.5 and BLUSH or SAGE,
		Enum.Material.Marble
	)
	neighborhood.CanCollide = false
	surfaceText(neighborhood, `★ {string.format("%.1f", profile.reputation)} CAFÉ`, Enum.NormalId.Top, COCOA)

	for _, milestone in { 100, 1000, 10000 } do
		if profile.completedOrders >= milestone then
			local index = milestone == 100 and 1 or milestone == 1000 and 2 or 3
			local statue = part(
				folder,
				`OrderMilestone_{milestone}`,
				worldCF(player, -34 + index * 4.2, 2.3, 33.5),
				Vector3.new(2.4, 4.0 + index, 2.4),
				index == 1 and Color3.fromRGB(204, 146, 97)
					or index == 2 and Color3.fromRGB(205, 211, 218)
					or GOLD,
				Enum.Material.Metal
			)
			statue.CanCollide = false
			billboard(statue, `{milestone}\\nORDERS`, Vector3.new(0, 3.5, 0))
		end
	end

	-- Achievement wall.
	local trophyWall = part(folder, "AchievementWall", worldCF(player, 31, 9.0, -27.75), Vector3.new(17, 10, 0.25), COCOA, Enum.Material.Wood)
	surfaceText(trophyWall, `★ {profile.completedOrders} ORDERS\n★ {f.reviews.average and string.format("%.1f", f.reviews.average) or "5.0"} REVIEWS\n★ PRESTIGE {f.prestige or 0}`, Enum.NormalId.Front, CREAM)

	-- Equipped pet.
	if f.equippedPet then
		local petPos = worldCF(player, 27, 1.7, 18)
		local pet = part(folder, "CafePet", petPos, Vector3.new(2.4, 2.0, 2.8), f.equippedPet == "Bunny" and CREAM or Color3.fromRGB(204, 167, 128), Enum.Material.SmoothPlastic)
		pet.Shape = Enum.PartType.Ball
		pet.CanCollide = false
		local petHead = part(folder, "CafePetHead", petPos * CFrame.new(0, 1.5, -0.8), Vector3.new(1.8, 1.8, 1.8), pet.Color, Enum.Material.SmoothPlastic)
		petHead.Shape = Enum.PartType.Ball
		petHead.CanCollide = false
	end

	-- Brand sign.
	if f.brand and f.brand.cafeName and f.brand.cafeName ~= "" then
		local sign = part(folder, "BrandSign", worldCF(player, 0, 15.4, 27.35), Vector3.new(27, 2.4, 0.12), BLUSH, Enum.Material.Neon)
		surfaceText(sign, `{f.brand.logo or "♡"} {f.brand.cafeName} {f.brand.logo or "♡"}`, Enum.NormalId.Front, WHITE)
	end
end

function WorldService.RenderEvent(event)
	local worldRoot = workspace:FindFirstChild("AffogatoWorld")
	if not worldRoot then return end

	local old = worldRoot:FindFirstChild("EventDecor")
	if old then old:Destroy() end

	-- Clear event costumes first.
	local lots = worldRoot:FindFirstChild("CafeLots")
	if lots then
		for _, lot in lots:GetChildren() do
			local cafe = lot:FindFirstChild("Cafe")
			local customers = cafe and cafe:FindFirstChild("Customers")
			if customers then
				for _, customer in customers:GetChildren() do
					local oldHat = customer:FindFirstChild("BirthdayPartyHat", true)
					if oldHat then oldHat:Destroy() end
				end
			end
		end
	end

	if not event then return end

	local folder = Instance.new("Folder")
	folder.Name = "EventDecor"
	folder.Parent = worldRoot

	local banner = part(folder, "EventBanner", CFrame.new(0, 15, 55), Vector3.new(36, 4.2, 0.4), COCOA, Enum.Material.Wood)
	surfaceText(banner, `{event.icon or "✨"}  {event.name}  {event.icon or "✨"}`, Enum.NormalId.Front, CREAM)

	if event.id == "BirthdayParty" then
		if lots then
			for _, lot in lots:GetChildren() do
				local cafe = lot:FindFirstChild("Cafe")
				local customers = cafe and cafe:FindFirstChild("Customers")
				if customers and addPartyHat then
					for _, customer in customers:GetChildren() do
						if customer:IsA("Model") then addPartyHat(customer) end
					end
				end
			end
		end

		for _, x in { -36, -24, -12, 12, 24, 36 } do
			for index = 1, 3 do
				local balloon = part(
					folder, "BirthdayBalloon",
					CFrame.new(x, 7 + index * 1.6, 35 + (index % 2) * 2),
					Vector3.new(1.6, 1.9, 1.6),
					index == 1 and BLUSH or index == 2 and SAGE or Color3.fromRGB(246, 207, 107),
					Enum.Material.SmoothPlastic
				)
				balloon.Shape = Enum.PartType.Ball
				balloon.CanCollide = false
			end
		end

		local cake = cylinder(folder, "PartyCake", CFrame.new(0, 4.0, 32), Vector3.new(3.2, 8, 8), BLUSH, Enum.Material.SmoothPlastic)
		cake.CanCollide = false
		for candle = -2, 2 do
			part(folder, "Candle", CFrame.new(candle * 0.7, 6.0, 32), Vector3.new(0.15, 1.3, 0.15), candle % 2 == 0 and SAGE or CREAM, Enum.Material.SmoothPlastic).CanCollide = false
		end

	elseif event.id == "GoldenCoffee" then
		local cup = cylinder(folder, "GoldenCup", CFrame.new(0, 6, 33), Vector3.new(8, 7, 7), GOLD, Enum.Material.Metal)
		cup.CanCollide = false
		for i = 1, 14 do
			local angle = i / 14 * math.pi * 2
			local sparkle = part(folder, "GoldSparkle", CFrame.new(math.cos(angle) * 11, 7 + (i % 3), 33 + math.sin(angle) * 7), Vector3.new(0.45, 0.45, 0.45), GOLD, Enum.Material.Neon)
			sparkle.Shape = Enum.PartType.Ball
			sparkle.CanCollide = false
		end

	elseif event.id == "NightMarket" then
		for x = -60, 60, 10 do
			local lantern = part(folder, "Lantern", CFrame.new(x, 10, 43), Vector3.new(1.2, 1.6, 1.2), Color3.fromRGB(255, 179, 120), Enum.Material.Neon)
			lantern.Shape = Enum.PartType.Ball
			lantern.CanCollide = false
			local light = Instance.new("PointLight")
			light.Brightness = 0.8
			light.Range = 12
			light.Color = lantern.Color
			light.Parent = lantern
		end

	elseif event.id == "LocalFestival" or event.id == "BlossomFestival" then
		for x = -48, 48, 8 do
			local flag = part(folder, "FestivalFlag", CFrame.new(x, 11.5, 41), Vector3.new(3.0, 2.1, 0.18), x % 16 == 0 and BLUSH or SAGE, Enum.Material.Fabric)
			flag.CanCollide = false
		end

	elseif event.id == "CelebrityVisit" or event.id == "CityFavorite" then
		local carpet = part(folder, "RedCarpet", CFrame.new(0, 1.7, 13), Vector3.new(12, 0.08, 32), Color3.fromRGB(211, 101, 125), Enum.Material.Fabric)
		carpet.CanCollide = false
		for _, x in { -8, 8 } do
			for z = 0, 28, 7 do
				local light = part(folder, "Spotlight", CFrame.new(x, 3, z), Vector3.new(0.55, 0.55, 0.55), GOLD, Enum.Material.Neon)
				light.Shape = Enum.PartType.Ball
				light.CanCollide = false
			end
		end
	else
		for x = -45, 45, 9 do
			local sparkle = part(folder, "EventSparkle", CFrame.new(x, 9 + math.abs(x % 4), 44), Vector3.new(0.45, 0.45, 0.45), x % 18 == 0 and BLUSH or GOLD, Enum.Material.Neon)
			sparkle.Shape = Enum.PartType.Ball
			sparkle.CanCollide = false
		end
	end
end

function WorldService.RenderLiveOps(state)
	local root = workspace:FindFirstChild("AffogatoWorld")
	if not root or not state then return end
	local old = root:FindFirstChild("LiveOpsDecor")
	if old then old:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "LiveOpsDecor"
	folder.Parent = root

	local cityLevel = tonumber(state.cityLevel) or 1
	local citySign = part(folder, "CityLevelSign", CFrame.new(0, 18.5, 62), Vector3.new(27, 3.3, 0.35), ROSE, Enum.Material.Neon)
	surfaceText(citySign, `AFFOGATO CITY ★ LV.{cityLevel}`, Enum.NormalId.Front, WHITE)

	-- The city becomes visibly richer as the server community progresses.
	for level = 2, math.min(cityLevel, 8) do
		local radius = 42 + level * 8
		for side = -1, 1, 2 do
			local flower = part(
				folder, "CommunityBloom",
				CFrame.new(side * radius, 1.0 + level * 0.1, 58 + (level % 2) * 8),
				Vector3.new(1.2 + level * 0.08, 1.2 + level * 0.08, 1.2 + level * 0.08),
				level % 2 == 0 and BLUSH or SAGE,
				Enum.Material.Neon
			)
			flower.Shape = Enum.PartType.Ball
			flower.CanCollide = false
		end
	end

	if state.holiday then
		local id = state.holiday.id
		local color = id == "Christmas" and Color3.fromRGB(92, 151, 102)
			or id == "Halloween" and Color3.fromRGB(231, 155, 82)
			or id == "Valentines" and BLUSH
			or id == "Lunar" and Color3.fromRGB(217, 83, 76)
			or SAGE

		for x = -54, 54, 9 do
			local ornament = part(folder, "HolidayOrnament", CFrame.new(x, 12, 48), Vector3.new(1.0, 1.0, 1.0), color, Enum.Material.Neon)
			ornament.Shape = Enum.PartType.Ball
			ornament.CanCollide = false
		end
		local holidaySign = part(folder, "HolidaySign", CFrame.new(0, 14.5, 47), Vector3.new(24, 3.5, 0.3), color, Enum.Material.Neon)
		surfaceText(holidaySign, `{state.holiday.icon} {state.holiday.name}`, Enum.NormalId.Front, WHITE)
	end
end

function WorldService.SetPeriodLighting(period: string)
	local lighting = game:GetService("Lighting")
	local clock = period == "Morning" and 8.5
		or period == "Afternoon" and 14.0
		or period == "Evening" and 18.2
		or 21.0
	lighting.ClockTime = clock

	if period == "Evening" or period == "Night" then
		lighting.ExposureCompensation = -0.1
		lighting.OutdoorAmbient = Color3.fromRGB(105, 111, 135)
	else
		lighting.ExposureCompensation = 0.05
		lighting.OutdoorAmbient = Color3.fromRGB(158, 156, 151)
	end

	local root = workspace:FindFirstChild("AffogatoWorld")
	if root then
		for _, child in root:GetDescendants() do
			if child:IsA("PointLight") then
				child.Enabled = period == "Evening" or period == "Night" or string.find(child.Parent.Name, "Cafe") ~= nil
			end
		end
	end
end

function WorldService.ApplyWeather(weatherId: string, season: string)
	workspace:SetAttribute("AffogatoWeather", weatherId)
	workspace:SetAttribute("AffogatoSeason", season)

	local lighting = game:GetService("Lighting")
	local atmosphere = lighting:FindFirstChild("AffogatoAtmosphere") :: Atmosphere?
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "AffogatoAtmosphere"
		atmosphere.Parent = lighting
	end
	local clouds = workspace.Terrain:FindFirstChild("AffogatoClouds") :: Clouds?
	if not clouds then
		clouds = Instance.new("Clouds")
		clouds.Name = "AffogatoClouds"
		clouds.Parent = workspace.Terrain
	end

	atmosphere.Density = weatherId == "Fog" and 0.58 or weatherId == "Storm" and 0.38 or 0.22
	atmosphere.Haze = weatherId == "Heat" and 2.2 or weatherId == "Rain" and 1.3 or 0.7
	atmosphere.Color = season == "Winter" and Color3.fromRGB(213, 224, 240)
		or season == "Autumn" and Color3.fromRGB(240, 214, 184)
		or season == "Spring" and Color3.fromRGB(242, 224, 232)
		or Color3.fromRGB(222, 232, 238)
	clouds.Cover = weatherId == "Storm" and 0.9 or weatherId == "Rain" and 0.75 or weatherId == "Snow" and 0.65 or 0.25
	clouds.Density = weatherId == "Storm" and 0.85 or 0.45
	clouds.Color = weatherId == "Storm" and Color3.fromRGB(132, 139, 153) or Color3.fromRGB(239, 241, 244)
	if weatherId == "Rain" or weatherId == "Storm" then
		lighting.Brightness = 1.5
		lighting.FogEnd = weatherId == "Storm" and 180 or 280
		lighting.Ambient = Color3.fromRGB(126, 139, 153)
	elseif weatherId == "Snow" then
		lighting.Brightness = 2.2
		lighting.FogEnd = 360
		lighting.Ambient = Color3.fromRGB(191, 203, 219)
	elseif weatherId == "Fog" then
		lighting.Brightness = 1.8
		lighting.FogEnd = 150
	else
		lighting.Brightness = 2.4
		lighting.FogEnd = 650
		lighting.Ambient = Color3.fromRGB(173, 164, 157)
	end
end

function WorldService.Build()
	if workspace:FindFirstChild("AffogatoWorld") then return end
	setLighting()

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end

	local world = Instance.new("Folder")
	world.Name = "AffogatoWorld"
	world.Parent = workspace

	buildWorldHub(world)
	buildLots(world)
	buildLifeWorld(world)
end

function WorldService.AssignLot(player: Player): Model?
	if lotAssignments[player] then return lotAssignments[player] end
	local world = workspace:FindFirstChild("AffogatoWorld")
	local lots = world and world:FindFirstChild("CafeLots")
	if not lots then return nil end

	for _, lot in lots:GetChildren() do
		if lot:IsA("Model") and not lotOwners[lot] then
			lotAssignments[player] = lot
			lotOwners[lot] = player
			lot:SetAttribute("OwnerUserId", player.UserId)
			lot:SetAttribute("OwnerName", player.DisplayName)

			local sign = lot:FindFirstChild("LotSign")
			if sign and sign:IsA("BasePart") then
				for _, child in sign:GetChildren() do
					if child:IsA("SurfaceGui") then child:Destroy() end
				end
				surfaceText(sign, `{player.DisplayName}'s\nCAFÉ`, Enum.NormalId.Front, WHITE)
			end

			buildCafe(player, lot)

			player.CharacterAdded:Connect(function(character)
				task.wait(0.2)
				local root = character:FindFirstChild("HumanoidRootPart")
				if root then
					character:PivotTo(worldCF(player, 0, 4, 22))
				end
			end)

			if player.Character then
				task.defer(function()
					if player.Character then
						player.Character:PivotTo(worldCF(player, 0, 4, 22))
					end
				end)
			end

			return lot
		end
	end

	warn(`No free café lot available for {player.Name}`)
	return nil
end

function WorldService.ReleaseLot(player: Player)
	local lot = lotAssignments[player]
	if not lot then return end
	lotAssignments[player] = nil
	lotOwners[lot] = nil
	lot:SetAttribute("OwnerUserId", nil)
	lot:SetAttribute("OwnerName", nil)

	local cafe = lot:FindFirstChild("Cafe")
	if cafe then cafe:Destroy() end

	local sign = lot:FindFirstChild("LotSign")
	if sign and sign:IsA("BasePart") then
		for _, child in sign:GetChildren() do
			if child:IsA("SurfaceGui") then child:Destroy() end
		end
		surfaceText(sign, "AVAILABLE\nCAFÉ LOT", Enum.NormalId.Front, WHITE)
	end
end

function WorldService.GetCafe(player: Player): Model?
	local lot = lotAssignments[player]
	local cafe = lot and lot:FindFirstChild("Cafe")
	return cafe and cafe:IsA("Model") and cafe or nil
end

function WorldService.GetLotName(player: Player): string
	local lot = lotAssignments[player]
	return lot and lot.Name or "Unassigned"
end

function WorldService.RegisterPulse(player: Player, amount: number)
	local cafe = WorldService.GetCafe(player)
	if not cafe then return end
	local equipment = cafe:FindFirstChild("Equipment")
	if not equipment then return end

	local register: BasePart? = nil
	for _, item in equipment:GetDescendants() do
		if item:IsA("BasePart") and (item.Name == "Register" or item.Name == "RegisterBody" or item.Name == "POSBody") then
			register = item
			break
		end
	end
	if not register then return end

	local receipt = part(
		equipment, "Receipt",
		register.CFrame * CFrame.new(0, 1.0, -0.8),
		Vector3.new(1.2, 1.7, 0.05),
		CREAM,
		Enum.Material.SmoothPlastic
	)
	receipt.CanCollide = false
	surfaceText(receipt, `+${amount}`, Enum.NormalId.Front, Color3.fromRGB(80, 137, 89))
	local start = receipt.CFrame
	TweenService:Create(receipt, TweenInfo.new(0.45, Enum.EasingStyle.Back), {
		CFrame = start * CFrame.new(0, 1.3, 0),
	}):Play()
	task.delay(1.3, function()
		if receipt.Parent then receipt:Destroy() end
	end)
end

function WorldService.ShowDelivery(player: Player, ingredientName: string)
	local cafe = WorldService.GetCafe(player)
	if not cafe then return end

	local model = Instance.new("Model")
	model.Name = `DeliveryTruck_{player.UserId}`
	model.Parent = cafe

	local truckCF = worldCF(player, -33, 2.4, 26)
	local body = part(model, "TruckBody", truckCF, Vector3.new(10, 4.2, 5.2), BLUSH, Enum.Material.Metal)
	model.PrimaryPart = body
	part(model, "CargoBox", truckCF * CFrame.new(-1.7, 2.6, 0), Vector3.new(6.0, 4.0, 5.0), CREAM, Enum.Material.Metal)
	part(model, "Cabin", truckCF * CFrame.new(3.2, 1.3, 0), Vector3.new(3.0, 2.8, 4.6), Color3.fromRGB(225, 236, 238), Enum.Material.Glass).Transparency = 0.28

	for _, x in { -3.2, 3.2 } do
		for _, z in { -2.45, 2.45 } do
			local wheel = cylinder(
				model, "Wheel",
				truckCF * CFrame.new(x, -2.0, z) * CFrame.Angles(0, 0, math.rad(90)),
				Vector3.new(0.9, 2.0, 2.0),
				COCOA,
				Enum.Material.Metal
			)
			wheel.CanCollide = false
		end
	end

	local truckSign = part(model, "TruckSign", truckCF * CFrame.new(-1.6, 2.8, -2.65), Vector3.new(5.8, 2.4, 0.18), SAGE, Enum.Material.Wood)
	truckSign.CanCollide = false
	surfaceText(truckSign, "MIRA'S\nDELIVERY", Enum.NormalId.Front, CREAM)

	for i = 1, 3 do
		local box = part(model, "DeliveryBox", worldCF(player, -27 + i * 2.0, 1.3, 22), Vector3.new(1.8, 1.8, 1.8), Color3.fromRGB(183, 132, 82), Enum.Material.WoodPlanks)
		box.CanCollide = false
		local ribbon = part(model, "BoxRibbon", box.CFrame * CFrame.new(0, 0.94, 0), Vector3.new(1.9, 0.12, 0.32), SAGE, Enum.Material.Fabric)
		ribbon.CanCollide = false
	end
	local courier = Instance.new("Model")
	courier.Name = "MiraCourier"
	courier.Parent = model
	local courierBody = part(courier, "Body", worldCF(player, -30, 2.1, 24), Vector3.new(1.8, 2.5, 1.1), SAGE, Enum.Material.Fabric)
	local courierHead = part(courier, "Head", worldCF(player, -30, 4.15, 24), Vector3.new(1.45, 1.45, 1.45), Color3.fromRGB(226, 190, 165), Enum.Material.SmoothPlastic)
	courierHead.Shape = Enum.PartType.Ball
	local carriedBox = part(courier, "CarriedBox", worldCF(player, -30, 2.4, 22.95), Vector3.new(1.55, 1.25, 0.9), Color3.fromRGB(183, 132, 82), Enum.Material.WoodPlanks)
	for _, courierPart in courier:GetChildren() do if courierPart:IsA("BasePart") then courierPart.CanCollide = false end end
	billboard(courierBody, "MIRA • COURIER\nFresh delivery!", Vector3.new(0, 3.6, 0))

	billboard(body, `🚚 {ingredientName}`, Vector3.new(0, 5.5, 0))
	task.delay(12, function()
		if model.Parent then model:Destroy() end
	end)
end

local function ownerFolder(player: Player): Folder
	local cafe = WorldService.GetCafe(player)
	if not cafe then
		error(`No café assigned for {player.Name}`)
	end
	local builds = cafe:FindFirstChild("PlayerBuilds") :: Folder
	local folder = builds:FindFirstChild(tostring(player.UserId))
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = tostring(player.UserId)
		folder.Parent = builds
	end
	return folder
end

local function renderFurnitureModel(parent: Instance, player: Player, placement, item): Model
	local m = Instance.new("Model")
	m.Name = placement.id
	m:SetAttribute("PlacementId", placement.id)
	m:SetAttribute("OwnerUserId", player.UserId)
	m.Parent = parent

	local cf = worldCF(player, placement.x, 0, placement.z + 9, placement.rotation)
	local base: BasePart

	if placement.itemId == "CozyTable" or placement.itemId == "MarbleTable" then
		base = cylinder(
			m,
			"Top",
			cf * CFrame.new(0, 2.8, 0),
			Vector3.new(0.35, item.size[1] * 2.2, item.size[2] * 2.2),
			placement.itemId == "MarbleTable" and Color3.fromRGB(241, 232, 221) or Color3.fromRGB(item.color[1], item.color[2], item.color[3]),
			placement.itemId == "MarbleTable" and Enum.Material.Marble or Enum.Material.Wood
		)
		cylinder(m, "Pedestal", cf * CFrame.new(0, 1.4, 0), Vector3.new(2.8, 0.5, 0.5), placement.itemId == "MarbleTable" and GOLD or DARK_WOOD, Enum.Material.Metal)
		local vase = cylinder(m, "TinyVase", cf * CFrame.new(0, 3.25, 0), Vector3.new(0.7, 0.55, 0.55), CREAM, Enum.Material.SmoothPlastic)
		local flower = part(m, "TinyFlower", cf * CFrame.new(0, 3.8, 0), Vector3.new(0.65, 0.65, 0.65), BLUSH, Enum.Material.SmoothPlastic)
		flower.Shape = Enum.PartType.Ball

	elseif placement.itemId == "WoodChair" then
		base = part(m, "Seat", cf * CFrame.new(0, 1.55, 0), Vector3.new(2, 0.35, 2), Color3.fromRGB(164, 111, 78), Enum.Material.Wood)
		part(m, "Cushion", cf * CFrame.new(0, 1.82, 0), Vector3.new(1.75, 0.22, 1.7), BLUSH, Enum.Material.Fabric)
		part(m, "Back", cf * CFrame.new(0, 2.8, 0.84), Vector3.new(2, 2.25, 0.3), Color3.fromRGB(164, 111, 78), Enum.Material.Wood)
		for _, x in { -0.78, 0.78 } do
			for _, z in { -0.78, 0.78 } do
				part(m, "Leg", cf * CFrame.new(x, 0.75, z), Vector3.new(0.18, 1.45, 0.18), DARK_WOOD, Enum.Material.Wood)
			end
		end

	elseif placement.itemId == "Monstera" or placement.itemId == "PinkFlowers" then
		local plant = buildCutePlant(m, cf * CFrame.new(0, 0.15, 0), placement.itemId == "PinkFlowers" and BLUSH or nil, 1)
		base = plant:FindFirstChild("Pot") :: BasePart

	elseif placement.itemId == "CreamSofa" or placement.itemId == "WindowBooth" then
		base = part(m, "SofaBase", cf * CFrame.new(0, 1.15, 0), Vector3.new(item.size[1] * 1.8, 1.45, item.size[2] * 1.8), Color3.fromRGB(235, 218, 199), Enum.Material.Fabric)
		part(m, "SofaBack", cf * CFrame.new(0, 2.25, 0.7), Vector3.new(item.size[1] * 1.8, 2.2, 0.45), BLUSH, Enum.Material.Fabric)
		for x = -1, 1, 2 do
			local cushion = part(m, "Cushion", cf * CFrame.new(x * 1.1, 1.9, -0.15), Vector3.new(1.75, 0.45, 1.45), x == -1 and CREAM or SAGE, Enum.Material.Fabric)
			cushion.CanCollide = false
		end

	elseif placement.itemId == "VintagePainting" then
		base = part(m, "ArtStand", cf * CFrame.new(0, 2.8, 0), Vector3.new(4.6, 5.4, 0.35), DARK_WOOD, Enum.Material.Wood)
		local canvas = part(m, "Canvas", cf * CFrame.new(0, 2.8, -0.22), Vector3.new(4.0, 4.8, 0.12), Color3.fromRGB(239, 217, 190), Enum.Material.SmoothPlastic)
		surfaceText(canvas, "☕\\nCOFFEE\\n& CAKE", Enum.NormalId.Front, COCOA)

	elseif placement.itemId == "IndustrialLamp" or placement.itemId == "PendantLamp" then
		base = part(m, "LampBase", cf * CFrame.new(0, 0.3, 0), Vector3.new(2, 0.35, 2), COCOA, Enum.Material.Metal)
		part(m, "LampStem", cf * CFrame.new(0, 3, 0), Vector3.new(0.28, 5.5, 0.28), GOLD, Enum.Material.Metal)
		local shade = cylinder(m, "LampShade", cf * CFrame.new(0, 5.55, 0), Vector3.new(1.25, 2.6, 2.6), placement.itemId == "PendantLamp" and BLUSH or Color3.fromRGB(69, 69, 72), Enum.Material.Metal)
		local glow = part(m, "LampGlow", cf * CFrame.new(0, 4.95, 0), Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(255, 224, 164), Enum.Material.Neon)
		glow.Shape = Enum.PartType.Ball
		local light = Instance.new("PointLight")
		light.Brightness = 0.7
		light.Range = 13
		light.Color = glow.Color
		light.Parent = glow

	elseif placement.itemId == "DessertShelf" then
		base = part(m, "ShelfBase", cf * CFrame.new(0, 2.7, 0), Vector3.new(5.8, 5.2, 1.4), Color3.fromRGB(169, 115, 78), Enum.Material.WoodPlanks)
		for shelfY = 1.4, 4.0, 1.3 do
			part(m, "Shelf", cf * CFrame.new(0, shelfY, -0.78), Vector3.new(5.4, 0.22, 1.3), CREAM, Enum.Material.Marble)
			for x = -2, 2, 1 do
				local sweet = part(m, "Sweet", cf * CFrame.new(x, shelfY + 0.45, -0.75), Vector3.new(0.55, 0.55, 0.55), x % 2 == 0 and BLUSH or Color3.fromRGB(225, 175, 102), Enum.Material.SmoothPlastic)
				sweet.Shape = Enum.PartType.Ball
			end
		end

	elseif placement.itemId == "ArchPlanter" then
		base = part(m, "PlanterBase", cf * CFrame.new(0, 0.65, 0), Vector3.new(5.2, 1.2, 2.2), CREAM, Enum.Material.Marble)
		for _, x in { -2.2, 2.2 } do
			part(m, "ArchPost", cf * CFrame.new(x, 3.8, 0), Vector3.new(0.55, 6.5, 0.55), SAGE, Enum.Material.SmoothPlastic)
		end
		part(m, "ArchTop", cf * CFrame.new(0, 6.7, 0), Vector3.new(5, 0.55, 0.55), SAGE, Enum.Material.SmoothPlastic)
		for x = -2, 2, 0.8 do
			local bloom = part(m, "Bloom", cf * CFrame.new(x, 6.8 + math.sin(x) * 0.2, 0), Vector3.new(0.75, 0.75, 0.75), x % 1.6 == 0 and BLUSH or CREAM, Enum.Material.SmoothPlastic)
			bloom.Shape = Enum.PartType.Ball
		end

	elseif placement.itemId == "TrophyCase" then
		base = part(m, "CaseBase", cf * CFrame.new(0, 2.8, 0), Vector3.new(5.6, 5.4, 1.8), COCOA, Enum.Material.Wood)
		local glass = part(m, "CaseGlass", cf * CFrame.new(0, 3.2, -0.96), Vector3.new(5.0, 4.2, 0.16), GLASS, Enum.Material.Glass)
		glass.Transparency = 0.35
		for x = -1.6, 1.6, 1.6 do
			local cup = cylinder(m, "Trophy", cf * CFrame.new(x, 3.4, -0.8), Vector3.new(1.3, 0.85, 0.85), GOLD, Enum.Material.Metal)
			cup.CanCollide = false
		end

	elseif placement.itemId == "NeonCoffeeSign" then
		base = part(m, "SignBack", cf * CFrame.new(0, 2.8, 0), Vector3.new(5.5, 4.2, 0.4), Color3.fromRGB(71, 60, 60), Enum.Material.Slate)
		local textPart = part(m, "Neon", cf * CFrame.new(0, 2.8, -0.24), Vector3.new(5.0, 3.5, 0.1), BLUSH, Enum.Material.Neon)
		surfaceText(textPart, "♡\\nCOFFEE", Enum.NormalId.Front, WHITE)

	elseif placement.itemId == "GrandPiano" then
		base = part(m, "PianoBody", cf * CFrame.new(0, 2.1, 0), Vector3.new(6.4, 1.5, 4.6), Color3.fromRGB(53, 45, 43), Enum.Material.SmoothPlastic)
		part(m, "PianoLid", cf * CFrame.new(0, 3.0, 0.5) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(6.1, 0.22, 4.2), Color3.fromRGB(61, 51, 48), Enum.Material.SmoothPlastic)
		part(m, "Keys", cf * CFrame.new(0, 2.3, -2.5), Vector3.new(5.1, 0.18, 1.0), WHITE, Enum.Material.SmoothPlastic)
		for x = -2.3, 2.3, 0.58 do
			part(m, "BlackKey", cf * CFrame.new(x, 2.48, -2.62), Vector3.new(0.25, 0.14, 0.65), COCOA, Enum.Material.SmoothPlastic)
		end

	elseif placement.itemId == "IndoorFountain" then
		base = cylinder(m, "FountainBasin", cf * CFrame.new(0, 0.65, 0), Vector3.new(1.2, 6.4, 6.4), CREAM, Enum.Material.Marble)
		local water = cylinder(m, "Water", cf * CFrame.new(0, 1.32, 0), Vector3.new(0.12, 5.4, 5.4), Color3.fromRGB(134, 199, 218), Enum.Material.Glass)
		water.Transparency = 0.25
		cylinder(m, "FountainStem", cf * CFrame.new(0, 3.0, 0), Vector3.new(3.8, 0.8, 0.8), GOLD, Enum.Material.Metal)
		local top = part(m, "FountainTop", cf * CFrame.new(0, 4.8, 0), Vector3.new(2.5, 2.5, 2.5), BLUSH, Enum.Material.Marble)
		top.Shape = Enum.PartType.Ball

	elseif placement.itemId == "HeartRug" then
		base = part(m, "RugBase", cf * CFrame.new(0, 0.15, 0), Vector3.new(5.5, 0.12, 4.3), Color3.fromRGB(246, 208, 218), Enum.Material.Fabric)
		for _, x in { -1.25, 1.25 } do
			local lobe = part(m, "HeartLobe", cf * CFrame.new(x, 0.22, -1.25), Vector3.new(3.1, 0.15, 3.1), BLUSH, Enum.Material.Fabric)
			lobe.Shape = Enum.PartType.Ball
		end

	elseif placement.itemId == "MacaronTower" then
		base = cylinder(m, "Stand", cf * CFrame.new(0, 0.45, 0), Vector3.new(0.8, 3.8, 3.8), CREAM, Enum.Material.Marble)
		for tier = 1, 4 do
			local radius = 1.6 - (tier - 1) * 0.3
			for i = 1, 6 do
				local angle = i / 6 * math.pi * 2
				local macaron = cylinder(m, "Macaron", cf * CFrame.new(math.cos(angle) * radius, 0.9 + tier * 0.65, math.sin(angle) * radius), Vector3.new(0.32, 0.68, 0.68), tier % 2 == 0 and BLUSH or SAGE, Enum.Material.SmoothPlastic)
				macaron.CanCollide = false
			end
		end

	elseif placement.itemId == "CakeCart" then
		base = part(m, "Cart", cf * CFrame.new(0, 1.7, 0), Vector3.new(5.4, 2.8, 3.0), Color3.fromRGB(192, 137, 99), Enum.Material.WoodPlanks)
		part(m, "CartTop", cf * CFrame.new(0, 3.2, 0), Vector3.new(5.8, 0.28, 3.4), CREAM, Enum.Material.Marble)
		for _, x in { -2.1, 2.1 } do
			cylinder(m, "Wheel", cf * CFrame.new(x, 0.55, 1.55), Vector3.new(0.35, 1.7, 1.7), COCOA, Enum.Material.Wood)
		end
		for x = -1.5, 1.5, 1.5 do
			local cake = cylinder(m, "MiniCake", cf * CFrame.new(x, 3.75, 0), Vector3.new(0.8, 1.0, 1.0), BLUSH, Enum.Material.SmoothPlastic)
			local cream = cylinder(m, "Cream", cf * CFrame.new(x, 4.2, 0), Vector3.new(0.14, 0.88, 0.88), WHITE, Enum.Material.SmoothPlastic)
		end

	elseif placement.itemId == "FlowerWall" then
		base = part(m, "FlowerWallBase", cf * CFrame.new(0, 3.1, 0), Vector3.new(7, 6, 0.5), SAGE, Enum.Material.Grass)
		for x = -2.6, 2.6, 1.3 do
			for y = 1.3, 4.8, 1.2 do
				local bloom = part(m, "WallBloom", cf * CFrame.new(x, y, -0.35), Vector3.new(0.95, 0.95, 0.65), (math.floor(x + y) % 2 == 0) and BLUSH or CREAM, Enum.Material.SmoothPlastic)
				bloom.Shape = Enum.PartType.Ball
			end
		end
		local photo = part(m, "PhotoText", cf * CFrame.new(0, 3.0, -0.75), Vector3.new(4.5, 1.6, 0.12), COCOA, Enum.Material.Wood)
		surfaceText(photo, "♡ CUTE CAFÉ ♡", Enum.NormalId.Front, CREAM)

	elseif placement.itemId == "CatBed" then
		base = cylinder(m, "CatBed", cf * CFrame.new(0, 0.55, 0), Vector3.new(0.75, 3.4, 3.4), Color3.fromRGB(228, 201, 176), Enum.Material.Fabric)
		local cushion = cylinder(m, "CatCushion", cf * CFrame.new(0, 0.92, 0), Vector3.new(0.25, 2.7, 2.7), BLUSH, Enum.Material.Fabric)
		local cat = part(m, "SleepingCat", cf * CFrame.new(0, 1.5, 0), Vector3.new(1.7, 1.0, 1.2), Color3.fromRGB(204, 169, 133), Enum.Material.SmoothPlastic)
		cat.Shape = Enum.PartType.Ball
		for _, x in { -0.45, 0.45 } do
			part(m, "Ear", cf * CFrame.new(x, 2.05, -0.25), Vector3.new(0.38, 0.55, 0.25), Color3.fromRGB(192, 151, 116), Enum.Material.SmoothPlastic)
		end

	elseif placement.itemId == "BunnyLamp" then
		base = part(m, "LampBase", cf * CFrame.new(0, 0.35, 0), Vector3.new(2.3, 0.35, 1.8), CREAM, Enum.Material.Marble)
		local head = part(m, "BunnyGlow", cf * CFrame.new(0, 2.1, 0), Vector3.new(2.2, 2.2, 2.0), Color3.fromRGB(255, 225, 235), Enum.Material.Neon)
		head.Shape = Enum.PartType.Ball
		for _, x in { -0.55, 0.55 } do
			part(m, "BunnyEar", cf * CFrame.new(x, 3.65, 0), Vector3.new(0.55, 2.0, 0.45), Color3.fromRGB(255, 225, 235), Enum.Material.Neon)
		end
		local light = Instance.new("PointLight")
		light.Brightness = 0.55
		light.Range = 10
		light.Color = Color3.fromRGB(255, 209, 223)
		light.Parent = head

	else
		base = part(
			m,
			"Base",
			cf * CFrame.new(0, 1.5, 0),
			Vector3.new(item.size[1] * 1.8, 3, item.size[2] * 1.8),
			Color3.fromRGB(item.color[1], item.color[2], item.color[3]),
			Enum.Material.SmoothPlastic
		)
	end

	m.PrimaryPart = base
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Rotate"
	prompt.ObjectText = item.name
	prompt.MaxActivationDistance = 8
	prompt:SetAttribute("BuildPlacementId", placement.id)
	prompt:SetAttribute("OwnerUserId", player.UserId)
	prompt.Parent = base
	return m
end

function WorldService.RenderFurniture(player: Player, placements: { any })
	local folder = ownerFolder(player)
	local old = folder:FindFirstChild("Furniture")
	if old then old:Destroy() end

	local furniture = Instance.new("Folder")
	furniture.Name = "Furniture"
	furniture.Parent = folder

	for _, placement in placements do
		local item = Meta.Furniture[placement.itemId]
		if item then
			renderFurnitureModel(furniture, player, placement, item)
		end
	end
end

function WorldService.RenderExpansion(player: Player, expansionLevel: number)
	local folder = ownerFolder(player)
	local old = folder:FindFirstChild("ExpansionBoundary")
	if old then old:Destroy() end

	local expansion = Meta.GetExpansion(expansionLevel)
	local boundary = part(
		folder,
		"ExpansionBoundary",
		worldCF(player, 0, 0.72, 9),
		Vector3.new(expansion.halfWidth * 2, 0.08, expansion.halfDepth * 2),
		Color3.fromRGB(239, 214, 184),
		Enum.Material.Neon
	)
	boundary.Transparency = 0.8
	boundary.CanCollide = false
	boundary:SetAttribute("OwnerUserId", player.UserId)

	-- Infinite expansion also changes the skyline. Every few expansion tiers,
	-- another decorative "sky floor" ribbon appears above the café.
	local cafe = WorldService.GetCafe(player)
	if cafe then
		local oldSky = cafe:FindFirstChild("ExpansionSkyline")
		if oldSky then oldSky:Destroy() end
		local skyline = Instance.new("Folder")
		skyline.Name = "ExpansionSkyline"
		skyline.Parent = cafe

		-- Logical floors can grow forever, but only a bounded skyline is rendered
		-- so a veteran café never creates thousands of Parts in one server.
		local renderedFloors = math.min(expansion.floorCount, 8)
		for floorIndex = 2, renderedFloors do
			local y = 17 + (floorIndex - 2) * 6.5
			part(skyline, `SkyFloor_{floorIndex}`, worldCF(player, 0, y, -7), Vector3.new(58, 0.6, 34), floorIndex % 2 == 0 and BLUSH or CREAM, Enum.Material.Marble)
			for _, x in { -27, 27 } do
				part(skyline, "SkyColumn", worldCF(player, x, y - 2.8, -7), Vector3.new(1.2, 5.6, 1.2), ROSE, Enum.Material.Marble)
			end
		end

		-- Each early expansion has a recognizable architectural unlock instead of
		-- only increasing an invisible build boundary.
		if expansionLevel >= 2 then
			part(skyline, "DiningWingFloor", worldCF(player, 43, 0.65, 8), Vector3.new(10, 0.9, 40), Color3.fromRGB(234, 216, 202), Enum.Material.WoodPlanks)
			part(skyline, "DiningWingWall", worldCF(player, 48, 7, 8), Vector3.new(0.7, 13, 40), CREAM, Enum.Material.Plaster)
			for z = -6, 22, 9 do
				local window = part(skyline, "DiningWingWindow", worldCF(player, 47.6, 7.5, z), Vector3.new(0.2, 6.8, 6.2), GLASS, Enum.Material.Glass)
				window.Transparency = 0.28
			end
		end
		if expansionLevel >= 3 then
			local bakeryFloor = part(skyline, "BakeryWing", worldCF(player, -43, 0.7, -12), Vector3.new(11, 1, 31), Color3.fromRGB(224, 205, 190), Enum.Material.Cobblestone)
			bakeryFloor:SetAttribute("Unlock", "Bakery Kitchen")
			local bakerySign = part(skyline, "BakeryWingSign", worldCF(player, -47.8, 8, -3), Vector3.new(0.25, 4.5, 12), BLUSH, Enum.Material.Neon)
			surfaceText(bakerySign, "BAKERY\nKITCHEN", Enum.NormalId.Left, CREAM)
		end
		if expansionLevel >= 5 then
			part(skyline, "PatioDeck", worldCF(player, 0, 0.72, 39), Vector3.new(48, 0.45, 15), Color3.fromRGB(155, 108, 76), Enum.Material.WoodPlanks)
			for x = -20, 20, 10 do
				local lantern = part(skyline, "PatioLantern", worldCF(player, x, 8.5, 44), Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(255, 222, 154), Enum.Material.Neon)
				lantern.Shape = Enum.PartType.Ball
			end
		end
		if expansionLevel >= 6 then
			for stepIndex = 1, 9 do
				part(skyline, "LoungeStair", worldCF(player, 27, 1 + stepIndex * 0.65, -18 + stepIndex * 1.15), Vector3.new(7, 0.55, 1.3), DARK_WOOD, Enum.Material.WoodPlanks)
			end
			local loungeSign = part(skyline, "UpperLoungeSign", worldCF(player, 0, 19.2, 10), Vector3.new(18, 2.5, 0.3), COCOA, Enum.Material.Wood)
			surfaceText(loungeSign, "UPSTAIRS LOUNGE ♡", Enum.NormalId.Front, CREAM)
		end
	end
end

local CUSTOMER_COLORS = {
	Normal = { Color3.fromRGB(232, 201, 181), Color3.fromRGB(127, 91, 76) },
	Student = { Color3.fromRGB(222, 194, 177), Color3.fromRGB(101, 126, 171) },
	OfficeWorker = { Color3.fromRGB(229, 199, 180), Color3.fromRGB(74, 76, 84) },
	ParentChild = { Color3.fromRGB(237, 208, 186), Color3.fromRGB(189, 133, 145) },
	CoffeeSnob = { Color3.fromRGB(220, 188, 166), Color3.fromRGB(91, 68, 58) },
	Influencer = { Color3.fromRGB(233, 202, 184), Color3.fromRGB(221, 141, 169) },
	Tourist = { Color3.fromRGB(224, 194, 173), Color3.fromRGB(91, 151, 166) },
	Regular = { Color3.fromRGB(232, 202, 184), Color3.fromRGB(126, 153, 107) },
	FoodCritic = { Color3.fromRGB(218, 184, 162), Color3.fromRGB(65, 65, 69) },
	Celebrity = { Color3.fromRGB(237, 205, 184), Color3.fromRGB(176, 132, 79) },
	CafeInvestor = { Color3.fromRGB(225, 194, 176), Color3.fromRGB(82, 97, 116) },
}

local HAIR_COLORS = {
	Color3.fromRGB(54, 38, 31),
	Color3.fromRGB(92, 61, 42),
	Color3.fromRGB(173, 124, 75),
	Color3.fromRGB(224, 190, 128),
	Color3.fromRGB(40, 38, 42),
	Color3.fromRGB(154, 87, 68),
}

local SKIN_TONES = {
	Color3.fromRGB(246, 214, 190),
	Color3.fromRGB(224, 184, 150),
	Color3.fromRGB(188, 137, 101),
	Color3.fromRGB(138, 91, 68),
	Color3.fromRGB(92, 62, 48),
}

local OUTFIT_COLORS = {
	Color3.fromRGB(226, 156, 172),
	Color3.fromRGB(115, 149, 189),
	Color3.fromRGB(127, 164, 126),
	Color3.fromRGB(214, 177, 108),
	Color3.fromRGB(104, 88, 122),
	Color3.fromRGB(68, 72, 82),
	Color3.fromRGB(197, 123, 95),
}

local function weldAccessory(head: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?): BasePart
	local accessory = Instance.new("Part")
	accessory.Name = name
	accessory.Size = size
	accessory.Color = color
	accessory.Material = Enum.Material.SmoothPlastic
	accessory.Anchored = false
	accessory.CanCollide = false
	accessory.CanTouch = false
	accessory.CanQuery = false
	accessory.Massless = true
	if shape then accessory.Shape = shape end
	accessory.CFrame = head.CFrame * offset
	accessory.Parent = head.Parent

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = accessory
	weld.Parent = accessory
	return accessory
end

local function decorateNPC(model: Model, customerType: string)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	if not head or not head:IsA("BasePart") then return end

	local hairColor = HAIR_COLORS[math.random(1, #HAIR_COLORS)]
	local outfitColor = OUTFIT_COLORS[math.random(1, #OUTFIT_COLORS)]
	local accentColor = math.random() < 0.5 and BLUSH or SAGE
	local style = math.random(1, 8)

	-- More expressive hair silhouettes.
	if style == 1 then
		weldAccessory(head, "BobHair", Vector3.new(1.85, 1.0, 1.82), CFrame.new(0, 0.48, 0.12), hairColor, Enum.PartType.Ball)
	elseif style == 2 then
		weldAccessory(head, "Beanie", Vector3.new(1.86, 0.75, 1.86), CFrame.new(0, 0.78, 0), outfitColor, Enum.PartType.Ball)
	elseif style == 3 then
		weldAccessory(head, "HairCap", Vector3.new(1.75, 0.5, 1.75), CFrame.new(0, 0.65, 0), hairColor, Enum.PartType.Ball)
		weldAccessory(head, "Bun", Vector3.new(0.88, 0.88, 0.88), CFrame.new(0, 1.2, 0.25), hairColor, Enum.PartType.Ball)
	elseif style == 4 then
		weldAccessory(head, "SideSweep", Vector3.new(1.8, 0.45, 1.6), CFrame.new(0.18, 0.72, -0.08) * CFrame.Angles(math.rad(-8), 0, math.rad(10)), hairColor)
	elseif style == 5 then
		for _, x in { -0.55, 0.55 } do
			weldAccessory(head, "Pigtail", Vector3.new(0.7, 0.9, 0.7), CFrame.new(x, 0.45, 0.12), hairColor, Enum.PartType.Ball)
		end
		weldAccessory(head, "HairCap", Vector3.new(1.7, 0.45, 1.7), CFrame.new(0, 0.65, 0), hairColor, Enum.PartType.Ball)
	elseif style == 6 then
		-- Bucket hat.
		weldAccessory(head, "HatTop", Vector3.new(1.7, 0.65, 1.7), CFrame.new(0, 0.85, 0), accentColor, Enum.PartType.Cylinder)
		weldAccessory(head, "HatBrim", Vector3.new(2.25, 0.18, 2.25), CFrame.new(0, 0.56, 0), accentColor, Enum.PartType.Cylinder)
	elseif style == 7 then
		-- Flower clip + soft hair.
		weldAccessory(head, "Hair", Vector3.new(1.8, 0.7, 1.8), CFrame.new(0, 0.55, 0.08), hairColor, Enum.PartType.Ball)
		local flower = weldAccessory(head, "FlowerClip", Vector3.new(0.5, 0.5, 0.25), CFrame.new(0.72, 0.72, -0.5), BLUSH, Enum.PartType.Ball)
		flower.Material = Enum.Material.SmoothPlastic
	else
		-- Headphones.
		weldAccessory(head, "Hair", Vector3.new(1.76, 0.55, 1.76), CFrame.new(0, 0.65, 0), hairColor, Enum.PartType.Ball)
		for _, x in { -0.92, 0.92 } do
			local phone = weldAccessory(head, "Headphone", Vector3.new(0.28, 0.78, 0.78), CFrame.new(x, 0.05, 0), accentColor, Enum.PartType.Cylinder)
			phone.Material = Enum.Material.SmoothPlastic
		end
	end

	if math.random() < 0.32 or customerType == "CoffeeSnob" or customerType == "FoodCritic" then
		local glasses = weldAccessory(head, "Glasses", Vector3.new(1.52, 0.18, 0.12), CFrame.new(0, 0.05, -0.82), Color3.fromRGB(50, 47, 50))
		glasses.Material = Enum.Material.Metal
	end

	if torso and torso:IsA("BasePart") then
		-- Clothing silhouette overlays.
		if customerType == "OfficeWorker" then
			local vest = weldAccessory(torso, "Blazer", Vector3.new(2.25, 2.35, 0.45), CFrame.new(0, 0, -0.48), Color3.fromRGB(72, 75, 83))
			vest.Material = Enum.Material.Fabric
		elseif customerType == "Student" then
			local hoodie = weldAccessory(torso, "HoodiePocket", Vector3.new(1.35, 0.62, 0.28), CFrame.new(0, -0.65, -0.62), accentColor)
			hoodie.Material = Enum.Material.Fabric
		elseif customerType == "Influencer" or customerType == "Celebrity" then
			local scarf = weldAccessory(torso, "Scarf", Vector3.new(2.2, 0.35, 0.5), CFrame.new(0, 0.78, -0.46), BLUSH)
			scarf.Material = Enum.Material.Fabric
		elseif customerType == "ParentChild" then
			local cardigan = weldAccessory(torso, "Cardigan", Vector3.new(2.2, 2.05, 0.34), CFrame.new(0, 0, -0.5), SAGE)
			cardigan.Material = Enum.Material.Fabric
		else
			if math.random() < 0.4 then
				local collar = weldAccessory(torso, "CuteCollar", Vector3.new(1.65, 0.32, 0.42), CFrame.new(0, 0.78, -0.48), CREAM)
				collar.Material = Enum.Material.Fabric
			end
		end

		-- Crossbody bags / tote bags.
		if math.random() < 0.28 or customerType == "Tourist" then
			local bag = weldAccessory(torso, "Bag", Vector3.new(0.78, 1.18, 0.42), CFrame.new(1.12, -0.15, 0.12), Color3.fromRGB(145, 98, 72))
			bag.Material = Enum.Material.Fabric
		end
	end
end

local function makeR15(customerType: string): Model?
	local palette = CUSTOMER_COLORS[customerType] or CUSTOMER_COLORS.Normal
	local desc = Instance.new("HumanoidDescription")
	local skin = SKIN_TONES[math.random(1, #SKIN_TONES)]
	local outfit = OUTFIT_COLORS[math.random(1, #OUTFIT_COLORS)]

	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = customerType == "OfficeWorker" and Color3.fromRGB(62, 66, 74) or outfit
	desc.LeftLegColor = customerType == "Student" and Color3.fromRGB(87, 102, 141) or palette[2]
	desc.RightLegColor = desc.LeftLegColor
	desc.HeightScale = 0.9 + math.random() * 0.18
	desc.WidthScale = 0.82 + math.random() * 0.22
	desc.DepthScale = 0.86 + math.random() * 0.18
	desc.HeadScale = 0.92 + math.random() * 0.12
	desc.BodyTypeScale = math.random() * 0.35
	desc.ProportionScale = math.random() * 0.35

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()

	if ok and model then
		decorateNPC(model, customerType)
		return model
	end
	return nil
end

local function queueCF(player: Player, index: number): CFrame
	-- Face the service counter, not away from it.
	return worldCF(player, 0, 3.4, 3 + index * 4, 0)
end

addPartyHat = function(model: Model)
	if model:FindFirstChild("BirthdayPartyHat", true) then return end
	local head = model:FindFirstChild("Head", true)
	if not head or not head:IsA("BasePart") then return end

	local hat = Instance.new("Model")
	hat.Name = "BirthdayPartyHat"
	hat.Parent = model

	local colors = { BLUSH, SAGE, Color3.fromRGB(247, 208, 108) }
	for level = 1, 5 do
		local diameter = 1.45 - (level - 1) * 0.22
		local tier = Instance.new("Part")
		tier.Name = "HatTier"
		tier.Size = Vector3.new(0.22, diameter, diameter)
		tier.Shape = Enum.PartType.Cylinder
		tier.Color = colors[(level - 1) % #colors + 1]
		tier.Material = Enum.Material.SmoothPlastic
		tier.CanCollide = false
		tier.CanTouch = false
		tier.Massless = true
		tier.CFrame = head.CFrame
			* CFrame.new(0, 0.75 + level * 0.18, 0)
			* CFrame.Angles(0, 0, math.rad(90))
		tier.Parent = hat
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = tier
		weld.Parent = tier
	end

	local pom = Instance.new("Part")
	pom.Name = "Pom"
	pom.Size = Vector3.new(0.4, 0.4, 0.4)
	pom.Shape = Enum.PartType.Ball
	pom.Color = CREAM
	pom.CanCollide = false
	pom.Massless = true
	pom.CFrame = head.CFrame * CFrame.new(0, 1.85, 0)
	pom.Parent = hat
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = pom
	weld.Parent = pom
end

function WorldService.CreateCustomer(player: Player, id: number, queuePosition: number, customerType: string, customerName: string?): Model
	local cafe = WorldService.GetCafe(player)
	assert(cafe, "Player café missing")

	local customer = makeR15(customerType) or Instance.new("Model")
	customer.Name = `Customer_{id}`
	customer:SetAttribute("OwnerUserId", player.UserId)
	customer:SetAttribute("OrderId", id)
	customer:SetAttribute("CustomerName", customerName or `Guest {id}`)
	customer:SetAttribute("CustomerType", customerType)
	customer.Parent = cafe:WaitForChild("Customers")

	local root = customer:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		root = part(customer, "HumanoidRootPart", queueCF(player, queuePosition), Vector3.new(2, 3, 1.5), COCOA)
		customer.PrimaryPart = root
	end

	customer.PrimaryPart = root
	root.CanCollide = false
	root.Anchored = false
	pcall(function() root:SetNetworkOwner(nil) end)
	customer:PivotTo(queueCF(player, queuePosition))

	local humanoid = customer:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.WalkSpeed = 8
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TakeOrderPrompt"
	prompt.ActionText = "Take Order"
	local customerInfo = Meta.CustomerTypes[customerType]
	local archetype = customerInfo and customerInfo.name or customerType
	prompt.ObjectText = customerName and `{customerName} • {archetype}` or archetype
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.15
	prompt:SetAttribute("OwnerUserId", player.UserId)
	prompt:SetAttribute("CustomerOrderId", id)
	prompt.Parent = root

	local gui = Instance.new("BillboardGui")
	gui.Name = "CustomerMeter"
	gui.Size = UDim2.fromOffset(150, 36)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 45
	gui.LightInfluence = 0.15
	gui.Parent = root

	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.new(1, 0, 0, 12)
	back.Position = UDim2.new(0, 0, 0.55, 0)
	back.BackgroundColor3 = Color3.fromRGB(64, 51, 47)
	back.BackgroundTransparency = 0.15
	back.BorderSizePixel = 0
	back.Parent = gui
	Instance.new("UICorner", back).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(123, 190, 120)
	fill.BorderSizePixel = 0
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.Size = UDim2.new(1, 0, 0, 18)
	icon.BackgroundTransparency = 1
	icon.Text = "♥"
	icon.TextColor3 = CREAM
	icon.Font = Enum.Font.GothamBold
	icon.TextScaled = true
	icon.Parent = gui

	local specialStyle = {
		VIP = { "👑 VIP GUEST", Color3.fromRGB(255, 216, 103), "+TIP • +FAME" },
		Influencer = { "📸 INFLUENCER", Color3.fromRGB(246, 151, 193), "VIRAL POST CHANCE" },
		FoodCritic = { "✦ CAFÉ CRITIC", Color3.fromRGB(218, 210, 238), "REVIEW IN PROGRESS" },
		Celebrity = { "★ CELEBRITY", Color3.fromRGB(246, 184, 91), "BONUS TIPS • FAME" },
	}
	local style = specialStyle[customerType]
	if style then
		gui.Size = UDim2.fromOffset(190, 62)
		local badge = Instance.new("TextLabel")
		badge.Name = "SpecialBadge"
		badge.Size = UDim2.new(1, 0, 0, 27)
		badge.Position = UDim2.fromOffset(0, -27)
		badge.BackgroundColor3 = Color3.fromRGB(55, 43, 42)
		badge.BackgroundTransparency = 0.08
		badge.Text = `{style[1]}\n{style[3]}`
		badge.TextColor3 = style[2]
		badge.Font = Enum.Font.GothamBold
		badge.TextScaled = true
		badge.Parent = gui
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 9)
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "SpecialCustomerSparkle"
		sparkle.Color = ColorSequence.new(style[2])
		sparkle.LightEmission = 0.45
		sparkle.Rate = 3
		sparkle.Lifetime = NumberRange.new(0.7, 1.2)
		sparkle.Speed = NumberRange.new(0.3, 0.8)
		sparkle.SpreadAngle = Vector2.new(35, 35)
		sparkle.Parent = root
		local head = customer:FindFirstChild("Head")
		if customerType == "VIP" and head and head:IsA("BasePart") then
			weldAccessory(head, "VIPCrown", Vector3.new(1.65, 0.45, 1.65), CFrame.new(0, 1.05, 0), style[2], Enum.PartType.Cylinder).Material = Enum.Material.Neon
		elseif customerType == "Influencer" and head and head:IsA("BasePart") then
			local phoneProp = weldAccessory(head, "SelfiePhone", Vector3.new(0.55, 1.0, 0.12), CFrame.new(1.2, -0.1, -0.65) * CFrame.Angles(0, math.rad(-15), math.rad(12)), Color3.fromRGB(48, 46, 52))
			phoneProp.Material = Enum.Material.Metal
		end
	end

	if workspace:GetAttribute("AffogatoEventId") == "BirthdayParty" and addPartyHat then
		addPartyHat(customer)
	end

	return customer
end

function WorldService.ShowComplaintPrompt(player: Player, customer: Model, orderId: number)
	local root = customer and customer.PrimaryPart
	if not root or root:FindFirstChild("ComplaintPrompt") then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ComplaintPrompt"
	prompt.ActionText = "Check In"
	prompt.ObjectText = "Customer needs attention"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.15
	prompt:SetAttribute("OwnerUserId", player.UserId)
	prompt:SetAttribute("LifeAction", "Life/HandleComplaint")
	prompt:SetAttribute("LifePayload", tostring(orderId))
	prompt.Parent = root

	task.delay(18, function()
		if prompt.Parent then prompt:Destroy() end
	end)
end

function WorldService.UpdateCustomerMeter(customer: Model, happiness: number, accepted: boolean)
	if not customer or not customer.Parent then return end
	local root = customer.PrimaryPart
	if not root then return end

	local gui = root:FindFirstChild("CustomerMeter")
	if not gui or not gui:IsA("BillboardGui") then return end

	local back = gui:FindFirstChild("Back")
	local fill = back and back:FindFirstChild("Fill")
	local icon = gui:FindFirstChild("Icon")
	local prompt = root:FindFirstChild("TakeOrderPrompt")

	if fill and fill:IsA("Frame") then
		local alpha = math.clamp(happiness / 100, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		fill.BackgroundColor3 = alpha > 0.6 and Color3.fromRGB(126, 190, 120)
			or alpha > 0.3 and Color3.fromRGB(231, 185, 91)
			or Color3.fromRGB(222, 103, 103)
	end

	if icon and icon:IsA("TextLabel") then
		local state = customer:GetAttribute("CustomerState")
		icon.Text = state == "WaitingForSeat" and "Waiting for a table"
			or state == "ReadyToOrder" and "Ready to order!"
			or state == "WaitingForFood" and "Waiting for food"
			or accepted and "✓ ORDER TAKEN"
			or "♥"
		icon.TextColor3 = accepted and Color3.fromRGB(211, 244, 207) or CREAM
	end

	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = not accepted
	end
end

local CUSTOMER_STATUS = {
	Entering = "Heading inside…",
	WaitingForSeat = "Waiting for a table",
	ReadyToOrder = "Ready to order!",
	WaitingForFood = "Waiting for food",
	Eating = "Enjoying the order",
	NeedsAttention = "Could you check in?",
	Finished = "That was lovely!",
	Leaving = "See you soon!",
}

function WorldService.SetCustomerState(customer: Model, state: string, personality: string?, orderId: number?)
	if not customer or not customer.Parent or not customer.PrimaryPart then return end
	customer:SetAttribute("CustomerState", state)
	local root = customer.PrimaryPart
	local gui = root:FindFirstChild("CustomerMeter")
	local icon = gui and gui:FindFirstChild("Icon")
	if icon and icon:IsA("TextLabel") then
		local moment = state == "Eating"
			and personality
			and (string.find(personality, "Selfie", 1, true) or string.find(personality, "Inspecting", 1, true))
			and personality
			or nil
		icon.Text = moment or CUSTOMER_STATUS[state] or state
	end

	local takePrompt = root:FindFirstChild("TakeOrderPrompt")
	if takePrompt and takePrompt:IsA("ProximityPrompt") then
		takePrompt.Enabled = state == "ReadyToOrder"
	end
	local oldServe = root:FindFirstChild("ServeOrderPrompt")
	if oldServe then oldServe:Destroy() end
	if state == "WaitingForFood" and orderId then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ServeOrderPrompt"
		prompt.ActionText = "Deliver Tray"
		prompt.ObjectText = `Table #{orderId} • {personality or "Guest"}`
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0.18
		prompt:SetAttribute("OwnerUserId", customer:GetAttribute("OwnerUserId"))
		prompt:SetAttribute("ServeOrderId", orderId)
		prompt.Parent = root
	end
end

function WorldService.BeginCustomerMeal(player: Player, customer: Model, recipeIds: { string }, personality: string, orderId: number)
	if not customer or not customer.Parent or not customer.PrimaryPart then return end
	WorldService.SetCustomerState(customer, "Eating", personality, orderId)
	local root = customer.PrimaryPart
	local meal = Instance.new("Model")
	meal.Name = "ServedMeal"
	meal.Parent = customer
	for index, recipeId in recipeIds do
		local isDrink = string.find(string.lower(recipeId), "latte") ~= nil
			or string.find(string.lower(recipeId), "tea") ~= nil
			or string.find(string.lower(recipeId), "smooth") ~= nil
			or string.find(string.lower(recipeId), "boba") ~= nil
		local visual = Instance.new("Part")
		visual.Name = `Serving_{index}`
		visual.Shape = isDrink and Enum.PartType.Cylinder or Enum.PartType.Ball
		visual.Size = isDrink and Vector3.new(0.8, 0.65, 0.65) or Vector3.new(0.7, 1.05, 1.05)
		visual.Color = isDrink and Color3.fromRGB(183, 132, 93) or Color3.fromRGB(238, 190, 125)
		visual.Material = Enum.Material.SmoothPlastic
		visual.CanCollide = false
		visual.Massless = true
		visual.CFrame = root.CFrame * CFrame.new((index - 1) * 0.8 - 0.4, 0.4, -1.4)
		visual.Parent = meal
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = visual
		weld.Parent = visual
		task.delay(2.5 + index * 1.2, function()
			if visual.Parent then
				TweenService:Create(visual, TweenInfo.new(3, Enum.EasingStyle.Sine), {
					Size = visual.Size * 0.18,
					Transparency = 0.75,
				}):Play()
			end
		end)
	end
	if personality == "Influencer" then
		task.delay(1.2, function()
			if customer.Parent then WorldService.SetCustomerState(customer, "Eating", "📸 Selfie!", orderId) end
		end)
	elseif personality == "Food Critic" or personality == "Critic" then
		task.delay(1.2, function()
			if customer.Parent then WorldService.SetCustomerState(customer, "Eating", "Inspecting every detail…", orderId) end
		end)
	end
end

function WorldService.SeatCustomer(player: Player, customer: Model, orderId: number): number?
	local cafe = WorldService.GetCafe(player)
	local seatsFolder = cafe and cafe:FindFirstChild("CustomerSeats")
	if not seatsFolder then return nil end

	local available = {}
	for _, item in seatsFolder:GetChildren() do
		if item:IsA("Seat") and (item:GetAttribute("ReservedOrderId") or 0) == 0 then
			table.insert(available, item)
		end
	end
	if #available == 0 then return nil end

	-- Mix table placement so the restaurant feels alive instead of filling only
	-- the same first table every time.
	local chosen = available[math.random(1, #available)]
	chosen:SetAttribute("ReservedOrderId", orderId)
	customer:SetAttribute("SeatIndex", chosen:GetAttribute("SeatIndex") or 0)

	local humanoid = customer:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 7.5
		humanoid:MoveTo(chosen.Position)
		task.delay(1.45, function()
			if customer.Parent and humanoid.Parent and chosen.Parent then
				customer:PivotTo(chosen.CFrame * CFrame.new(0, 2.05, 0))
				chosen:Sit(humanoid)

				-- A little table-life prop appears after seating.
				local root = customer.PrimaryPart
				if root then
					local prop = part(customer, "TableDrinkProp", root.CFrame * CFrame.new(0.75, 1.6, -0.6), Vector3.new(0.55, 0.75, 0.55), CREAM, Enum.Material.SmoothPlastic)
					prop.Shape = Enum.PartType.Cylinder
					prop.CanCollide = false
					prop.Massless = true
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = root
					weld.Part1 = prop
					weld.Parent = prop
				end
			end
		end)
	else
		customer:PivotTo(chosen.CFrame * CFrame.new(0, 2.05, 0))
	end

	return chosen:GetAttribute("SeatIndex")
end

function WorldService.ReleaseCustomerSeat(player: Player, customer: Model)
	local cafe = WorldService.GetCafe(player)
	local seatsFolder = cafe and cafe:FindFirstChild("CustomerSeats")
	if not seatsFolder then return end
	local seatIndex = customer:GetAttribute("SeatIndex")
	if not seatIndex then return end

	for _, item in seatsFolder:GetChildren() do
		if item:IsA("Seat") and item:GetAttribute("SeatIndex") == seatIndex then
			item:SetAttribute("ReservedOrderId", 0)
			item:SetAttribute("Cleanliness", math.max(0, (item:GetAttribute("Cleanliness") or 100) - 18))
			break
		end
	end
	customer:SetAttribute("SeatIndex", nil)
end

function WorldService.RefillTableWater(player: Player, seatIndex: number): boolean
	local cafe = WorldService.GetCafe(player)
	local seats = cafe and cafe:FindFirstChild("CustomerSeats")
	if not seats then return false end
	for _, seat in seats:GetChildren() do
		if seat:IsA("Seat") and seat:GetAttribute("SeatIndex") == seatIndex then
			seat:SetAttribute("WaterRefilledAt", os.time())
			return true
		end
	end
	return false
end

function WorldService.GetCleanliness(player: Player): number
	local cafe = WorldService.GetCafe(player)
	local seats = cafe and cafe:FindFirstChild("CustomerSeats")
	if not seats then return 100 end
	local total, count = 0, 0
	for _, seat in seats:GetChildren() do
		if seat:IsA("Seat") then
			total += seat:GetAttribute("Cleanliness") or 100
			count += 1
		end
	end
	return count > 0 and total / count or 100
end

function WorldService.MoveCustomer(player: Player, customer: Model, queuePosition: number)
	if not customer.Parent or not customer.PrimaryPart then return end
	if customer:GetAttribute("SeatIndex") then return end
	local target = queueCF(player, queuePosition)
	local humanoid = customer:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:MoveTo(target.Position)
		task.delay(1.35, function()
			if customer.Parent and customer.PrimaryPart then
				customer:PivotTo(target)
			end
		end)
	else
		customer:PivotTo(target)
	end
end

function WorldService.SendCustomerAway(player: Player, customer: Model, happy: boolean)
	if not customer.Parent or not customer.PrimaryPart then
		if customer then customer:Destroy() end
		return
	end

	local oldSeat = customer:GetAttribute("SeatIndex")
	WorldService.SetCustomerState(customer, "Leaving", customer:GetAttribute("Personality"), customer:GetAttribute("OrderId"))
	if happy and oldSeat then
		WorldService.CreateDirtyDishes(player, oldSeat)
	end
	WorldService.ReleaseCustomerSeat(player, customer)

	local bubble = customer.PrimaryPart:FindFirstChildOfClass("BillboardGui")
	if bubble then
		local label = bubble:FindFirstChildOfClass("TextLabel")
		if label then label.Text = happy and "♡ Thank you!" or "I'm leaving…" end
	end

	local exit = worldCF(player, 0, 3.4, 35).Position
	local humanoid = customer:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
		humanoid.WalkSpeed = 11
		task.defer(function()
			if humanoid.Parent then humanoid:MoveTo(exit) end
		end)
	end
	task.delay(3.5, function()
		if customer.Parent then customer:Destroy() end
	end)
end

local STAFF_SPOTS = {
	Barista = Vector3.new(-10, 3.5, -11),
	Baker = Vector3.new(10, 3.5, -11),
	Server = Vector3.new(7, 3.5, -1),
	Cashier = Vector3.new(12, 3.5, -4),
	Cleaner = Vector3.new(-18, 3.5, 12),
	Host = Vector3.new(0, 3.5, 18),
	Manager = Vector3.new(28, 3.5, -17),
	DeliveryDriver = Vector3.new(-29, 3.5, 23),
	Dishwasher = Vector3.new(-30, 3.5, -20),
	Security = Vector3.new(0, 3.5, 24),
	SocialMedia = Vector3.new(29, 3.5, -18),
	StockClerk = Vector3.new(-30, 3.5, -18),
}

function WorldService.EnsureStaff(player: Player, staffId: string, candidate): Model?
	local cafe = WorldService.GetCafe(player)
	if not cafe then return nil end
	local staffFolder = cafe:FindFirstChild("Staff")
	if not staffFolder then return nil end

	local name = `{player.UserId}_{staffId}`
	local existing = staffFolder:FindFirstChild(name)
	if existing and existing:IsA("Model") then return existing end

	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = Color3.fromRGB(232, 202, 181)
	desc.LeftArmColor = desc.HeadColor
	desc.RightArmColor = desc.HeadColor
	desc.TorsoColor = candidate.role == "Barista" and COCOA or candidate.role == "Baker" and BLUSH or SAGE
	desc.LeftLegColor = DARK_WOOD
	desc.RightLegColor = DARK_WOOD

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or not model then return nil end

	model.Name = name
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("StaffId", staffId)
	model:SetAttribute("Role", candidate.role)
	model.Parent = staffFolder
	-- Staff use the same cute procedural accessory system so they do not look like
	-- plain default mannequins next to the customer cast.
	decorateNPC(model, candidate.role == "Barista" and "Regular" or candidate.role == "Baker" and "ParentChild" or "OfficeWorker")

	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.CanCollide = false
		root.Anchored = false
		pcall(function() root:SetNetworkOwner(nil) end)
		model.PrimaryPart = root
	end
	local spot = STAFF_SPOTS[candidate.role] or Vector3.new(25, 3.5, -20)
	model:PivotTo(worldCF(player, spot.X, spot.Y, spot.Z))
	if root then billboard(root, `{candidate.name}\n{candidate.role}`, Vector3.new(0, 4.5, 0)) end
	return model
end

function WorldService.UpdateStaffStatus(player: Player, staffId: string, candidate, level: number, taskName: string, target: string?)
	local cafe = WorldService.GetCafe(player)
	local model = cafe and cafe:FindFirstChild("Staff") and cafe.Staff:FindFirstChild(`{player.UserId}_{staffId}`)
	if not model or not model:IsA("Model") or not model.PrimaryPart then return end
	model:SetAttribute("Activity", taskName)
	model:SetAttribute("ActivityTarget", target or "")
	local gui = model.PrimaryPart:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		local gui = label.Parent
		if gui and gui:IsA("BillboardGui") then gui.Size = UDim2.fromOffset(210, 72) end
		label.BackgroundTransparency = 0.12
		label.TextColor3 = taskName == "On Break" and Color3.fromRGB(145, 120, 110) or COCOA
		label.Text = `{string.upper(candidate.name)}\n{candidate.role} • Lv. {level + 1}\n{taskName}{target and ` • {target}` or ""}`
	end
end

function WorldService.RemoveStaff(player: Player, staffId: string)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	if model then model:Destroy() end
end

function WorldService.StaffTakeOrderPulse(player: Player, staffId: string, candidate)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local customerFolder = cafe and cafe:FindFirstChild("Customers")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	if not model or not model:IsA("Model") or not customerFolder then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	for _, customer in customerFolder:GetChildren() do
		if customer:IsA("Model") and customer.PrimaryPart then
			local prompt = customer.PrimaryPart:FindFirstChild("TakeOrderPrompt")
			if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled then
				humanoid:MoveTo(customer.PrimaryPart.Position + Vector3.new(2.2, 0, 0))
				WorldService.StaffChatBubble(player, staffId, "Hi! I'll take your order ♡")
				return
			end
		end
	end
end

function WorldService.StaffServePulse(player: Player, staffId: string, candidate)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local customerFolder = cafe and cafe:FindFirstChild("Customers")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	if not model or not model:IsA("Model") or not customerFolder then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	for _, customer in customerFolder:GetChildren() do
		if customer:IsA("Model") and customer.PrimaryPart and customer:GetAttribute("SeatIndex") then
			humanoid:MoveTo(customer.PrimaryPart.Position + Vector3.new(2.4, 0, 0))
			WorldService.StaffCarryProp(player, staffId, "Tray", 3)
			return
		end
	end
end

function WorldService.StaffWorkPulse(player: Player, staffId: string, candidate)
	local cafe = WorldService.GetCafe(player)
	local staffFolder = cafe and cafe:FindFirstChild("Staff")
	local model = staffFolder and staffFolder:FindFirstChild(`{player.UserId}_{staffId}`)
	if not model or not model:IsA("Model") or not model.PrimaryPart then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local spot = STAFF_SPOTS[candidate.role]
	if not humanoid or not spot then return end

	local offset = candidate.role == "Barista" and Vector3.new(-1.5, 0, -2)
		or candidate.role == "Baker" and Vector3.new(1.5, 0, -2)
		or Vector3.new(0, 0, 2)

	humanoid:MoveTo(worldCF(player, spot.X + offset.X, spot.Y, spot.Z + offset.Z).Position)
	task.delay(1.1, function()
		if model.Parent and humanoid.Parent then
			humanoid:MoveTo(worldCF(player, spot.X, spot.Y, spot.Z).Position)
		end
	end)
end


function WorldService.RefreshCafeStyle(player: Player, profile)
	local cafe = WorldService.GetCafe(player)
	local shell = cafe and cafe:FindFirstChild("Shell")
	if not shell or not profile then return end

	local old = shell:FindFirstChild("ProgressionStyle")
	if old then old:Destroy() end
	local style = Instance.new("Folder")
	style.Name = "ProgressionStyle"
	style.Parent = shell

	local expansion = math.max(1, tonumber(profile.expansion) or 1)
	if expansion >= 2 then
		for x = -26, 26, 4 do
			local bloom = part(style, "GarlandBloom", worldCF(player, x, 16.1, 28.2), Vector3.new(0.8, 0.8, 0.8), x % 8 == 0 and BLUSH or CREAM, Enum.Material.SmoothPlastic)
			bloom.Shape = Enum.PartType.Ball
			bloom.CanCollide = false
		end
	end
	if expansion >= 3 then
		part(style, "BalconyLip", worldCF(player, 0, 19.0, 25.8), Vector3.new(50, 0.55, 5), CREAM, Enum.Material.Marble)
		for x = -22, 22, 5.5 do
			part(style, "BalconyRail", worldCF(player, x, 20.8, 23.8), Vector3.new(0.22, 3.4, 0.22), GOLD, Enum.Material.Metal)
		end
	end
	if expansion >= 5 then
		part(style, "RoofGardenBase", worldCF(player, 0, 24.0, 4), Vector3.new(44, 0.65, 18), Color3.fromRGB(222, 211, 196), Enum.Material.Marble)
		for x = -17, 17, 8.5 do
			buildCutePlant(style, worldCF(player, x, 24.45, 1), x % 17 == 0 and BLUSH or nil, 0.75)
		end
	end
	if expansion >= 8 then
		local prestige = part(style, "PrestigeSign", worldCF(player, 0, 29.5, 11.5), Vector3.new(23, 4.0, 0.3), GOLD, Enum.Material.Neon)
		surfaceText(prestige, "★ PRESTIGE CAFÉ ★", Enum.NormalId.Front, COCOA)
	end
end

function WorldService.RefreshEquipment(player: Player, profile)
	local cafe = WorldService.GetCafe(player)
	local equipment = cafe and cafe:FindFirstChild("Equipment")
	if not equipment or not profile then return end

	local old = equipment:FindFirstChild("UpgradeVisuals")
	if old then old:Destroy() end
	local visuals = Instance.new("Folder")
	visuals.Name = "UpgradeVisuals"
	visuals.Parent = equipment

	local positions = {
		EspressoMachine = Vector3.new(-10, 8.2, -14.6),
		GelatoDisplay = Vector3.new(0, 8.0, -14.6),
		BakeryCase = Vector3.new(10, 8.2, -14.6),
		Oven = Vector3.new(20, 7.4, -14.6),
		Register = Vector3.new(12, 8.1, -4.2),
	}
	for id, tier in profile.equipment do
		local pos = positions[id]
		if pos then
			local accent = tier >= 8 and GOLD or tier >= 5 and BLUSH or SAGE
			local labelPart = part(visuals, `{id}_Nameplate`, worldCF(player, pos.X, pos.Y + 1.35, pos.Z + 1.55), Vector3.new(5.4, 1.15, 0.14), COCOA, Enum.Material.Metal)
			labelPart.CanCollide = false
			local equipmentName = Economy.Equipment[id] and Economy.Equipment[id].name or id
			local tierName = tier >= 5 and `PRO {string.upper(equipmentName)}` or string.upper(equipmentName)
			surfaceText(labelPart, `{tierName}  •  LV. {tier}`, Enum.NormalId.Front, accent)
			local rail = part(visuals, `{id}_Accent`, worldCF(player, pos.X, pos.Y, pos.Z), Vector3.new(5.0, 0.16, 0.16), accent, tier >= 8 and Enum.Material.Neon or Enum.Material.Metal)
			rail.CanCollide = false
			for index = 1, math.min(6, math.max(0, tier - 3)) do
				local angle = index / math.max(1, math.min(6, tier - 3)) * math.pi * 2
				local sparkle = part(visuals, "UpgradeSparkle", worldCF(player, pos.X + math.cos(angle) * 2.1, pos.Y + 0.7 + (index % 2) * 0.4, pos.Z), Vector3.new(0.22, 0.22, 0.22), tier >= 6 and GOLD or BLUSH, Enum.Material.Neon)
				sparkle.Shape = Enum.PartType.Ball
				sparkle.CanCollide = false
			end
		end
	end
end

function WorldService.UpdateLeaderboards(profileService)
	local world = workspace:FindFirstChild("AffogatoWorld")
	local plaza = world and world:FindFirstChild("LeaderboardPlaza")
	if not plaza then return end

	local entries = {}
	for _, player in Players:GetPlayers() do
		local profile = profileService.Get(player)
		if profile then
			table.insert(entries, {
				name = player.DisplayName,
				cash = profile.cash,
				level = profile.level,
				reputation = profile.reputation,
			})
		end
	end

	local function renderBoard(boardName: string, key: string, formatter)
		local board = plaza:FindFirstChild(boardName)
		if not board or not board:IsA("BasePart") then return end

		table.sort(entries, function(a, b)
			return a[key] > b[key]
		end)

		for _, child in board:GetChildren() do
			if child:IsA("SurfaceGui") then child:Destroy() end
		end

		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 42
		gui.Parent = board

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -24, 0.2, 0)
		title.Position = UDim2.fromOffset(12, 8)
		title.BackgroundTransparency = 1
		title.Text = boardName
		title.TextColor3 = Color3.fromRGB(244, 197, 207)
		title.Font = Enum.Font.GothamBold
		title.TextScaled = true
		title.Parent = gui

		local divider = Instance.new("Frame")
		divider.Size = UDim2.new(0.82, 0, 0, 3)
		divider.Position = UDim2.new(0.09, 0, 0.22, 0)
		divider.BackgroundColor3 = Color3.fromRGB(116, 94, 84)
		divider.BorderSizePixel = 0
		divider.Parent = gui

		local list = Instance.new("TextLabel")
		list.Size = UDim2.new(1, -34, 0.7, 0)
		list.Position = UDim2.new(0, 17, 0.27, 0)
		list.BackgroundTransparency = 1
		list.TextColor3 = CREAM
		list.Font = Enum.Font.GothamMedium
		list.TextSize = 22
		list.TextXAlignment = Enum.TextXAlignment.Left
		list.TextYAlignment = Enum.TextYAlignment.Top
		list.TextWrapped = false
		list.Parent = gui

		local lines = {}
		for index = 1, 5 do
			local entry = entries[index]
			if entry then
				table.insert(lines, `{index}.  {entry.name}    {formatter(entry[key])}`)
			else
				table.insert(lines, `{index}.  ---`)
			end
		end
		list.Text = table.concat(lines, "\n")
	end

	renderBoard("TOP CASH", "cash", function(value) return `${math.floor(value)}` end)
	renderBoard("TOP LEVEL", "level", function(value) return `Lv.{math.floor(value)}` end)
	renderBoard("TOP REPUTATION", "reputation", function(value) return string.format("%.2f★", value) end)
end


local function trayTool(player: Player): Tool
	local existing = player.Backpack:FindFirstChild("ServingTray")
		or (player.Character and player.Character:FindFirstChild("ServingTray"))
	if existing and existing:IsA("Tool") then
		return existing
	end

	local tool = Instance.new("Tool")
	tool.Name = "ServingTray"
	tool.ToolTip = "Serving Tray"
	tool.CanBeDropped = false
	tool.RequiresHandle = true

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(3.8, 0.22, 2.7)
	handle.Color = Color3.fromRGB(135, 92, 68)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local function rim(name: string, size: Vector3, offset: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = handle.CFrame * CFrame.new(offset)
		p.Color = Color3.fromRGB(101, 68, 53)
		p.Material = Enum.Material.Wood
		p.CanCollide = false
		p.Massless = true
		p.Parent = tool

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = p
		weld.Parent = p
	end

	rim("FrontRim", Vector3.new(3.8, 0.28, 0.16), Vector3.new(0, 0.2, -1.25))
	rim("BackRim", Vector3.new(3.8, 0.28, 0.16), Vector3.new(0, 0.2, 1.25))
	rim("LeftRim", Vector3.new(0.16, 0.28, 2.5), Vector3.new(-1.82, 0.2, 0))
	rim("RightRim", Vector3.new(0.16, 0.28, 2.5), Vector3.new(1.82, 0.2, 0))

	tool.Grip = CFrame.new(0, -0.9, -1.6) * CFrame.Angles(math.rad(-10), 0, 0)
	tool.Parent = player.Backpack
	return tool
end

local function weldVisual(handle: BasePart, visual: BasePart, offset: CFrame)
	visual.CFrame = handle.CFrame * offset
	visual.CanCollide = false
	visual.Massless = true
	visual:SetAttribute("TrayVisual", true)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = visual
	weld.Parent = visual
end

local function makeCup(parent: Instance, handle: BasePart, offset: CFrame, recipeId: string)
	local iced = recipeId == "IcedLatte"
	local espresso = recipeId == "Espresso"

	local cup = Instance.new("Part")
	cup.Name = "Drink"
	cup.Size = espresso and Vector3.new(0.62, 0.72, 0.62) or Vector3.new(0.88, 1.15, 0.88)
	cup.Shape = Enum.PartType.Cylinder
	cup.Color = iced and Color3.fromRGB(222, 239, 242) or CREAM
	cup.Material = iced and Enum.Material.Glass or Enum.Material.SmoothPlastic
	if iced then cup.Transparency = 0.22 end
	cup.Parent = parent
	weldVisual(handle, cup, offset * CFrame.Angles(0, 0, math.rad(90)))

	local drinkColor = espresso and Color3.fromRGB(68, 37, 25) or Color3.fromRGB(169, 113, 78)
	local coffee = Instance.new("Part")
	coffee.Name = "CoffeeSurface"
	coffee.Size = Vector3.new(0.07, espresso and 0.50 or 0.72, espresso and 0.50 or 0.72)
	coffee.Shape = Enum.PartType.Cylinder
	coffee.Color = drinkColor
	coffee.Material = Enum.Material.SmoothPlastic
	coffee.Parent = parent
	weldVisual(handle, coffee, offset * CFrame.new(0, espresso and 0.30 or 0.50, 0) * CFrame.Angles(0, 0, math.rad(90)))

	if not espresso then
		-- Milk foam and simple heart-like latte art.
		local foam = Instance.new("Part")
		foam.Name = "Foam"
		foam.Size = Vector3.new(0.04, 0.62, 0.62)
		foam.Shape = Enum.PartType.Cylinder
		foam.Color = Color3.fromRGB(244, 226, 196)
		foam.Material = Enum.Material.SmoothPlastic
		foam.Parent = parent
		weldVisual(handle, foam, offset * CFrame.new(-0.02, 0.54, 0) * CFrame.Angles(0, 0, math.rad(90)))

		for _, artOffset in { Vector3.new(-0.15, 0.58, 0), Vector3.new(0.15, 0.58, 0), Vector3.new(0, 0.58, 0.13) } do
			local art = Instance.new("Part")
			art.Name = "LatteArt"
			art.Size = Vector3.new(0.05, 0.18, 0.18)
			art.Shape = Enum.PartType.Ball
			art.Color = WHITE
			art.Material = Enum.Material.SmoothPlastic
			art.Parent = parent
			weldVisual(handle, art, offset * CFrame.new(artOffset))
		end
	end

	if iced then
		for i = 1, 3 do
			local ice = Instance.new("Part")
			ice.Name = "Ice"
			ice.Size = Vector3.new(0.3, 0.3, 0.3)
			ice.Color = Color3.fromRGB(235, 248, 250)
			ice.Material = Enum.Material.Glass
			ice.Transparency = 0.28
			ice.Parent = parent
			weldVisual(handle, ice, offset * CFrame.new(-0.22 + (i - 1) * 0.22, 0.25 + (i % 2) * 0.22, 0))
		end

		local straw = Instance.new("Part")
		straw.Name = "Straw"
		straw.Size = Vector3.new(0.12, 1.45, 0.12)
		straw.Color = BLUSH
		straw.Material = Enum.Material.SmoothPlastic
		straw.Parent = parent
		weldVisual(handle, straw, offset * CFrame.new(0.18, 0.92, 0) * CFrame.Angles(0, 0, math.rad(-8)))
	end
end

local function makePastry(parent: Instance, handle: BasePart, offset: CFrame, kind: string)
	local plate = Instance.new("Part")
	plate.Name = "Plate"
	plate.Size = Vector3.new(1.45, 0.08, 1.45)
	plate.Shape = Enum.PartType.Cylinder
	plate.Color = Color3.fromRGB(250, 243, 232)
	plate.Material = Enum.Material.Marble
	plate.Parent = parent
	weldVisual(handle, plate, offset * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)))

	if kind == "Croissant" then
		for i = -2, 2 do
			local seg = Instance.new("Part")
			seg.Name = "Croissant"
			seg.Size = Vector3.new(0.38 + (2 - math.abs(i)) * 0.09, 0.38 + (2 - math.abs(i)) * 0.06, 0.62)
			seg.Shape = Enum.PartType.Ball
			seg.Color = i % 2 == 0 and Color3.fromRGB(224, 157, 76) or Color3.fromRGB(198, 128, 58)
			seg.Material = Enum.Material.SmoothPlastic
			seg.Parent = parent
			weldVisual(handle, seg, offset * CFrame.new(i * 0.22, 0.40, math.abs(i) * 0.10) * CFrame.Angles(0, 0, math.rad(i * 13)))
		end
	elseif kind == "Muffin" then
		local wrapper = Instance.new("Part")
		wrapper.Name = "Wrapper"
		wrapper.Size = Vector3.new(0.78, 0.55, 0.78)
		wrapper.Color = Color3.fromRGB(225, 203, 178)
		wrapper.Material = Enum.Material.Fabric
		wrapper.Parent = parent
		weldVisual(handle, wrapper, offset * CFrame.new(0, 0.39, 0))

		local muffin = Instance.new("Part")
		muffin.Name = "MuffinTop"
		muffin.Size = Vector3.new(0.88, 0.68, 0.88)
		muffin.Shape = Enum.PartType.Ball
		muffin.Color = Color3.fromRGB(170, 105, 63)
		muffin.Material = Enum.Material.SmoothPlastic
		muffin.Parent = parent
		weldVisual(handle, muffin, offset * CFrame.new(0, 0.72, 0))

		for x = -0.22, 0.22, 0.22 do
			local berry = Instance.new("Part")
			berry.Name = "Blueberry"
			berry.Size = Vector3.new(0.16, 0.16, 0.16)
			berry.Shape = Enum.PartType.Ball
			berry.Color = Color3.fromRGB(67, 72, 125)
			berry.Material = Enum.Material.SmoothPlastic
			berry.Parent = parent
			weldVisual(handle, berry, offset * CFrame.new(x, 0.94, -0.2))
		end
	else
		local cookie = Instance.new("Part")
		cookie.Name = "Cookie"
		cookie.Size = Vector3.new(0.2, 0.92, 0.92)
		cookie.Shape = Enum.PartType.Cylinder
		cookie.Color = Color3.fromRGB(192, 130, 70)
		cookie.Material = Enum.Material.SmoothPlastic
		cookie.Parent = parent
		weldVisual(handle, cookie, offset * CFrame.new(0, 0.36, 0) * CFrame.Angles(0, 0, math.rad(90)))

		for i = 1, 5 do
			local chip = Instance.new("Part")
			chip.Name = "ChocolateChip"
			chip.Size = Vector3.new(0.11, 0.11, 0.11)
			chip.Shape = Enum.PartType.Ball
			chip.Color = Color3.fromRGB(73, 43, 31)
			chip.Material = Enum.Material.SmoothPlastic
			chip.Parent = parent
			local angle = i / 5 * math.pi * 2
			weldVisual(handle, chip, offset * CFrame.new(math.cos(angle) * 0.28, 0.48, math.sin(angle) * 0.28))
		end
	end
end

local function makeAffogato(parent: Instance, handle: BasePart, offset: CFrame, recipeId: string)
	local bowl = Instance.new("Part")
	bowl.Name = "AffogatoBowl"
	bowl.Size = Vector3.new(1.05, 0.72, 1.05)
	bowl.Shape = Enum.PartType.Ball
	bowl.Color = Color3.fromRGB(247, 239, 229)
	bowl.Material = Enum.Material.Marble
	bowl.Parent = parent
	weldVisual(handle, bowl, offset * CFrame.new(0, 0.40, 0))

	local chocolate = recipeId:find("Chocolate") ~= nil
	local scoop = Instance.new("Part")
	scoop.Name = "Gelato"
	scoop.Size = Vector3.new(0.72, 0.72, 0.72)
	scoop.Shape = Enum.PartType.Ball
	scoop.Color = chocolate and Color3.fromRGB(127, 82, 61) or Color3.fromRGB(244, 227, 187)
	scoop.Material = Enum.Material.SmoothPlastic
	scoop.Parent = parent
	weldVisual(handle, scoop, offset * CFrame.new(0, 0.85, 0))

	-- Espresso drizzle.
	for i = -1, 1 do
		local drizzle = Instance.new("Part")
		drizzle.Name = "EspressoDrizzle"
		drizzle.Size = Vector3.new(0.12, 0.08, 0.72)
		drizzle.Color = Color3.fromRGB(82, 48, 33)
		drizzle.Material = Enum.Material.SmoothPlastic
		drizzle.Parent = parent
		weldVisual(handle, drizzle, offset * CFrame.new(i * 0.18, 1.02, 0) * CFrame.Angles(0, math.rad(i * 14), 0))
	end

	local spoon = Instance.new("Part")
	spoon.Name = "DessertSpoon"
	spoon.Size = Vector3.new(0.1, 0.1, 1.25)
	spoon.Color = GOLD
	spoon.Material = Enum.Material.Metal
	spoon.Parent = parent
	weldVisual(handle, spoon, offset * CFrame.new(0.58, 0.7, 0.1) * CFrame.Angles(0, math.rad(24), 0))
end

function WorldService.UpdateTray(player: Player, prepared: { any }, capacity: number)
	local tool = trayTool(player)
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then return end

	for _, descendant in tool:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:GetAttribute("TrayVisual") then
			descendant:Destroy()
		end
	end

	tool.ToolTip = `Serving Tray ({#prepared}/{capacity})`
	for index, item in prepared do
		-- Show up to six items in a 2x3 grid. Higher carry upgrades remain useful
		-- without stacking every visual on the same spot.
		if index > 6 then break end
		local column = (index - 1) % 2
		local row = math.floor((index - 1) / 2)
		local x = column == 0 and -0.78 or 0.78
		local z = -0.78 + row * 0.78
		local offset = CFrame.new(x, 0.35, z)
		local recipeId = tostring(item.recipeId)

		if recipeId:find("Affogato") then
			makeAffogato(tool, handle, offset, recipeId)
		elseif recipeId == "Croissant" then
			makePastry(tool, handle, offset, "Croissant")
		elseif recipeId == "Muffin" then
			makePastry(tool, handle, offset, "Muffin")
		elseif recipeId == "Cookie" then
			makePastry(tool, handle, offset, "Cookie")
		else
			makeCup(tool, handle, offset, recipeId)
		end
	end
end

function WorldService.EnsureTray(player: Player)
	trayTool(player)
end


return WorldService
