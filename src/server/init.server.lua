--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Affogato")
local RemoteNames = require(shared.Remotes)
local Recipes = require(shared.Recipes)
local Economy = require(shared.Economy)
local Meta = require(shared.Meta)
local Config = require(shared.Config)

local ProfileService = require(script.ProfileService)
local WorldService = require(script.WorldService)
local DayService = require(script.DayService)
local OrderService = require(script.OrderService)
local PreparationService = require(script.PreparationService)
local EconomyService = require(script.EconomyService)
local StaffService = require(script.StaffService)
local BuildService = require(script.BuildService)
local EventService = require(script.EventService)
local ReputationService = require(script.ReputationService)
local ProgressionService = require(script.ProgressionService)
local MonetizationService = require(script.MonetizationService)
local CodeService = require(script.CodeService)
local FeatureService = require(script.FeatureService)
local LiveOpsService = require(script.LiveOpsService)

local remoteFolder = Instance.new("Folder")
remoteFolder.Name = RemoteNames.Folder
remoteFolder.Parent = ReplicatedStorage

local stateRemote = Instance.new("RemoteEvent")
stateRemote.Name = RemoteNames.State
stateRemote.Parent = remoteFolder

local actionRemote = Instance.new("RemoteFunction")
actionRemote.Name = RemoteNames.Action
actionRemote.Parent = remoteFolder

local preparationRemote = Instance.new("RemoteFunction")
preparationRemote.Name = RemoteNames.Preparation
preparationRemote.Parent = remoteFolder

local notifyRemote = Instance.new("RemoteEvent")
notifyRemote.Name = RemoteNames.Notify
notifyRemote.Parent = remoteFolder

workspace:SetAttribute("AffogatoReleaseVersion", Config.ReleaseVersion)
workspace:SetAttribute("AffogatoReleaseChannel", Config.ReleaseChannel)

WorldService.Build()
workspace:SetAttribute("AffogatoPeriod", "Morning")
ProfileService.Start()
EventService.Start()
BuildService.Start(ProfileService, WorldService)
ReputationService.Start(ProfileService, BuildService)
ProgressionService.Start(ProfileService)
MonetizationService.Start(ProfileService)
CodeService.Start(ProfileService)
EconomyService.Start(ProfileService, WorldService, EventService)
PreparationService.Start(EconomyService, ProfileService, EventService)
DayService.Start()
OrderService.Start(WorldService, DayService, EventService, ProfileService)
StaffService.Start(ProfileService, EconomyService, PreparationService, OrderService, WorldService)
FeatureService.Start(ProfileService, WorldService, EventService)
LiveOpsService.Start()

