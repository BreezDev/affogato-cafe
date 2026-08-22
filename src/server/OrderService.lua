--!strict

local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Affogato.Config)
local Recipes = require(game.ReplicatedStorage.Affogato.Recipes)
local Meta = require(game.ReplicatedStorage.Affogato.Meta)
local FeatureCatalog = require(game.ReplicatedStorage.Affogato.FeatureCatalog)

local OrderService = {}
OrderService.Changed = Instance.new("BindableEvent")

export type Order = {
	id: number,
	items: { string },
	createdAt: number,
	acceptedAt: number?,
	accepted: boolean,
	patience: number,
	happiness: number,
	tipPotential: number,
	model: Model,
	customerType: string,
	customerTypeId: string,
	customerName: string,
	seatIndex: number?,
	spendingMultiplier: number,
	groupType: string,
	groupSize: number,
	personality: string,
	state: string,
	servedAt: number?,
}

local queues: { [Player]: { Order } } = {}
local nextIds: { [Player]: number } = {}
local running: { [Player]: boolean } = {}

local worldService
local dayService
local eventService
local profileService

local function getQueue(player: Player): { Order }
	queues[player] = queues[player] or {}
	return queues[player]
end

function OrderService.GetQueue(player: Player): { Order }
	return getQueue(player)
end

function OrderService.GetAcceptedQueue(player: Player): { Order }
	local result = {}
	for _, order in getQueue(player) do
		if order.accepted then
			table.insert(result, order)
		end
	end
	return result
end

function OrderService.GetWaitingCount(player: Player): number
	local count = 0
	for _, order in getQueue(player) do
		if not order.accepted then count += 1 end
	end
	return count
end

local CUSTOMER_NAMES = {
	"Amelia", "Ari", "Ava", "Bella", "Chloe", "Daisy", "Ella", "Emi",
	"Evie", "Faye", "Gia", "Hana", "Hazel", "Ivy", "Jade", "Juno",
	"Kai", "Lena", "Lily", "Luca", "Mae", "Maya", "Mia", "Mina",
	"Nico", "Noa", "Nora", "Olive", "Poppy", "Remi", "Rin", "Ruby",
	"Sage", "Sofia", "Sunny", "Theo", "Vivi", "Willow", "Yuki", "Zoe",
}

