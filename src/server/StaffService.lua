--!strict

local Players = game:GetService("Players")
local Economy = require(game.ReplicatedStorage.Affogato.Economy)
local Recipes = require(game.ReplicatedStorage.Affogato.Recipes)

local StaffService = {}
StaffService.CompletedOrder = Instance.new("BindableEvent")

local profiles
local economy
local preparation
local orders
local world

local lastWork: { [Player]: { [string]: number } } = {}
local visibleStaff: { [Player]: { [string]: boolean } } = {}
local activities: { [Player]: { [string]: any } } = {}

local function setActivity(player: Player, staffId: string, employee, candidate, taskName: string, target: string?)
	activities[player] = activities[player] or {}
	local state = { task = taskName, target = target, energy = 100 }
	local profile = profiles.Get(player)
	local meta = profile and profile.features and profile.features.staffMeta and profile.features.staffMeta[staffId]
	state.energy = meta and math.floor(meta.energy or 100) or 100
	activities[player][staffId] = state
	if world.UpdateStaffStatus then world.UpdateStaffStatus(player, staffId, candidate, employee.training, taskName, target) end
end

function StaffService.GetActivities(player: Player)
	return activities[player] or {}
end

local function neededRecipe(player: Player, role: string): string?
	local order = orders.GetAcceptedQueue(player)[1]
	if not order then return nil end

	local heldCounts = {}
	for _, item in preparation.GetPrepared(player) do
		heldCounts[item.recipeId] = (heldCounts[item.recipeId] or 0) + 1
	end

	for _, id in order.items do
		if (heldCounts[id] or 0) > 0 then
			heldCounts[id] -= 1
		else
			local category = Recipes.ById[id].category
			if (role == "Barista" and (category == "Drink" or category == "Affogato"))
				or (role == "Baker" and category == "Bakery")
			then
				return id
			end
		end
	end

	return nil
end

local function syncVisibleStaff(player: Player, profile)
	visibleStaff[player] = visibleStaff[player] or {}
	local seen = {}

	for staffId in profile.staff do
		local candidate = Economy.Staff[staffId]
		if candidate then
			seen[staffId] = true
			if not visibleStaff[player][staffId] then
				local model = world.EnsureStaff(player, staffId, candidate)
				if model then visibleStaff[player][staffId] = true end
			end
		end
	end

	for staffId in visibleStaff[player] do
		if not seen[staffId] then
			world.RemoveStaff(player, staffId)
			visibleStaff[player][staffId] = nil
		end
	end
end

