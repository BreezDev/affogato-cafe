--!strict

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Catalog = require(game.ReplicatedStorage.Affogato.FeatureCatalog)
local Recipes = require(game.ReplicatedStorage.Affogato.Recipes)
local Economy = require(game.ReplicatedStorage.Affogato.Economy)

local FeatureService = {}
FeatureService.Changed = Instance.new("BindableEvent")
FeatureService.WorldChanged = Instance.new("BindableEvent")

local profiles
local world
local events

local communityListings = {}

local function deepFill(target, defaults)
	for key, value in defaults do
		if target[key] == nil then
			if type(value) == "table" then
				target[key] = table.clone(value)
				deepFill(target[key], value)
			else
				target[key] = value
			end
		elseif type(value) == "table" and type(target[key]) == "table" then
			deepFill(target[key], value)
		end
	end
end

local function defaults()
	return {
		version = 2,
		reviews = { total = 0, average = 5, recent = {} },
		regulars = {},
		apartments = { owned = false, level = 0, decor = {} },
		deliveries = { level = 0, active = nil, completed = 0 },
		driveThru = { unlocked = false, level = 0 },
		patio = { level = 0, theme = "Blush Garden" },
		rooftop = { level = 0 },
		basement = { level = 0 },
		stations = {},
		discoveredRecipes = {},
		customDrinks = {},
		menuPrices = {},
		supplierReputation = { Budget = 0, Local = 0, Premium = 0 },
		stockroom = { level = 1, boxes = 0, waste = 0 },
		freshness = {},
		dailyReport = { revenue = 0, tips = 0, wages = 0, ingredients = 0, customers = 0, happiness = 0, orders = 0, itemSales = {} },
		analytics = { hourly = {}, demographics = {}, staffOrders = 0 },
		staffMeta = {},
		music = "Cozy Morning",
		petsOwned = {},
		equippedPet = nil,
		petCustomization = { outfit = "Ribbon", bed = "Blush", toy = "Ball" },
		collectibles = {},
		stickers = {},
		title = "NewOwner",
		achievementClaims = {},
		quests = {},
		rivalScore = 0,
		competition = { entered = false, bestScore = 0 },
		catering = { active = nil, completed = 0 },
		privateEvents = { active = nil, completed = 0 },
		serverContribution = 0,
		likesGiven = {},
		likesReceived = 0,
		guestbook = {},
		jobPermissions = {},
		groupCafe = { enabled = false, members = {} },
		prestige = 0,
		franchises = {},
		offlineBank = 0,
		lastSeen = os.time(),
		investments = { Marketing = 0, Delivery = 0, SocialMedia = 0, Maintenance = 0, Training = 0 },
		advertising = { active = nil, endsAt = 0 },
		brand = { cafeName = "", primary = "Blush", logo = "♡", cupStyle = "Classic", bagStyle = "Cream" },
		packaging = "Basic",
		trendingItem = "Latte",
		dailySpecial = Catalog.DailyChallenges[1],
		combo = 0,
		bestCombo = 0,
		tipJar = 0,
		tutorialStep = 0,
		openingSeen = false,
		milestones = {},
		photoMode = { filter = "Warm", frame = "None" },
		secretRecipes = {},
		lore = {},
		apartmentInvites = {},
		ratingGiven = {},
		visits = 0,
		lastClosingDay = 0,
	}
end

local function get(player: Player)
	local profile = profiles.Get(player)
	if not profile then return nil, nil end
	profile.features = type(profile.features) == "table" and profile.features or defaults()
	deepFill(profile.features, defaults())
	return profile, profile.features
end

local function spend(profile, cost: number): boolean
	cost = math.max(0, math.floor(cost))
	if profile.cash < cost then return false end
	profile.cash -= cost
	return true
end

local function award(profile, cash: number)
	local value = math.max(0, math.floor(cash))
	profile.cash += value
	profile.lifetimeCash = (profile.lifetimeCash or 0) + value
end

local function pushRecent(list, value, limit: number?)
	table.insert(list, 1, value)
	while #list > (limit or 8) do table.remove(list) end
end

local function ensureStaffMeta(profile, f)
	for staffId in profile.staff do
		local candidate = Economy.Staff[staffId]
		if candidate and not f.staffMeta[staffId] then
			f.staffMeta[staffId] = {
				role = candidate.role,
				rarity = candidate.rarity or "Common",
				trait = candidate.trait or "Reliable",
				level = 1,
				xp = 0,
				energy = 100,
				onBreak = false,
				onShift = true,
				schedule = "All Day",
				uniform = "Blush",
			}
		end
	end
	for staffId in f.staffMeta do
		if not profile.staff[staffId] then
			f.staffMeta[staffId] = nil
		end
	end
end

local function unlockTitles(profile, f)
	for _, title in Catalog.Titles do
		if profile.completedOrders >= title.requirement then
			f.achievementClaims[`title_{title.id}`] = true
		end
	end
end