local function customerName(id: number): string
	return CUSTOMER_NAMES[(id - 1) % #CUSTOMER_NAMES + 1]
end

local function choosePersonality(customerTypeId: string): (string, any)
	local forced = customerTypeId == "Influencer" and "Influencer"
		or customerTypeId == "FoodCritic" and "Critic"
		or customerTypeId == "Celebrity" and "Celebrity"
		or customerTypeId == "Tourist" and "Tourist"
		or customerTypeId == "Regular" and "Regular"
	if forced then return forced, FeatureCatalog.Personalities[forced] end

	local ids = { "Chill", "Impatient", "Picky", "Generous", "Foodie", "Regular" }
	local id = ids[math.random(1, #ids)]
	return id, FeatureCatalog.Personalities[id]
end

local function chooseGroup(customerTypeId: string): (string, number, any)
	local id = "Solo"
	if eventService and eventService.Current and eventService.Current.id == "BirthdayParty" then
		id = "Birthday"
	elseif customerTypeId == "ParentChild" then
		id = "Family"
	elseif customerTypeId == "OfficeWorker" then
		id = math.random() < 0.7 and "Office" or "Solo"
	elseif customerTypeId == "Influencer" then
		id = "InfluencerCrew"
	elseif customerTypeId == "Tourist" then
		id = "Tourists"
	elseif math.random() < 0.28 then
		id = math.random() < 0.55 and "Couple" or "Friends"
	end

	local data = FeatureCatalog.CustomerGroups[id]
	local size = math.random(data.min, data.max)
	return id, size, data
end

local function selectCustomerType(player: Player)
	if eventService.Current and eventService.Current.id == "AfterSchool" and math.random() < 0.7 then
		return { id = "Student", data = Meta.CustomerTypes.Student }
	end
	if eventService.Current and eventService.Current.id == "BirthdayParty" and math.random() < 0.65 then
		return { id = "ParentChild", data = Meta.CustomerTypes.ParentChild }
	end

	local profile = profileService.Get(player)
	local reputation = profile and profile.reputation or 1
	local choices = {}

	for id, customer in Meta.CustomerTypes do
		local rareMultiplier = eventService and eventService.GetModifier("rareCustomerMultiplier") or 1
		if reputation >= (customer.minReputation or 1)
			and (not customer.rare or math.random() < math.min(0.65, 0.08 * rareMultiplier))
		then
			table.insert(choices, { id = id, data = customer })
		end
	end

	return choices[math.random(1, #choices)]
end

local function selectItem(player: Player, preferences: { string }, category: string?): string
	local profile = profileService.Get(player)
	local enabled = {}
	local level = profile and profile.level or 1

	if profile then
		for _, id in profile.menu do enabled[id] = true end
	end

	local function allowed(recipe): boolean
		if not recipe or level < (recipe.unlockLevel or 1) then return false end
		if next(enabled) ~= nil and not enabled[recipe.id] then return false end
		if category and recipe.category ~= category then return false end

		-- Never generate tickets for stations the owner has not built yet.
		local basicStations = { Coffee = true, Affogato = true, Bakery = true }
		if not basicStations[recipe.station] then
			local stations = profile
				and profile.features
				and profile.features.stations
				or {}
			if not stations[recipe.station] then return false end
		end

		-- Secret recipes stay out of normal traffic until discovered.
		if recipe.secret then
			local discovered = profile
				and profile.features
				and profile.features.secretRecipes
				or {}
			if not discovered[recipe.id] then return false end
		end
		return true
	end

	local choices = {}
	for _, id in preferences do
		local recipe = Recipes.ById[id]
		if allowed(recipe) then table.insert(choices, id) end
	end

	if #choices == 0 then
		for _, recipe in Recipes.List do
			if allowed(recipe) then table.insert(choices, recipe.id) end
		end
	end

	if #choices == 0 then
		for _, recipe in Recipes.List do
			if level >= (recipe.unlockLevel or 1)
				and (not category or recipe.category == category)
			then
				table.insert(choices, recipe.id)
			end
		end
	end

	assert(#choices > 0, "No unlocked recipe available for requested category")
	return choices[math.random(1, #choices)]
end

local function refreshPositions(player: Player)
	local waitingIndex = 0
	for _, order in getQueue(player) do
		if not order.accepted then
			waitingIndex += 1
			if worldService.MoveCustomer then
				worldService.MoveCustomer(player, order.model, waitingIndex)
			end
		end
	end
end

function OrderService.Spawn(player: Player)
	if not player.Parent then return end
	local queue = getQueue(player)
	if #queue >= Config.MaximumQueueSize then return end
	if not profileService.Get(player) or not worldService.GetCafe(player) then return end

	local period = dayService.GetPeriod()
	local customer = selectCustomerType(player)
	local personalityId, personality = choosePersonality(customer.id)
	local groupId, groupSize, group = chooseGroup(customer.id)
	local preferences = period.preferences
	if eventService.Current and eventService.Current.data.preferences then
		preferences = eventService.Current.data.preferences
	end

	local items = { selectItem(player, preferences) }
	local eventExtraChance = eventService
		and eventService.Current
		and eventService.Current.data
		and eventService.Current.data.extraItemChance
	local secondItemChance = math.clamp(
		type(eventExtraChance) == "number" and eventExtraChance or 0.38,
		0.18,
		0.92
	)
	if customer.id == "ParentChild" or math.random() < secondItemChance then
		local first = Recipes.ById[items[1]]
		local secondCategory = first.category == "Bakery" and "Drink" or "Bakery"
		table.insert(items, selectItem(player, period.preferences, secondCategory))
	end
	-- Group tickets can contain more items, but remain bounded by normal tray progression.
	if #items < math.min(4, groupSize) and groupSize >= 3 and math.random() < 0.75 then
		table.insert(items, selectItem(player, period.preferences))
	end

	local id = nextIds[player] or 1
	local displayName = customerName(id + player.UserId % #CUSTOMER_NAMES)
	local customerModel = worldService.CreateCustomer(player, id, #queue + 1, customer.id, displayName)
	if groupSize > 1 and worldService.AddCustomerCompanions then
		worldService.AddCustomerCompanions(player, customerModel, groupSize - 1, customer.id, id)
	end

	local order: Order = {
		id = id,
		items = items,
		createdAt = workspace:GetServerTimeNow(),
		acceptedAt = nil,
		accepted = false,
		patience = Config.CustomerPatienceSeconds
			* customer.data.patience
			* personality.patience
			* (eventService and eventService.GetModifier("patienceMultiplier") or 1),
		happiness = 100,
		tipPotential = math.random(15, 30) / 100
			* customer.data.tip
			* personality.tip
			* group.tip
			* (eventService and eventService.GetModifier("tipMultiplier") or 1),
		model = customerModel,
		customerType = customer.data.name,
		customerTypeId = customer.id,
		customerName = displayName,
		seatIndex = nil,
		spendingMultiplier = customer.data.spending,
		groupType = group.name,
		groupSize = groupSize,
		personality = personality.name,
		state = "Entering",
		servedAt = nil,
	}

	nextIds[player] = id + 1
	table.insert(queue, order)
	if worldService.SeatCustomer then
		order.seatIndex = worldService.SeatCustomer(player, customerModel, id)
	end
	order.state = order.seatIndex and "ReadyToOrder" or "WaitingForSeat"
	if worldService.SetCustomerState then
		worldService.SetCustomerState(customerModel, order.state, personality.name, id)
	end
	worldService.UpdateCustomerMeter(customerModel, 100, false)
	OrderService.Changed:Fire(player)
end

function OrderService.Accept(player: Player, orderId: number): (boolean, string)
	for _, order in getQueue(player) do
		if order.id == orderId then
			if order.accepted then return false, "You already took this order." end
			order.accepted = true
			order.state = "WaitingForFood"
			order.acceptedAt = workspace:GetServerTimeNow()
			if not order.seatIndex and worldService.SeatCustomer then
				order.seatIndex = worldService.SeatCustomer(player, order.model, order.id)
			end
			worldService.UpdateCustomerMeter(order.model, order.happiness, true)
			if worldService.SetCustomerState then
				worldService.SetCustomerState(order.model, order.state, order.personality, order.id)
			end
			refreshPositions(player)
			OrderService.Changed:Fire(player)

			local names = {}
			for _, id in order.items do
				table.insert(names, Recipes.ById[id].displayName)
			end
			return true, `{order.customerName}: {table.concat(names, " + ")}`
		end
	end
	return false, "That customer is no longer waiting."
end

function OrderService.AcceptNext(player: Player): (boolean, string)
	for _, order in getQueue(player) do
		if not order.accepted then
			return OrderService.Accept(player, order.id)
		end
	end
	return false, "No customer is waiting to order."
end

function OrderService.TryComplete(
	player: Player,
	prepared: { any },
	serviceSpeedMultiplier: number?,
	targetOrderId: number?
): (boolean, string, number, number, any)
	local queue = getQueue(player)
	local orderIndex: number? = nil
	local order: Order? = nil

	for index, candidate in queue do
		if candidate.accepted and candidate.state == "WaitingForFood"
			and (not targetOrderId or candidate.id == targetOrderId)
		then
			orderIndex = index
			order = candidate
			break
		end
	end

	if not order or not orderIndex then
		return false, "Take a customer's order first.", 0, 0, nil
	end
	if #prepared < #order.items then
		return false, "Prepare every item on the active ticket first.", 0, 0, nil
	end

	local used = {}
	local accuracy = 1
	local qualityTotal = 0

	for _, requested in order.items do
		local match
		for index, item in prepared do
			if not used[index] and item.recipeId == requested then
				match = index
				break
			end
		end
		if match then
			used[match] = true
			qualityTotal += prepared[match].quality
		else
			accuracy = 0
		end
	end

	if accuracy == 0 then
		return false, "Those items do not match the active customer's order.", 0, 0, nil
	end

	local elapsed = workspace:GetServerTimeNow() - (order.acceptedAt or order.createdAt)
	local effectiveElapsed = elapsed / (serviceSpeedMultiplier or 1)
	local speed = math.clamp(1 - effectiveElapsed / order.patience, 0, 1)
	local quality = qualityTotal / #order.items

	local subtotal = 0
	local pricePressure = 0
	local profile = profileService.Get(player)
	local prices = profile and profile.features and profile.features.menuPrices or {}
	for _, id in order.items do
		local basePrice = Recipes.ById[id].price
		local actualPrice = tonumber(prices[id]) or basePrice
		subtotal += actualPrice
		pricePressure += math.max(0, actualPrice / math.max(1, basePrice) - 1)
	end
	pricePressure /= math.max(1, #order.items)
	subtotal = math.floor(subtotal * order.spendingMultiplier + 0.5)

	-- Customers tolerate a little premium pricing, but huge markups make tips and
	-- reviews softer. This makes the menu-price editor a real business decision.
	local pricingSatisfaction = math.clamp(1 - pricePressure * 0.22, 0.62, 1)

	-- Whole-café ambience matters: clean tables, music, pets, and investments
	-- create small but meaningful service bonuses.
	local cleanliness = worldService.GetCleanliness and math.clamp(worldService.GetCleanliness(player) / 100, 0.55, 1) or 1
	local features = profile and profile.features
	local musicBonus = features and features.music and 1.02 or 1
	local petBonus = features and features.equippedPet and 1.025 or 1
	local maintenance = features and features.investments and (features.investments.Maintenance or 0) or 0
	local ambienceQuality = math.clamp(0.88 + cleanliness * 0.12 + maintenance * 0.004, 0.85, 1.08)

	quality *= pricingSatisfaction * ambienceQuality
	local tip = math.floor(
		subtotal
			* order.tipPotential
			* pricingSatisfaction
			* musicBonus
			* petBonus
			* cleanliness
			* (0.35 + 0.35 * speed + 0.3 * quality)
			+ 0.5
	)
	local cash = subtotal + tip
	local xp = 6 * #order.items + (quality >= 0.9 and 3 or 0)

	for index = #prepared, 1, -1 do
		if used[index] then table.remove(prepared, index) end
	end

	order.accepted = false
	order.state = "Eating"
	order.servedAt = workspace:GetServerTimeNow()
	if worldService.BeginCustomerMeal then
		worldService.BeginCustomerMeal(player, order.model, order.items, order.personality, order.id)
	end
	OrderService.Changed:Fire(player)

	-- Keep the party physically at its table long enough for the meal, reactions,
	-- and dishes to be readable. Rewards are still granted at delivery time.
	task.delay(math.clamp(7 + #order.items * 2, 9, 15), function()
		if not order.model or not order.model.Parent then return end
		order.state = "Finished"
		if worldService.SetCustomerState then
			worldService.SetCustomerState(order.model, "Finished", order.personality, order.id)
		end
		task.wait(1.5)
		for index, candidate in getQueue(player) do
			if candidate == order then
				table.remove(getQueue(player), index)
				break
			end
		end
		worldService.SendCustomerAway(player, order.model, true)
		refreshPositions(player)
		OrderService.Changed:Fire(player)
	end)

	local score = speed * 0.4 + quality * 0.6
	local reaction = score >= 0.9 and "This is SO good!"
		or score >= 0.6 and "Thank you!"
		or "I've been waiting forever!"

	return true,
		`{order.customerName}: “{reaction}” +${cash} (${tip} tip)`,
		cash,
		xp,
		{
			accuracy = accuracy,
			speed = speed,
			quality = quality,
			customerType = order.customerType,
			customerTypeId = order.customerTypeId,
			customerName = order.customerName,
			groupType = order.groupType,
			groupSize = order.groupSize,
			personality = order.personality,
			happiness = order.happiness / 100,
		}
end

function OrderService.HandleComplaint(player: Player, orderId: number): (boolean, string)
	for _, order in getQueue(player) do
		if order.id == orderId and order.accepted then
			order.patience += 18
			order.happiness = math.min(100, order.happiness + 18)
			worldService.UpdateCustomerMeter(order.model, order.happiness, true)
			OrderService.Changed:Fire(player)
			return true, `${order.customerName} feels better after you checked in ♡`
		end
	end
	return false, "That table no longer needs help."
end

function OrderService.StartPlayer(player: Player)
	if running[player] then return end
	running[player] = true
	queues[player] = queues[player] or {}
	nextIds[player] = nextIds[player] or 1

	task.spawn(function()
		task.wait(2)
		if running[player] and player.Parent then OrderService.Spawn(player) end

		while running[player] and player.Parent do
			local profile = profileService.Get(player)
			local marketing = profile and profile.features and profile.features.investments and (profile.features.investments.Marketing or 0) or 0
			local advertising = profile and profile.features and profile.features.advertising
			local adBoost = advertising and (advertising.endsAt or 0) > os.time() and 0.82 or 1
			local weather = workspace:GetAttribute("AffogatoWeather")
			local weatherFactor = weather == "Rain" and 0.9
				or weather == "Blossoms" and 0.85
				or weather == "Storm" and 1.15
				or weather == "Heat" and 0.92
				or 1
			local marketingFactor = math.max(0.68, 1 - marketing * 0.035)
			task.wait(
				dayService.GetPeriod().spawnInterval
					* eventService.GetModifier("spawnMultiplier")
					* weatherFactor
					* marketingFactor
					* adBoost
			)
			if running[player] and player.Parent then OrderService.Spawn(player) end
		end
	end)
end

function OrderService.StopPlayer(player: Player)
	running[player] = nil
	for _, order in getQueue(player) do
		if order.model and order.model.Parent then order.model:Destroy() end
	end
	queues[player] = nil
	nextIds[player] = nil
end

function OrderService.Start(world, day, events, profiles)
	worldService = world
	dayService = day
	eventService = events
	profileService = profiles

	task.spawn(function()
		while task.wait(1) do
			for player, queue in queues do
				if player.Parent then
					local changed = false
					for index = #queue, 1, -1 do
						local order = queue[index]
						if order.state == "WaitingForSeat" and worldService.SeatCustomer then
							order.seatIndex = worldService.SeatCustomer(player, order.model, order.id)
							if order.seatIndex then
								order.state = "ReadyToOrder"
								if worldService.SetCustomerState then
									worldService.SetCustomerState(order.model, order.state, order.personality, order.id)
								end
								changed = true
							end
						end
						if order.state == "Eating" or order.state == "Finished" then continue end
						local elapsed = workspace:GetServerTimeNow() - order.createdAt
						order.happiness = math.floor(math.clamp(100 * (1 - elapsed / order.patience), 0, 100))
						worldService.UpdateCustomerMeter(order.model, order.happiness, order.accepted)
						if order.accepted
							and order.happiness <= 42
							and worldService.ShowComplaintPrompt
						then
							worldService.ShowComplaintPrompt(player, order.model, order.id)
						end

						if elapsed >= order.patience then
							worldService.SendCustomerAway(player, order.model, false)
							table.remove(queue, index)
							changed = true
						end
					end

					if changed then
						refreshPositions(player)
						OrderService.Changed:Fire(player)
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(OrderService.StopPlayer)
end

return OrderService