local function work(player: Player, staffId: string, employee, candidate)
	local profile = profiles.Get(player)
	if not profile then return end
	local staffMeta = profile.features
		and profile.features.staffMeta
		and profile.features.staffMeta[staffId]
	if staffMeta then
		if staffMeta.onBreak or staffMeta.onShift == false then setActivity(player, staffId, employee, candidate, "On Break") return end
		local period = workspace:GetAttribute("AffogatoPeriod") or "Morning"
		local schedule = staffMeta.schedule or "All Day"
		if schedule ~= "All Day" and schedule ~= period then return end
		if (staffMeta.energy or 100) <= 8 then
			staffMeta.onBreak = true
			staffMeta.onShift = false
			return
		end
	end

	lastWork[player] = lastWork[player] or {}
	local now = os.clock()
	local interval = math.max(2.5, 16 - candidate.speed * 1.5 - math.sqrt(employee.training + 1) * 2.1)

	if now - (lastWork[player][staffId] or 0) < interval then return end
	lastWork[player][staffId] = now
	if staffMeta then
		staffMeta.energy = math.max(0, (staffMeta.energy or 100) - 1.5)
	end

	if world.StaffWorkPulse then
		world.StaffWorkPulse(player, staffId, candidate)
	end

	if candidate.role == "Host" then
		if profile.settings.autoTakeOrders == "Off" then setActivity(player, staffId, employee, candidate, "Waiting for Task") return end
		if #orders.GetAcceptedQueue(player) == 0 then
			setActivity(player, staffId, employee, candidate, "Walking to Customer")
			if world.StaffTakeOrderPulse then world.StaffTakeOrderPulse(player, staffId, candidate) end
			local success = orders.AcceptNext(player)
			if success and world.StaffChatBubble then
				world.StaffChatBubble(player, staffId, "Right this way ♡")
			end
		end
		return
	end

	if candidate.role == "Cleaner" or candidate.role == "Dishwasher" then
		if not profile.settings.autoClean then setActivity(player, staffId, employee, candidate, "Waiting for Task") return end
		local dirtyTable = world.PeekDirtyTable and world.PeekDirtyTable(player)
		setActivity(player, staffId, employee, candidate, dirtyTable and (candidate.role == "Cleaner" and `Cleaning Table {dirtyTable}` or "Washing Dishes") or "Waiting for Task")
		if world.CleanAnyDish and world.CleanAnyDish(player) then
			if world.StaffCarryProp then world.StaffCarryProp(player, staffId, candidate.role == "Cleaner" and "Broom" or "Cup", 2.5) end
			if world.StaffChatBubble and math.random() < 0.35 then
				world.StaffChatBubble(player, staffId, "Sparkling clean ✨")
			end
		end
		return
	end

	if candidate.role == "StockClerk" then
		setActivity(player, staffId, employee, candidate, "Restocking")
		if world.StaffCarryProp then world.StaffCarryProp(player, staffId, "Box", 2.5) end
		if world.StaffChatBubble and math.random() < 0.25 then
			world.StaffChatBubble(player, staffId, "Stocked!")
		end
		return
	end

	if candidate.role == "Cashier" or candidate.role == "Manager" then
		setActivity(player, staffId, employee, candidate, "Working at Register")
		local profile = profiles.Get(player)
		if not profile then return end
		if #orders.GetAcceptedQueue(player) == 0 and candidate.role == "Manager" then
			orders.AcceptNext(player)
		end
		local registerSpeed = Economy.GetEquipmentTier("Register", profile.equipment.Register).speed
		local success, message, cash, xp, metrics = orders.TryComplete(
			player,
			preparation.GetPrepared(player),
			registerSpeed * (candidate.role == "Manager" and 1.2 or 1)
		)
		if success then
			if world.StaffCarryProp then world.StaffCarryProp(player, staffId, "Tray", 2.5) end
			StaffService.CompletedOrder:Fire(player, message, cash, xp, metrics)
		end
		return
	end

	if candidate.role == "DeliveryDriver" or candidate.role == "Security" or candidate.role == "SocialMedia" then
		setActivity(player, staffId, employee, candidate, candidate.role == "DeliveryDriver" and "Checking Deliveries" or candidate.role == "Security" and "Watching Entrance" or "Creating Café Post")
		if world.StaffChatBubble and math.random() < 0.18 then
			local line = candidate.role == "DeliveryDriver" and "Delivery run!"
				or candidate.role == "Security" and "All good here."
				or "Posting this ✨"
			world.StaffChatBubble(player, staffId, line)
		end
		return
	end

	if candidate.role == "Server" then
		if not profile.settings.autoServe then setActivity(player, staffId, employee, candidate, "Waiting for Task") return end
		local profile = profiles.Get(player)
		if not profile then return end

		if #orders.GetAcceptedQueue(player) == 0 and profile.settings.autoTakeOrders == "Hosts + Servers" then
			setActivity(player, staffId, employee, candidate, "Taking Order")
			if world.StaffTakeOrderPulse then
				world.StaffTakeOrderPulse(player, staffId, candidate)
				task.wait(0.45)
			end
			orders.AcceptNext(player)
		end

		local registerSpeed = Economy.GetEquipmentTier("Register", profile.equipment.Register).speed
		local servingOrder = orders.GetAcceptedQueue(player)[1]
		local tableNumber = servingOrder and world.GetTableNumber(player, servingOrder.seatIndex)
		setActivity(player, staffId, employee, candidate, tableNumber and `Serving Table {tableNumber}` or "Waiting for Task")
		if world.StaffServePulse then
			world.StaffServePulse(player, staffId, candidate)
		end
		local success, message, cash, xp, metrics = orders.TryComplete(
			player,
			preparation.GetPrepared(player),
			registerSpeed
		)
		if success then
			StaffService.CompletedOrder:Fire(player, message, cash, xp, metrics)
		end
		return
	end

	local recipeId = neededRecipe(player, candidate.role)
	if not recipeId then setActivity(player, staffId, employee, candidate, "Waiting for Task") return end
	setActivity(player, staffId, employee, candidate, candidate.role == "Baker" and `Baking {Recipes.ById[recipeId].displayName}` or `Brewing {Recipes.ById[recipeId].displayName}`)

	local success, _, ingredientQuality = economy.ConsumeRecipe(player, recipeId)
	if not success then return end

	local accuracy = math.clamp(
		0.72 + candidate.accuracy * 0.04 + math.sqrt(employee.training + 1) * 0.018,
		0,
		0.995
	)

	if math.random() > accuracy then
		economy.RefundRecipe(player, recipeId)
		return
	end

	local quality = math.clamp(ingredientQuality * 0.65 + accuracy * 0.35, 0, 1)
	if not preparation.AddPrepared(player, recipeId, quality) then
		economy.RefundRecipe(player, recipeId)
	end
end

function StaffService.Start(profileService, economyService, preparationService, orderService, worldService)
	profiles = profileService
	economy = economyService
	preparation = preparationService
	orders = orderService
	world = worldService

	Players.PlayerRemoving:Connect(function(player)
		lastWork[player] = nil
		activities[player] = nil
		if visibleStaff[player] then
			for staffId in visibleStaff[player] do
				world.RemoveStaff(player, staffId)
			end
		end
		visibleStaff[player] = nil
	end)

	task.spawn(function()
		while task.wait(1) do
			for _, player in Players:GetPlayers() do
				local profile = profiles.Get(player)
				if profile and world.GetCafe(player) then
					syncVisibleStaff(player, profile)
					for staffId, employee in profile.staff do
						local candidate = Economy.Staff[staffId]
						if candidate then
							work(player, staffId, employee, candidate)
						end
					end
				end
			end
		end
	end)
end

return StaffService