local function serializeState(player: Player)
	local profile = ProfileService.Get(player)
	if not profile then return nil end

	local orders = {}
	for _, order in OrderService.GetAcceptedQueue(player) do
		local names = {}
		for _, id in order.items do
			local recipe = Recipes.ById[id]
			table.insert(names, recipe and recipe.displayName or tostring(id))
		end
		table.insert(orders, {
			id = order.id,
			items = names,
			happiness = order.happiness,
			customerType = order.customerType,
			customerName = order.customerName,
			groupType = order.groupType,
			groupSize = order.groupSize,
			personality = order.personality,
			state = order.state,
			seatIndex = order.seatIndex,
			tableNumber = WorldService.GetTableNumber(player, order.seatIndex),
		})
	end

	local held = {}
	for _, item in PreparationService.GetPrepared(player) do
		local recipe = Recipes.ById[item.recipeId]
		if recipe then
			table.insert(held, { name = recipe.displayName, quality = item.quality })
		end
	end

	local inventory = {}
	for id, ingredient in Economy.Ingredients do
		table.insert(inventory, {
			id = id,
			name = ingredient.name,
			amount = profile.inventory[id],
			quality = profile.ingredientQuality[id],
		})
	end
	table.sort(inventory, function(a, b) return a.name < b.name end)

	local equipment = {}
	for id, item in Economy.Equipment do
		local tier = profile.equipment[id]
		local currentTier = Economy.GetEquipmentTier(id, tier)
		local nextTier = Economy.GetEquipmentTier(id, tier + 1)
		table.insert(equipment, {
			id = id,
			name = item.name,
			tier = currentTier.name,
			tierNumber = tier,
			nextName = nextTier.name,
			cost = nextTier.cost,
		})
	end

	local staff = {}
	local staffActivities = StaffService.GetActivities(player)
	local staffCount = 0
	for _ in profile.staff do staffCount += 1 end
	local staffSlots = Config.BaseStaffSlots + (profile.purchasedGamepasses.ExtraEmployeeSlot and 1 or 0)
	for id, candidate in Economy.Staff do
		local hired = profile.staff[id]
		local activity = staffActivities[id]
		table.insert(staff, {
			id = id,
			name = candidate.name,
			role = candidate.role,
			wage = candidate.wage,
			hireCost = candidate.hireCost,
			hired = hired ~= nil,
			training = hired and hired.training or 0,
			trainingCost = hired and hired.training < math.clamp(1 + math.floor((profile.level - 1) / 5), 1, 10) and Economy.GetTrainingCost(hired.training) or nil,
			activity = activity and activity.task or (hired and "Waiting for Task" or nil),
			energy = activity and activity.energy or 100,
		})
	end

	local upgrades = {}
	for id, upgrade in Economy.PlayerUpgrades do
		local level = profile.playerUpgrades[id]
		table.insert(upgrades, {
			id = id,
			name = upgrade.name,
			level = level,
			cost = Economy.GetPlayerUpgradeCost(id, level),
		})
	end

	local deliveries = {}
	for _, delivery in profile.pendingDeliveries do
		table.insert(deliveries, {
			name = Economy.Ingredients[delivery.ingredientId].name,
			arrivesIn = math.max(0, delivery.arrivesAt - os.time()),
		})
	end

	local furniture = {}
	for id, item in Meta.Furniture do
		table.insert(furniture, {
			id = id,
			name = item.name,
			theme = item.theme,
			cost = item.cost,
			ambience = item.ambience,
			premium = item.premium == true,
			owned = profile.furnitureOwned[id] or 0,
		})
	end

	local placements = {}
	for _, placement in profile.furniturePlacements do
		local item = Meta.Furniture[placement.itemId]
		if item then
			table.insert(placements, {
				id = placement.id,
				itemId = placement.itemId,
				name = item.name,
				x = placement.x,
				z = placement.z,
				rotation = placement.rotation,
			})
		end
	end

	local challenges = {}
	for _, progress in profile.dailyChallenges do
		for _, challenge in Meta.Challenges do
			if challenge.id == progress.id then
				table.insert(challenges, {
					id = progress.id,
					description = challenge.description,
					progress = progress.progress,
					target = progress.target,
					claimed = progress.claimed,
					rewardCash = challenge.rewardCash,
					rewardXP = challenge.rewardXP,
				})
				break
			end
		end
	end

	local activeEvent = EventService.Current
	local currentExpansion = Meta.GetExpansion(profile.expansion)
	local nextExpansion = Meta.GetExpansion(profile.expansion + 1)
	local nextUnlock = Meta.GetNextUnlock(profile.level)

	return {
		cash = profile.cash,
		xp = profile.xp,
		level = profile.level,
		day = DayService.Day,
		period = DayService.GetPeriod().name,
		timeLeft = DayService.TimeLeft,
		orders = orders,
		waitingCount = OrderService.GetWaitingCount(player),
		held = held,
		inventory = inventory,
		equipment = equipment,
		staff = staff,
		staffCount = staffCount,
		staffSlots = staffSlots,
		upgrades = upgrades,
		deliveries = deliveries,
		interactionLevel = profile.playerUpgrades.Interaction,
		reputation = profile.reputation,
		fame = ReputationService.GetFame(profile),
		ambience = BuildService.GetAmbience(player),
		completedOrders = profile.completedOrders,
		legacyStars = profile.legacyStars or 0,
		lifetimeCash = profile.lifetimeCash or profile.cash,
		furniture = furniture,
		placements = placements,
		expansion = currentExpansion.name,
		expansionLevel = profile.expansion,
		expansionFloors = currentExpansion.floorCount,
		nextExpansion = {
			name = nextExpansion.name,
			cost = nextExpansion.cost,
			floorCount = nextExpansion.floorCount,
		},
		challenges = challenges,
		loginStreak = profile.loginStreak,
		dailyClaimable = profile.lastDailyClaimDay ~= math.floor(os.time() / 86400),
		settings = profile.settings,
		menu = profile.menu,
		event = activeEvent and {
			id = activeEvent.id,
			name = activeEvent.name,
			description = activeEvent.description,
			icon = activeEvent.icon,
			color = activeEvent.color,
			endsIn = math.max(0, activeEvent.endsAt - os.time()),
		} or nil,
		gamepasses = profile.purchasedGamepasses,
		nextUnlock = nextUnlock,
		lotName = WorldService.GetLotName(player),
		features = FeatureService.GetState(player),
		weather = workspace:GetAttribute("AffogatoWeather") or "Sunny",
		season = workspace:GetAttribute("AffogatoSeason") or "Spring",
		liveOps = LiveOpsService.GetState(),
		socialCafes = (function()
			local rows = {}
			for _, other in Players:GetPlayers() do
				if other ~= player then
					local otherProfile = ProfileService.Get(other)
					if otherProfile then
						table.insert(rows, {
							userId = other.UserId,
							name = other.DisplayName,
							level = otherProfile.level,
							reputation = otherProfile.reputation,
							orders = otherProfile.completedOrders,
						})
					end
				end
			end
			return rows
		end)(),
	}