function FeatureService.OnLoad(player: Player)
	local profile, f = get(player)
	if not profile or not f then return end

	ensureStaffMeta(profile, f)

	local now = os.time()
	local elapsed = math.max(0, now - (tonumber(f.lastSeen) or now))
	local managerLevel = 0
	for staffId, meta in f.staffMeta do
		if meta.role == "Manager" then
			managerLevel = math.max(managerLevel, tonumber(meta.level) or 0)
		end
	end
	if managerLevel > 0 or next(f.franchises) ~= nil then
		local franchiseCount = 0
		for _ in f.franchises do franchiseCount += 1 end
		local cappedHours = math.min(8, elapsed / 3600)
		f.offlineBank += math.floor(cappedHours * (35 + managerLevel * 12 + franchiseCount * 55))
	end

	f.lastSeen = now
	unlockTitles(profile, f)

	if not f.openingSeen then
		f.openingSeen = true
		f.tutorialStep = math.max(f.tutorialStep, 1)
	end

	FeatureService.WorldChanged:Fire(player)
	FeatureService.Changed:Fire(player)
end

function FeatureService.OnLeave(player: Player)
	local _, f = get(player)
	if f then f.lastSeen = os.time() end
end

function FeatureService.GetState(player: Player)
	local profile, f = get(player)
	if not profile or not f then return nil end

	ensureStaffMeta(profile, f)

	local unlockedTitles = {}
	for _, title in Catalog.Titles do
		if profile.completedOrders >= title.requirement then
			table.insert(unlockedTitles, title)
		end
	end

	local investmentRows = {}
	for id, data in Catalog.Investments do
		local level = f.investments[id] or 0
		table.insert(investmentRows, {
			id = id, name = data.name, level = level,
			cost = math.floor(data.baseCost * (1.55 ^ level)),
			description = data.description,
		})
	end
	table.sort(investmentRows, function(a, b) return a.name < b.name end)

	local stationRows = {}
	for id, data in Catalog.SpecialStations do
		table.insert(stationRows, {
			id = id, name = data.name, icon = data.icon, unlock = data.unlock,
			cost = data.cost, owned = f.stations[id] == true,
		})
	end
	table.sort(stationRows, function(a, b) return a.unlock < b.unlock end)

	local petRows = {}
	for id, data in Catalog.Pets do
		table.insert(petRows, {
			id = id, name = data.name, icon = data.icon, cost = data.cost,
			owned = f.petsOwned[id] == true, equipped = f.equippedPet == id,
		})
	end

	local franchiseRows = {}
	for id, data in Catalog.Franchises do
		table.insert(franchiseRows, {
			id = id, name = data.name, icon = data.icon, cost = data.cost,
			owned = f.franchises[id] == true,
		})
	end

	return {
		reviews = f.reviews,
		regularCount = (function()
			local n = 0
			for _ in f.regulars do n += 1 end
			return n
		end)(),
		apartments = f.apartments,
		deliveries = f.deliveries,
		driveThru = f.driveThru,
		patio = f.patio,
		rooftop = f.rooftop,
		basement = f.basement,
		stations = stationRows,
		customDrinks = f.customDrinks,
		menuPrices = f.menuPrices,
		supplierReputation = f.supplierReputation,
		stockroom = f.stockroom,
		dailyReport = f.dailyReport,
		analytics = f.analytics,
		staffMeta = f.staffMeta,
		music = f.music,
		pets = petRows,
		petCustomization = f.petCustomization,
		communityMarket = communityListings,
		collectibles = f.collectibles,
		stickers = f.stickers,
		title = f.title,
		titles = unlockedTitles,
		quests = f.quests,
		competition = f.competition,
		catering = f.catering,
		privateEvents = f.privateEvents,
		serverContribution = f.serverContribution,
		likesReceived = f.likesReceived,
		guestbook = f.guestbook,
		groupCafe = f.groupCafe,
		prestige = f.prestige,
		franchises = franchiseRows,
		offlineBank = f.offlineBank,
		investments = investmentRows,
		advertising = f.advertising,
		brand = f.brand,
		packaging = f.packaging,
		trendingItem = f.trendingItem,
		dailySpecial = f.dailySpecial,
		combo = f.combo,
		bestCombo = f.bestCombo,
		tipJar = f.tipJar,
		tutorialStep = f.tutorialStep,
		milestones = f.milestones,
		photoMode = f.photoMode,
		secretRecipes = f.secretRecipes,
		lore = f.lore,
		catalog = {
			music = Catalog.Music,
			packaging = Catalog.Packaging,
			collectibles = Catalog.Collectibles,
			stickers = Catalog.Stickers,
			quests = Catalog.QuestChains,
			districts = Catalog.Districts,
		},
	}
end