end

local refreshLeaderstats: (Player) -> ()

local function pushState(player: Player)
	local state = serializeState(player)
	if state then
		WorldService.UpdateTray(
			player,
			PreparationService.GetPrepared(player),
			PreparationService.GetCapacity(player)
		)
		stateRemote:FireClient(player, state)
		refreshLeaderstats(player)
	end
end

local function pushAll()
	for _, player in Players:GetPlayers() do
		pushState(player)
	end
end

local function ensureLeaderstats(player: Player)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end

	local cash = folder:FindFirstChild("Cash") or Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = folder

	local level = folder:FindFirstChild("Level") or Instance.new("IntValue")
	level.Name = "Level"
	level.Parent = folder

	local reputation = folder:FindFirstChild("Reputation") or Instance.new("NumberValue")
	reputation.Name = "Reputation"
	reputation.Parent = folder

	return cash, level, reputation
end

refreshLeaderstats = function(player: Player)
	local profile = ProfileService.Get(player)
	if not profile then return end
	local cash, level, reputation = ensureLeaderstats(player)
	cash.Value = math.floor(profile.cash)
	level.Value = math.floor(profile.level)
	reputation.Value = math.floor(profile.reputation * 100) / 100
end

local function loadPlayer(player: Player)
	ProfileService.Load(player)
	local loadedProfile = ProfileService.Get(player)
	if loadedProfile then player:SetAttribute("AffogatoCompletedOrders", loadedProfile.completedOrders) end
	WorldService.AssignLot(player)
	EconomyService.ApplyCharacter(player)
	BuildService.LoadPlayer(player)
	WorldService.RefreshCafeStyle(player, ProfileService.Get(player))
	WorldService.RefreshEquipment(player, ProfileService.Get(player))
	FeatureService.OnLoad(player)
	WorldService.RefreshFeatures(player, ProfileService.Get(player))
	MonetizationService.RefreshPasses(player)

	local dailyMessage = ProgressionService.OnLoad(player)
	if dailyMessage then
		notifyRemote:FireClient(player, dailyMessage, true)
	end

	OrderService.StartPlayer(player)
	refreshLeaderstats(player)
	WorldService.UpdateLeaderboards(ProfileService)
	pushState(player)