function FeatureService.RecordOrder(player: Player, metrics, cash: number, xp: number, staffCompleted: boolean?)
	local profile, f = get(player)
	if not profile or not f then return end

	ensureStaffMeta(profile, f)

	local quality = math.clamp(tonumber(metrics.quality) or 0.8, 0, 1)
	local speed = math.clamp(tonumber(metrics.speed) or 0.8, 0, 1)
	local happiness = math.clamp(tonumber(metrics.happiness) or quality, 0, 1)
	local stars = math.clamp(math.floor((quality * 0.55 + speed * 0.2 + happiness * 0.25) * 5 + 0.5), 1, 5)

	f.reviews.total += 1
	f.reviews.average = ((f.reviews.average * (f.reviews.total - 1)) + stars) / f.reviews.total
	pushRecent(f.reviews.recent, {
		stars = stars,
		text = stars >= 5 and "Absolutely adorable!" or stars >= 4 and "Loved my visit!" or stars >= 3 and "Pretty good café." or "Could be better.",
		at = os.time(),
	}, 8)

	f.dailyReport.revenue += cash
	f.dailyReport.customers += 1
	f.dailyReport.happiness += happiness
	f.dailyReport.orders += 1
	f.analytics.staffOrders += staffCompleted and 1 or 0

	local hour = tonumber(os.date("!*t").hour) or 0
	f.analytics.hourly[tostring(hour)] = (f.analytics.hourly[tostring(hour)] or 0) + cash
	local demographic = tostring(metrics.customerType or "Customer")
	f.analytics.demographics[demographic] = (f.analytics.demographics[demographic] or 0) + 1

	local customerName = tostring(metrics.customerName or "")
	if customerName ~= "" then
		local loyalty = f.regulars[customerName] or 0
		loyalty += stars >= 4 and 1 or 0
		f.regulars[customerName] = loyalty
	end

	if quality >= 0.9 then
		f.combo += 1
	else
		f.combo = math.max(0, f.combo - 1)
	end
	f.bestCombo = math.max(f.bestCombo, f.combo)

	local comboBonus = math.min(50, f.combo * 2)
	f.tipJar += math.floor(math.max(1, cash * 0.08 + comboBonus))
	f.serverContribution += 1
	f.rivalScore += math.floor(stars * 10 + cash * 0.1)

	if staffCompleted then
		for staffId, meta in f.staffMeta do
			if meta.onShift ~= false then
				meta.xp = (meta.xp or 0) + 1
				local needed = 8 + (meta.level or 1) * 5
				if meta.xp >= needed then
					meta.xp = 0
					meta.level = (meta.level or 1) + 1
				end
				meta.energy = math.max(0, (meta.energy or 100) - 3)
			end
		end
	end

	if f.competition.entered then
		local score = math.floor(stars * 25 + quality * 40 + speed * 35)
		f.competition.bestScore = math.max(f.competition.bestScore, score)
	end

	unlockTitles(profile, f)
	FeatureService.Changed:Fire(player)
end