end

Players.PlayerAdded:Connect(loadPlayer)

Players.PlayerRemoving:Connect(function(player)
	OrderService.StopPlayer(player)
	PreparationService.Cleanup(player)
	ProfileService.Save(player, true)
	WorldService.ReleaseLot(player)
	ProfileService.Release(player)
end)

for _, player in Players:GetPlayers() do
	task.spawn(loadPlayer, player)
end

task.defer(function()
	WorldService.SetPeriodLighting(DayService.GetPeriod().name)
end)

local wagesPaidForDay = DayService.Day
DayService.Changed.Event:Connect(function()
	workspace:SetAttribute("AffogatoPeriod", DayService.GetPeriod().name)
	WorldService.SetPeriodLighting(DayService.GetPeriod().name)
	if DayService.Day ~= wagesPaidForDay then
		wagesPaidForDay = DayService.Day
		for _, player in Players:GetPlayers() do
			local message = EconomyService.PayWages(player)
			if message then notifyRemote:FireClient(player, message, true) end
			FeatureService.OnNewDay(player, DayService.Day)
		end
		LiveOpsService.NewDay(DayService.Day)
	end
	pushAll()
end)

OrderService.Changed.Event:Connect(function(player: Player)
	pushState(player)
end)

EconomyService.Changed.Event:Connect(function(player)
	if player then
		WorldService.RefreshEquipment(player, ProfileService.Get(player))
		pushState(player)
	else
		pushAll()
	end
end)

BuildService.Changed.Event:Connect(function(player)
	WorldService.RefreshCafeStyle(player, ProfileService.Get(player))
	pushState(player)
end)

ProgressionService.Changed.Event:Connect(function(player)
	pushState(player)
end)

MonetizationService.Changed.Event:Connect(function(player)
	WorldService.RefreshFeatures(player, ProfileService.Get(player))
	pushState(player)
end)

CodeService.Changed.Event:Connect(function(player)
	WorldService.RefreshFeatures(player, ProfileService.Get(player))
	pushState(player)
end)


FeatureService.Changed.Event:Connect(function(player)
	pushState(player)
end)

FeatureService.WorldChanged.Event:Connect(function(player)
	if player then
		WorldService.RefreshFeatures(player, ProfileService.Get(player))
		pushState(player)
	end
end)

LiveOpsService.Changed.Event:Connect(function(state)
	WorldService.RenderLiveOps(state)
	pushAll()
end)

EventService.Changed.Event:Connect(function(event)
	WorldService.RenderEvent(event)
	for _, player in Players:GetPlayers() do
		notifyRemote:FireClient(
			player,
			event and `{event.icon or "✨"} {event.name}: {event.description}` or "The café event has ended.",
			true
		)
	end
	pushAll()
end)

local function completeOrder(player, message, cash, xp, metrics, staffCompleted: boolean?)
	local ambienceMultiplier = 1 + math.min(BuildService.GetAmbience(player), 100) * 0.001
	local eventCashMultiplier = EventService.GetModifier("earningsMultiplier")
	local eventXPMultiplier = EventService.GetModifier("xpMultiplier")
	local finalCash = math.floor(
		cash
			* MonetizationService.GetEarningsMultiplier(player)
			* ambienceMultiplier
			* eventCashMultiplier
			+ 0.5
	)
	local finalXP = math.floor(xp * eventXPMultiplier + 0.5)

	ProfileService.Award(player, finalCash, finalXP)
	WorldService.RegisterPulse(player, finalCash)
	ReputationService.RecordOrder(player, metrics)
	FeatureService.RecordOrder(player, metrics, finalCash, finalXP, staffCompleted)
	player:SetAttribute("AffogatoCompletedOrders", (player:GetAttribute("AffogatoCompletedOrders") or 0) + 1)
	LiveOpsService.RecordOrder()
	ProgressionService.Record(player, "ServeOrders", 1)
	ProgressionService.Record(player, "EarnCash", finalCash)

	if metrics.quality >= 0.9 and metrics.speed >= 0.75 then
		ProgressionService.Record(player, "PerfectOrders", 1)
	end
	if metrics.customerType == "Influencer" and metrics.quality >= 0.85 then
		EventService.StartEvent("ViralPost")
	end

	notifyRemote:FireClient(
		player,
		staffCompleted and `Staff: {message}` or message,
		true
	)
	pushState(player)
end

StaffService.CompletedOrder.Event:Connect(function(player, message, cash, xp, metrics)
	completeOrder(player, message, cash, xp, metrics, true)
end)


task.spawn(function()
	while task.wait(5) do
		WorldService.UpdateLeaderboards(ProfileService)
	end
end)


-- Affogato weather rotation: visual seasons/weather influence the city without
-- requiring external assets.
task.spawn(function()
	local weatherIds = { "Sunny", "Rain", "Blossoms", "Fog", "Heat", "Snow", "Storm" }
	local seasons = { "Spring", "Summer", "Autumn", "Winter" }
	local weatherIndex = 1
	while true do
		local seasonIndex = math.floor((DayService.Day - 1) / 4) % #seasons + 1
		local season = seasons[seasonIndex]
		local weather = weatherIds[weatherIndex]
		if season == "Winter" and weatherIndex % 2 == 0 then weather = "Snow" end
		if season == "Spring" and weatherIndex % 3 == 0 then weather = "Blossoms" end
		WorldService.ApplyWeather(weather, season)
		pushAll()
		weatherIndex = weatherIndex % #weatherIds + 1
		task.wait(240)
	end
end)

local lastRemoteAction: { [Player]: number } = {}

actionRemote.OnServerInvoke = function(player: Player, action: string, payload: any)
	if action == "GetState" then
		return true, serializeState(player)
	end
	local now = os.clock()
	if now - (lastRemoteAction[player] or 0) < 0.1 then
		return false, "One moment…"
	end
	lastRemoteAction[player] = now

	if action == "TakeOrder" then
		local orderId = tonumber(payload)
		if not orderId then return false, "Invalid customer." end
		local success, message = OrderService.Accept(player, orderId)
		notifyRemote:FireClient(player, message, success)
		pushState(player)
		return success, message
	end

	if action == "Serve" then
		local profile = ProfileService.Get(player)
		local registerTier = profile and profile.equipment.Register or 1
		local registerSpeed = Economy.GetEquipmentTier("Register", registerTier).speed
		local success, message, cash, xp, metrics = OrderService.TryComplete(
			player,
			PreparationService.GetPrepared(player),
			registerSpeed,
			tonumber(payload)
		)

		if success then
			completeOrder(player, message, cash, xp, metrics)
		else
			notifyRemote:FireClient(player, message, false)
		end
		return success, message
	end

	local success, message

	if action == "RedeemCode" then
		success, message = CodeService.Redeem(player, payload)
		notifyRemote:FireClient(player, message, success)
		pushState(player)
		return success, message
	end


	if action == "Life/CleanDishes" then
		local cleaned = WorldService.CleanDishes(player, tostring(payload))
		success, message = cleaned, cleaned and "Table cleared ✨" or "Those dishes are already gone."
	elseif action == "Life/HandleComplaint" then
		success, message = OrderService.HandleComplaint(player, tonumber(payload) or 0)
	elseif action == "Life/Transit" then
		success = WorldService.TeleportDistrict(player, tostring(payload))
		message = success and `Travelled to {tostring(payload)}.` or "That district is unavailable."
	elseif string.match(action, "^Life/") then
		local handled
		handled, success, message = FeatureService.HandleAction(player, action, payload)
		if handled then
			notifyRemote:FireClient(player, message, success)
			pushState(player)
			return success, message
		end
	elseif action == "OrderSupply" and type(payload) == "table" then
		success, message = EconomyService.OrderSupply(
			player,
			tostring(payload.supplierId),
			tostring(payload.ingredientId)
		)
	elseif action == "UpgradeEquipment" then
		success, message = EconomyService.UpgradeEquipment(player, tostring(payload))
	elseif action == "UpgradePlayer" then
		success, message = EconomyService.UpgradePlayer(player, tostring(payload))
	elseif action == "HireStaff" then
		success, message = EconomyService.HireStaff(player, tostring(payload))
	elseif action == "TrainStaff" then
		success, message = EconomyService.TrainStaff(player, tostring(payload))
	elseif action == "BuyFurniture" then
		success, message = BuildService.Buy(player, tostring(payload))
	elseif action == "PlaceFurniture" and type(payload) == "table" then
		success, message = BuildService.Place(
			player,
			tostring(payload.itemId),
			tonumber(payload.x) or 0,
			tonumber(payload.z) or 0,
			tonumber(payload.rotation)
		)
	elseif action == "EditFurniture" and type(payload) == "table" then
		success, message = BuildService.Edit(
			player,
			tostring(payload.edit),
			tostring(payload.placementId),
			tonumber(payload.x),
			tonumber(payload.z)
		)
	elseif action == "ExpandCafe" then
		success, message = BuildService.Expand(player)
	elseif action == "ClaimChallenge" then
		success, message = ProgressionService.Claim(player, tostring(payload))
	elseif action == "ClaimDaily" then
		success, message = ProgressionService.ClaimDaily(player)
	elseif action == "UpdateSetting" and type(payload) == "table" then
		local profile = ProfileService.Get(player)
		local validOrderMode = payload.key == "autoTakeOrders"
			and table.find({ "Off", "Hosts Only", "Hosts + Servers" }, payload.value) ~= nil
		local validBoolean = profile and type(profile.settings[payload.key]) == "boolean" and type(payload.value) == "boolean"
		if profile and profile.settings[payload.key] ~= nil and (validOrderMode or validBoolean) then
			profile.settings[payload.key] = payload.value
			success, message = true, "Setting updated."
		end
	elseif action == "ToggleMenuItem" then
		local profile = ProfileService.Get(player)
		local recipeId = tostring(payload)
		if profile and Recipes.ById[recipeId] and profile.level >= (Recipes.ById[recipeId].unlockLevel or 1) then
			local found
			for index, id in profile.menu do
				if id == recipeId then found = index break end
			end

			if found then
				if #profile.menu <= 1 then
					success, message = false, "Your menu needs at least one item."
				else
					table.remove(profile.menu, found)
					success, message = true, "Item removed from your menu."
				end
			else
				table.insert(profile.menu, recipeId)
				success, message = true, "Item added to your menu."
			end
		end
	end

	if success ~= nil then
		notifyRemote:FireClient(player, message, success)
		pushState(player)
		return success, message
	end

	return false, "Unknown action."
end

preparationRemote.OnServerInvoke = function(player: Player, action: string, payload: any)
	if action == "Start" and type(payload) == "table" then
		return PreparationService.StartRecipe(
			player,
			tostring(payload.recipeId),
			tostring(payload.station)
		)
	elseif action == "Step" then
		local success, result = PreparationService.CompleteStep(player, tonumber(payload) or 0)

		if success and type(result) == "table" and result.completed then
			notifyRemote:FireClient(player, `{result.displayName} ready!`, true)
			pushState(player)

			if Recipes.ById[result.recipeId].category == "Affogato" then
				ProgressionService.Record(player, "MakeAffogato", 1)
			end
		end

		return success, result
	elseif action == "Cancel" then
		PreparationService.Cancel(player)
		return true
	end

	return false, "Unknown preparation action."
end