function FeatureService.OnNewDay(player: Player, day: number)
	local profile, f = get(player)
	if not profile or not f then return end

	f.dailySpecial = Catalog.DailyChallenges[(day - 1) % #Catalog.DailyChallenges + 1]
	local recipeIds = {}
	for _, recipe in Recipes.List do table.insert(recipeIds, recipe.id) end
	if #recipeIds > 0 then
		f.trendingItem = recipeIds[(day * 7 + player.UserId) % #recipeIds + 1]
	end

	for _, meta in f.staffMeta do
		meta.energy = math.min(100, (meta.energy or 100) + 45)
	end

	FeatureService.Changed:Fire(player)
end

function FeatureService.HandleAction(player: Player, action: string, payload: any)
	if not string.match(action, "^Life/") then return false, false, "" end
	local profile, f = get(player)
	if not profile or not f then return true, false, "Profile unavailable." end

	if action == "Life/ClaimOffline" then
		if f.offlineBank <= 0 then return true, false, "No offline earnings waiting." end
		local amount = f.offlineBank
		f.offlineBank = 0
		award(profile, amount)
		FeatureService.Changed:Fire(player)
		return true, true, `Collected ${amount} from your managed cafés.`

	elseif action == "Life/ClaimTipJar" then
		if f.tipJar <= 0 then return true, false, "Your tip jar is empty." end
		local amount = f.tipJar
		f.tipJar = 0
		award(profile, amount)
		FeatureService.Changed:Fire(player)
		return true, true, `Tip jar collected: ${amount}!`

	elseif action == "Life/BuyApartment" then
		if f.apartments.owned then
			local cost = math.floor(8000 * (1.7 ^ f.apartments.level))
			if not spend(profile, cost) then return true, false, `You need ${cost}.` end
			f.apartments.level += 1
			FeatureService.WorldChanged:Fire(player)
			return true, true, `Apartment upgraded to level {f.apartments.level}.`
		end
		if not spend(profile, 6000) then return true, false, "You need $6000." end
		f.apartments.owned = true
		f.apartments.level = 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, "Your city apartment is ready!"

	elseif action == "Life/UpgradeDriveThru" then
		local current = f.driveThru.level or 0
		local cost = math.floor(12000 * (1.7 ^ current))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.driveThru.unlocked = true
		f.driveThru.level = current + 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Drive-thru level {f.driveThru.level} unlocked.`

	elseif action == "Life/UpgradePatio" then
		local current = f.patio.level or 0
		local cost = math.floor(3500 * (1.55 ^ current))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.patio.level = current + 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Patio level {f.patio.level} complete.`

	elseif action == "Life/UpgradeRooftop" then
		local current = f.rooftop.level or 0
		local cost = math.floor(18000 * (1.6 ^ current))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.rooftop.level = current + 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Rooftop level {f.rooftop.level} complete.`

	elseif action == "Life/UpgradeBasement" then
		local current = f.basement.level or 0
		local cost = math.floor(14000 * (1.6 ^ current))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.basement.level = current + 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Kitchen basement level {f.basement.level} complete.`

	elseif action == "Life/BuyStation" then
		local id = tostring(payload)
		local station = Catalog.SpecialStations[id]
		if not station then return true, false, "Unknown station." end
		if f.stations[id] then return true, false, "You already own that station." end
		if profile.level < station.unlock then return true, false, `Unlocks at level {station.unlock}.` end
		if not spend(profile, station.cost) then return true, false, `You need ${station.cost}.` end
		f.stations[id] = true
		for _, recipe in Recipes.List do
			if recipe.station == id and profile.level >= (recipe.unlockLevel or 1) and not recipe.secret then
				f.discoveredRecipes[recipe.id] = true
				local inMenu = false
				for _, menuId in profile.menu do
					if menuId == recipe.id then inMenu = true break end
				end
				if not inMenu then table.insert(profile.menu, recipe.id) end
			end
		end
		FeatureService.WorldChanged:Fire(player)
		return true, true, `{station.name} added to your café with its starter recipes.`

	elseif action == "Life/StartDelivery" then
		if f.deliveries.active then return true, false, "Finish your current delivery first." end
		f.deliveries.active = {
			id = HttpService:GenerateGUID(false),
			destination = Catalog.Districts[math.random(1, #Catalog.Districts)],
			reward = 110 + (f.deliveries.level or 0) * 40,
			startedAt = os.time(),
		}
		FeatureService.Changed:Fire(player)
		return true, true, `Delivery accepted: {f.deliveries.active.destination}.`

	elseif action == "Life/CompleteDelivery" then
		if not f.deliveries.active then return true, false, "No active delivery." end
		local reward = f.deliveries.active.reward
		award(profile, reward)
		f.deliveries.completed += 1
		f.deliveries.active = nil
		FeatureService.Changed:Fire(player)
		return true, true, `Delivery complete! +${reward}`

	elseif action == "Life/StartCatering" then
		if f.catering.active then return true, false, "A catering job is already active." end
		local jobs = { "Wedding", "Office Lunch", "School Fundraiser", "Hotel Brunch", "Festival Booth" }
		f.catering.active = { name = jobs[math.random(1, #jobs)], target = 12 + math.random(0, 12), progress = 0, reward = 900 + profile.level * 35 }
		FeatureService.Changed:Fire(player)
		return true, true, `${f.catering.active.name} catering booked.`

	elseif action == "Life/CompleteCatering" then
		if not f.catering.active then return true, false, "No catering job active." end
		local reward = f.catering.active.reward
		award(profile, reward)
		f.catering.completed += 1
		f.catering.active = nil
		FeatureService.Changed:Fire(player)
		return true, true, `Catering complete! +${reward}`

	elseif action == "Life/BookPrivateEvent" then
		if f.privateEvents.active then return true, false, "An event is already booked." end
		local kinds = { "Birthday", "Date Night", "Office Party", "Book Club", "Creator Meetup" }
		f.privateEvents.active = { name = kinds[math.random(1, #kinds)], guests = math.random(4, 10), reward = 500 + profile.level * 20 }
		FeatureService.Changed:Fire(player)
		return true, true, `${f.privateEvents.active.name} booked at your café.`

	elseif action == "Life/CompletePrivateEvent" then
		if not f.privateEvents.active then return true, false, "No private event active." end
		local reward = f.privateEvents.active.reward
		award(profile, reward)
		f.privateEvents.completed += 1
		f.privateEvents.active = nil
		FeatureService.Changed:Fire(player)
		return true, true, `Private event complete! +${reward}`

	elseif action == "Life/SetPrice" and type(payload) == "table" then
		local recipeId = tostring(payload.recipeId)
		if not Recipes.ById[recipeId] then return true, false, "Unknown recipe." end
		local price = math.clamp(math.floor(tonumber(payload.price) or Recipes.ById[recipeId].price), 1, 999)
		f.menuPrices[recipeId] = price
		FeatureService.Changed:Fire(player)
		return true, true, `${Recipes.ById[recipeId].displayName} set to ${price}.`

	elseif action == "Life/CreateDrink" and type(payload) == "table" then
		if #f.customDrinks >= 12 + f.prestige * 3 then return true, false, "Your custom menu is full." end
		local name = tostring(payload.name or "My Latte"):sub(1, 24)
		table.insert(f.customDrinks, {
			id = HttpService:GenerateGUID(false),
			name = name,
			base = tostring(payload.base or "Latte"),
			flavor = tostring(payload.flavor or "Vanilla"),
			topping = tostring(payload.topping or "Cream"),
			price = math.clamp(math.floor(tonumber(payload.price) or 9), 3, 50),
		})
		FeatureService.Changed:Fire(player)
		return true, true, `${name} added to your signature menu.`

	elseif action == "Life/UpgradeSupplier" then
		local id = tostring(payload)
		if f.supplierReputation[id] == nil then return true, false, "Unknown supplier." end
		local level = f.supplierReputation[id]
		local cost = 350 + level * 275
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.supplierReputation[id] = math.min(20, level + 1)
		FeatureService.Changed:Fire(player)
		return true, true, `Supplier relationship improved to {f.supplierReputation[id]}.`

	elseif action == "Life/UpgradeStockroom" then
		local level = f.stockroom.level or 1
		local cost = math.floor(1200 * (1.55 ^ (level - 1)))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.stockroom.level = level + 1
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Stockroom level {f.stockroom.level}.`

	elseif action == "Life/UnpackBoxes" then
		if f.stockroom.boxes <= 0 then return true, false, "No boxes to unpack." end
		f.stockroom.boxes = math.max(0, f.stockroom.boxes - 1)
		f.tipJar += 15
		FeatureService.Changed:Fire(player)
		return true, true, "Delivery unpacked and shelves restocked."

	elseif action == "Life/DonateWaste" then
		if f.stockroom.waste <= 0 then return true, false, "No food waste to manage." end
		local donated = f.stockroom.waste
		f.stockroom.waste = 0
		profile.reputation = math.min(5, profile.reputation + math.min(0.1, donated * 0.005))
		FeatureService.Changed:Fire(player)
		return true, true, `Donated {donated} servings. Reputation improved.`

	elseif action == "Life/SetMusic" then
		local choice = tostring(payload)
		local valid = false
		for _, song in Catalog.Music do if song == choice then valid = true break end end
		if not valid then return true, false, "Unknown playlist." end
		f.music = choice
		FeatureService.Changed:Fire(player)
		return true, true, `${choice} selected.`

	elseif action == "Life/BuyPet" then
		local id = tostring(payload)
		local data = Catalog.Pets[id]
		if not data then return true, false, "Unknown pet." end
		if f.petsOwned[id] then
			f.equippedPet = id
			FeatureService.WorldChanged:Fire(player)
			return true, true, `${data.name} is now your café companion.`
		end
		if not spend(profile, data.cost) then return true, false, `You need ${data.cost}.` end
		f.petsOwned[id] = true
		f.equippedPet = id
		FeatureService.WorldChanged:Fire(player)
		return true, true, `${data.name} joined your café!`

	elseif action == "Life/EquipTitle" then
		local id = tostring(payload)
		for _, title in Catalog.Titles do
			if title.id == id and profile.completedOrders >= title.requirement then
				f.title = id
				FeatureService.Changed:Fire(player)
				return true, true, `${title.name} equipped.`
			end
		end
		return true, false, "That title is still locked."

	elseif action == "Life/CollectSecret" then
		local id = tostring(payload)
		local valid = false
		for _, collectible in Catalog.Collectibles do if collectible == id then valid = true break end end
		if not valid then return true, false, "Unknown collectible." end
		f.collectibles[id] = true
		f.stickers[id] = true
		FeatureService.Changed:Fire(player)
		return true, true, `Found: {id}!`

	elseif action == "Life/AdvanceQuest" then
		local id = tostring(payload)
		for _, quest in Catalog.QuestChains do
			if quest.id == id then
				local progress = f.quests[id] or 0
				if progress >= #quest.steps then return true, false, "Quest already complete." end
				progress += 1
				f.quests[id] = progress
				if progress >= #quest.steps then
					award(profile, 500 + profile.level * 20)
					f.stickers[quest.id] = true
				end
				FeatureService.Changed:Fire(player)
				return true, true, progress >= #quest.steps and `${quest.name} complete!` or quest.steps[progress]
			end
		end
		return true, false, "Unknown story quest."

	elseif action == "Life/EnterCompetition" then
		f.competition.entered = true
		f.competition.bestScore = 0
		FeatureService.Changed:Fire(player)
		return true, true, "Entered this week's café competition!"

	elseif action == "Life/LikeCafe" then
		local targetId = tonumber(payload)
		if not targetId or targetId == player.UserId then return true, false, "Choose another café." end
		if f.likesGiven[tostring(targetId)] then return true, false, "You already liked that café." end
		f.likesGiven[tostring(targetId)] = true
		local target = Players:GetPlayerByUserId(targetId)
		if target then
			local _, tf = get(target)
			if tf then tf.likesReceived += 1 FeatureService.Changed:Fire(target) end
		end
		FeatureService.Changed:Fire(player)
		return true, true, "Café liked ♡"

	elseif action == "Life/Guestbook" and type(payload) == "table" then
		local targetId = tonumber(payload.userId)
		local preset = tostring(payload.message or "Cute café! ♡"):sub(1, 48)
		local target = targetId and Players:GetPlayerByUserId(targetId)
		if not target then return true, false, "That owner is not here." end
		local _, tf = get(target)
		if not tf then return true, false, "Their café is unavailable." end
		pushRecent(tf.guestbook, { from = player.DisplayName, message = preset, at = os.time() }, 12)
		FeatureService.Changed:Fire(target)
		return true, true, "Guestbook signed!"

	elseif action == "Life/SetPermission" and type(payload) == "table" then
		local userId = tostring(tonumber(payload.userId) or 0)
		local role = tostring(payload.role or "Visitor")
		local valid = { Visitor = true, Cashier = true, Barista = true, Manager = true, Decorator = true }
		if not valid[role] then return true, false, "Unknown job role." end
		f.jobPermissions[userId] = role
		FeatureService.Changed:Fire(player)
		return true, true, `Permission set: {role}.`

	elseif action == "Life/ToggleGroupCafe" then
		f.groupCafe.enabled = not f.groupCafe.enabled
		FeatureService.Changed:Fire(player)
		return true, true, f.groupCafe.enabled and "Shared café enabled." or "Shared café disabled."

	elseif action == "Life/Prestige" then
		local required = 250 + f.prestige * 250
		if profile.completedOrders < required then return true, false, `Serve {required} total orders first.` end
		f.prestige += 1
		profile.cash += 5000 * f.prestige
		FeatureService.WorldChanged:Fire(player)
		return true, true, `Prestige {f.prestige}! Permanent café legacy increased.`

	elseif action == "Life/BuyFranchise" then
		local id = tostring(payload)
		local data = Catalog.Franchises[id]
		if not data then return true, false, "Unknown franchise." end
		if f.franchises[id] then return true, false, "You already own that location." end
		if not spend(profile, data.cost) then return true, false, `You need ${data.cost}.` end
		f.franchises[id] = true
		FeatureService.Changed:Fire(player)
		return true, true, `${data.name} added to your franchise!`

	elseif action == "Life/Invest" then
		local id = tostring(payload)
		local data = Catalog.Investments[id]
		if not data then return true, false, "Unknown investment." end
		local level = f.investments[id] or 0
		local cost = math.floor(data.baseCost * (1.55 ^ level))
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.investments[id] = level + 1
		FeatureService.Changed:Fire(player)
		return true, true, `${data.name} level {level + 1}.`

	elseif action == "Life/Advertise" then
		local typeName = tostring(payload or "Billboard")
		local prices = { Billboard = 750, Influencer = 1800, Newspaper = 450, Social = 1100 }
		local cost = prices[typeName]
		if not cost then return true, false, "Unknown ad campaign." end
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.advertising.active = typeName
		f.advertising.endsAt = os.time() + 600
		FeatureService.Changed:Fire(player)
		return true, true, `${typeName} campaign launched!`

	elseif action == "Life/SetBrand" and type(payload) == "table" then
		if payload.cafeName then f.brand.cafeName = tostring(payload.cafeName):sub(1, 24) end
		if payload.primary then f.brand.primary = tostring(payload.primary):sub(1, 16) end
		if payload.logo then f.brand.logo = tostring(payload.logo):sub(1, 4) end
		if payload.cupStyle then f.brand.cupStyle = tostring(payload.cupStyle):sub(1, 20) end
		if payload.bagStyle then f.brand.bagStyle = tostring(payload.bagStyle):sub(1, 20) end
		FeatureService.WorldChanged:Fire(player)
		return true, true, "Café brand updated."

	elseif action == "Life/UpgradePackaging" then
		local order = { "Basic", "Pastel", "Premium", "Luxury" }
		local currentIndex = 1
		for index, id in order do if id == f.packaging then currentIndex = index break end end
		if currentIndex >= #order then return true, false, "Luxury packaging is already equipped." end
		local nextId = order[currentIndex + 1]
		local data = Catalog.Packaging[nextId]
		if not spend(profile, data.cost) then return true, false, `You need ${data.cost}.` end
		f.packaging = nextId
		FeatureService.Changed:Fire(player)
		return true, true, `${data.name} equipped.`

	elseif action == "Life/CustomizePet" and type(payload) == "table" then
		if payload.outfit then f.petCustomization.outfit = tostring(payload.outfit):sub(1, 20) end
		if payload.bed then f.petCustomization.bed = tostring(payload.bed):sub(1, 20) end
		if payload.toy then f.petCustomization.toy = tostring(payload.toy):sub(1, 20) end
		FeatureService.WorldChanged:Fire(player)
		return true, true, "Pet corner updated ♡"

	elseif action == "Life/ApartmentDecor" then
		if not f.apartments.owned then return true, false, "Buy your apartment first." end
		local item = tostring(payload or "Pastel Sofa"):sub(1, 28)
		if #f.apartments.decor >= 20 + f.apartments.level * 5 then return true, false, "Upgrade your apartment for more décor." end
		table.insert(f.apartments.decor, item)
		FeatureService.Changed:Fire(player)
		return true, true, `${item} added to your apartment.`

	elseif action == "Life/InviteApartment" then
		if not f.apartments.owned then return true, false, "Buy your apartment first." end
		local targetId = tonumber(payload)
		if not targetId or targetId == player.UserId then return true, false, "Choose another player." end
		f.apartmentInvites[tostring(targetId)] = os.time()
		return true, true, "Apartment invite sent!"

	elseif action == "Life/MarketList" and type(payload) == "table" then
		local itemId = tostring(payload.itemId)
		local owned = tonumber(profile.furnitureOwned[itemId]) or 0
		if owned <= 0 then return true, false, "You do not own that décor item." end
		local price = math.clamp(math.floor(tonumber(payload.price) or 100), 10, 100000)
		profile.furnitureOwned[itemId] = owned - 1
		local listing = {
			id = HttpService:GenerateGUID(false),
			itemId = itemId,
			price = price,
			sellerUserId = player.UserId,
			seller = player.DisplayName,
		}
		table.insert(communityListings, listing)
		FeatureService.Changed:Fire(player)
		return true, true, `${itemId} listed for ${price}.`

	elseif action == "Life/MarketBuy" then
		local listingId = tostring(payload)
		for index, listing in communityListings do
			if listing.id == listingId then
				if listing.sellerUserId == player.UserId then return true, false, "That is your own listing." end
				if not spend(profile, listing.price) then return true, false, `You need ${listing.price}.` end
				profile.furnitureOwned[listing.itemId] = (profile.furnitureOwned[listing.itemId] or 0) + 1

				local seller = Players:GetPlayerByUserId(listing.sellerUserId)
				if seller then
					local sellerProfile = profiles.Get(seller)
					if sellerProfile then
						sellerProfile.cash += listing.price
						sellerProfile.lifetimeCash += listing.price
						FeatureService.Changed:Fire(seller)
					end
				end

				table.remove(communityListings, index)
				FeatureService.Changed:Fire(player)
				return true, true, `Bought ${listing.itemId} for ${listing.price}.`
			end
		end
		return true, false, "That listing is no longer available."

	elseif action == "Life/GiftFurniture" and type(payload) == "table" then
		local targetId = tonumber(payload.userId)
		local itemId = tostring(payload.itemId)
		local target = targetId and Players:GetPlayerByUserId(targetId)
		if not target or target == player then return true, false, "Choose another player." end
		if (profile.furnitureOwned[itemId] or 0) <= 0 then return true, false, "You do not own that décor." end
		local targetProfile = profiles.Get(target)
		if not targetProfile then return true, false, "Their profile is unavailable." end
		profile.furnitureOwned[itemId] -= 1
		targetProfile.furnitureOwned[itemId] = (targetProfile.furnitureOwned[itemId] or 0) + 1
		FeatureService.Changed:Fire(player)
		FeatureService.Changed:Fire(target)
		return true, true, `${itemId} gifted to ${target.DisplayName}.`

	elseif action == "Life/SetStaffSchedule" and type(payload) == "table" then
		local staffId = tostring(payload.staffId)
		ensureStaffMeta(profile, f)
		local meta = f.staffMeta[staffId]
		if not meta then return true, false, "That employee is not hired." end
		local schedule = tostring(payload.schedule or "All Day")
		local valid = { Morning = true, Afternoon = true, Evening = true, Night = true, ["All Day"] = true }
		if not valid[schedule] then return true, false, "Unknown shift." end
		meta.schedule = schedule
		meta.onShift = true
		FeatureService.Changed:Fire(player)
		return true, true, `${Economy.Staff[staffId].name} scheduled for {schedule}.`

	elseif action == "Life/CustomizeUniform" and type(payload) == "table" then
		local staffId = tostring(payload.staffId)
		ensureStaffMeta(profile, f)
		local meta = f.staffMeta[staffId]
		if not meta then return true, false, "That employee is not hired." end
		local color = tostring(payload.color or "Blush")
		local valid = false
		for _, option in Catalog.UniformColors do if option == color then valid = true break end end
		if not valid then return true, false, "Unknown uniform color." end
		meta.uniform = color
		FeatureService.WorldChanged:Fire(player)
		return true, true, `${Economy.Staff[staffId].name}'s uniform is now {color}.`

	elseif action == "Life/StaffBreak" then
		local staffId = tostring(payload)
		ensureStaffMeta(profile, f)
		local meta = f.staffMeta[staffId]
		if not meta then return true, false, "That employee is not hired." end
		meta.onBreak = true
		meta.onShift = false
		FeatureService.Changed:Fire(player)
		task.delay(20, function()
			local _, current = get(player)
			local staff = current and current.staffMeta[staffId]
			if staff then
				staff.onBreak = false
				staff.onShift = true
				staff.energy = math.min(100, (staff.energy or 0) + 45)
				FeatureService.Changed:Fire(player)
			end
		end)
		return true, true, `${Economy.Staff[staffId].name} is taking a break.`

	elseif action == "Life/DiscoverRecipe" then
		local recipeId = tostring(payload)
		local recipe = Recipes.ById[recipeId]
		if not recipe then return true, false, "Unknown recipe." end
		f.discoveredRecipes[recipeId] = true
		if recipe.secret then f.secretRecipes[recipeId] = true end
		local inMenu = false
		for _, menuId in profile.menu do if menuId == recipeId then inMenu = true break end end
		if not inMenu then table.insert(profile.menu, recipeId) end
		f.stickers[`recipe_{recipeId}`] = true
		FeatureService.Changed:Fire(player)
		return true, true, `Discovered: {recipe.displayName}!`

	elseif action == "Life/BuyAuctionItem" then
		local cost = 5000 + profile.level * 250
		if not spend(profile, cost) then return true, false, `You need ${cost}.` end
		f.collectibles["Auction Trophy"] = true
		f.stickers["Auction Winner"] = true
		FeatureService.Changed:Fire(player)
		return true, true, "Rare décor won at auction!"

	elseif action == "Life/RateCafe" and type(payload) == "table" then
		local targetId = tonumber(payload.userId)
		local stars = math.clamp(math.floor(tonumber(payload.stars) or 5), 1, 5)
		if not targetId or targetId == player.UserId then return true, false, "Visit another café to rate it." end
		if f.ratingGiven[tostring(targetId)] then return true, false, "You already rated that café." end
		local target = Players:GetPlayerByUserId(targetId)
		if not target then return true, false, "That café owner is not here." end
		local _, tf = get(target)
		if not tf then return true, false, "Their café is unavailable." end
		f.ratingGiven[tostring(targetId)] = stars
		tf.reviews.total += 1
		tf.reviews.average = ((tf.reviews.average * (tf.reviews.total - 1)) + stars) / tf.reviews.total
		pushRecent(tf.reviews.recent, { stars = stars, text = `${player.DisplayName} rated your décor!`, at = os.time() }, 8)
		FeatureService.Changed:Fire(player)
		FeatureService.Changed:Fire(target)
		return true, true, `Rated {stars} stars!`

	elseif action == "Life/VisitCafe" then
		local targetId = tonumber(payload)
		local target = targetId and Players:GetPlayerByUserId(targetId)
		if not target or target == player then return true, false, "Choose another café." end
		local targetCafe = world.GetCafe(target)
		local character = player.Character
		if not targetCafe or not character then return true, false, "That café is unavailable." end
		local spawn = targetCafe:FindFirstChild("CafeSpawn", true)
		if spawn and spawn:IsA("BasePart") then
			character:PivotTo(spawn.CFrame * CFrame.new(0, 3, 0))
		end
		f.visits += 1
		award(profile, 15)
		FeatureService.Changed:Fire(player)
		return true, true, `Visited {target.DisplayName}'s café! +$15`

	elseif action == "Life/Gift" and type(payload) == "table" then
		local targetId = tonumber(payload.userId)
		local amount = math.clamp(math.floor(tonumber(payload.cash) or 0), 1, 5000)
		local target = targetId and Players:GetPlayerByUserId(targetId)
		if not target or target == player then return true, false, "Choose another player." end
		if not spend(profile, amount) then return true, false, "You do not have enough cash." end
		local targetProfile = profiles.Get(target)
		if not targetProfile then return true, false, "Their profile is unavailable." end
		targetProfile.cash += amount
		targetProfile.lifetimeCash += amount
		FeatureService.Changed:Fire(player)
		FeatureService.Changed:Fire(target)
		return true, true, `Gifted ${amount} to {target.DisplayName}.`

	elseif action == "Life/ClaimServerChallenge" then
		if f.serverContribution < 25 then return true, false, `Contribute {25 - f.serverContribution} more orders.` end
		if f.achievementClaims.serverChallenge then return true, false, "Server challenge reward already claimed." end
		f.achievementClaims.serverChallenge = true
		award(profile, 1000)
		f.stickers["City Challenge"] = true
		FeatureService.Changed:Fire(player)
		return true, true, "City challenge reward claimed! +$1000"

	elseif action == "Life/ClaimMilestone" then
		local milestone = tonumber(payload)
		local valid = milestone == 100 or milestone == 1000 or milestone == 10000
		if not valid or profile.completedOrders < milestone then return true, false, "That milestone is still locked." end
		if f.milestones[tostring(milestone)] then return true, false, "Already claimed." end
		f.milestones[tostring(milestone)] = true
		award(profile, milestone * 5)
		FeatureService.WorldChanged:Fire(player)
		return true, true, `{milestone} orders milestone celebrated!`

	elseif action == "Life/CloseDay" then
		f.lastClosingDay += 1
		local report = f.dailyReport
		local avg = report.orders > 0 and report.happiness / report.orders or 1
		local summary = `Closed! Revenue ${report.revenue} • {report.orders} orders • {math.floor(avg * 100)}% happiness`
		f.stockroom.waste += math.floor(report.orders * 0.08)
		f.dailyReport = { revenue = 0, tips = 0, wages = 0, ingredients = 0, customers = 0, happiness = 0, orders = 0, itemSales = {} }
		FeatureService.Changed:Fire(player)
		return true, true, summary

	elseif action == "Life/SetPhotoMode" and type(payload) == "table" then
		if payload.filter then f.photoMode.filter = tostring(payload.filter):sub(1, 20) end
		if payload.frame then f.photoMode.frame = tostring(payload.frame):sub(1, 20) end
		FeatureService.Changed:Fire(player)
		return true, true, "Photo style updated."

	elseif action == "Life/AdvanceTutorial" then
		f.tutorialStep = math.min(8, f.tutorialStep + 1)
		FeatureService.Changed:Fire(player)
		return true, true, "Tutorial progress saved."
	end

	return true, false, "That feature action is unavailable."
end

function FeatureService.Start(profileService, worldService, eventService)
	profiles = profileService
	world = worldService
	events = eventService

	Players.PlayerRemoving:Connect(function(player)
		FeatureService.OnLeave(player)
	end)

	task.spawn(function()
		while task.wait(30) do
			for _, player in Players:GetPlayers() do
				local profile, f = get(player)
				if profile and f then
					-- Food freshness/waste simulation.
					for ingredientId, amount in profile.inventory do
						if amount > 0 then
							local freshness = tonumber(f.freshness[ingredientId]) or 1
							freshness = math.max(0.35, freshness - 0.003)
							f.freshness[ingredientId] = freshness
							if freshness < 0.45 and math.random() < 0.08 then
								profile.inventory[ingredientId] = math.max(0, amount - 1)
								f.stockroom.waste += 1
							end
						end
					end

					-- Staff fatigue/break recovery.
					for _, meta in f.staffMeta do
						if meta.onBreak then
							meta.energy = math.min(100, (meta.energy or 100) + 8)
							if meta.energy >= 90 then meta.onBreak = false end
						end
					end
				end
			end
		end
	end)
end

return FeatureService
