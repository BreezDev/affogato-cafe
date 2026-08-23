--!strict

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Config = require(game.ReplicatedStorage.Affogato.Config)
local Economy = require(game.ReplicatedStorage.Affogato.Economy)
local Meta = require(game.ReplicatedStorage.Affogato.Meta)

export type Profile = {
	cash: number,
	xp: number,
	level: number,
	completedOrders: number,
	inventory: { [string]: number },
	ingredientQuality: { [string]: number },
	equipment: { [string]: number },
	playerUpgrades: { [string]: number },
	staff: { [string]: { training: number } },
	pendingDeliveries: { any },
	reputation: number,
	reputationSamples: number,
	lastServiceScore: number,
	furnitureOwned: { [string]: number },
	furniturePlacements: { any },
	expansion: number,
	challengeDay: number,
	dailyChallenges: { any },
	lastLoginDay: number,
	loginStreak: number,
	lastDailyClaimDay: number,
	menu: { string },
	settings: { [string]: any },
	purchasedGamepasses: { [string]: boolean },
	redeemedCodes: { [string]: boolean },
	earningsBoostEndsAt: number,
	legacyStars: number,
	lifetimeCash: number,
	features: any,
}

local ProfileService = {}
local store = DataStoreService:GetDataStore(Config.DataStoreName)
local backupStore = DataStoreService:GetDataStore(Config.DataStoreName .. "_Backup")
local profiles: { [Player]: Profile } = {}
local lastSaveAt: { [Player]: number } = {}
local lastFingerprint: { [Player]: string } = {}
local MIN_SAVE_INTERVAL = 30
local STUDIO_AUTOSAVE_SECONDS = 300

local function waitForBudget(requestType: Enum.DataStoreRequestType, timeoutSeconds: number?): boolean
	local timeout = timeoutSeconds or 8
	local started = os.clock()

	while DataStoreService:GetRequestBudgetForRequestType(requestType) < 1 do
		if os.clock() - started >= timeout then
			return false
		end
		task.wait(0.25)
	end

	return true
end


local function xpNeededForLevel(level: number): number
	return Config.LevelXPBase + math.max(0, level - 1) * Config.LevelXPGrowth
end

function ProfileService.LevelForXP(xp: number): number
	local remaining = math.max(0, math.floor(xp))
	local level = 1
	while level < Config.MaxLevel do
		local needed = xpNeededForLevel(level)
		if remaining < needed then break end
		remaining -= needed
		level += 1
	end
	return level
end

function ProfileService.TotalXPForLevel(level: number): number
	local total = 0
	for current = 1, math.max(1, level) - 1 do
		total += xpNeededForLevel(current)
	end
	return total
end

function ProfileService.RecalculateLevel(player: Player): number?
	local profile = profiles[player]
	if not profile then return nil end
	profile.level = ProfileService.LevelForXP(profile.xp)
	return profile.level
end

local function startingInventory()
	local result = {}
	local quality = {}
	for id, ingredient in Economy.Ingredients do
		result[id] = ingredient.starting
		quality[id] = 0.82
	end
	return result, quality
end

local function copyDefault(): Profile
	local inventory, quality = startingInventory()
	return {
		cash = Config.StartingCash, xp = 0, level = 1, completedOrders = 0,
		inventory = inventory, ingredientQuality = quality,
		equipment = { EspressoMachine = 1, Oven = 1, GelatoDisplay = 1, BakeryCase = 1, Register = 1 },
		playerUpgrades = { Movement = 0, Carry = 0, Interaction = 0 }, staff = {}, pendingDeliveries = {},
		reputation = 1, reputationSamples = 0, lastServiceScore = 0,
		furnitureOwned = { CozyTable = 2, WoodChair = 4 }, furniturePlacements = {}, expansion = 1,
		challengeDay = 0, dailyChallenges = {}, lastLoginDay = 0, loginStreak = 0, lastDailyClaimDay = 0,
		menu = { "Espresso", "Latte", "ClassicAffogato", "Cookie", "Croissant" },
		settings = { music = true, sound = true, reducedMotion = false, autoTakeOrders = "Hosts + Servers", autoServe = true, autoClean = true, autoUnpackDelivery = false }, purchasedGamepasses = {}, redeemedCodes = {}, earningsBoostEndsAt = 0,
		legacyStars = 0, lifetimeCash = 0,
		features = {
			version = 1,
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
			dailySpecial = "Perfect Latte Day",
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
		},
	}
end

local function copyNumbers(target, source)
	if type(source) ~= "table" then return end
	for id in target do target[id] = math.max(0, math.floor(tonumber(source[id]) or target[id])) end
end

local function copyQuality(target, source)
	if type(source) ~= "table" then return end
	for id in target do target[id] = math.clamp(tonumber(source[id]) or target[id], 0, 1) end
end

function ProfileService.Get(player: Player): Profile?
	return profiles[player]
end

function ProfileService.Load(player: Player): Profile
	local profile = copyDefault()
	local key = `player_{player.UserId}`
	local success, saved

	-- Do not blindly fire GetAsync requests into Roblox's queue. Studio has a
	-- much smaller request budget, especially when repeatedly stopping/starting
	-- Play mode.
	if waitForBudget(Enum.DataStoreRequestType.GetAsync, RunService:IsStudio() and 5 or 10) then
		success, saved = pcall(function()
			return store:GetAsync(key)
		end)
	else
		success = false
		warn(`DataStore read budget unavailable for {player.Name}; using session defaults`)
	end

	-- Backup reads are useful in live servers. In Studio, skip the extra request
	-- entirely so fast Play-test cycles do not generate queue warnings.
	if not success and not RunService:IsStudio() then
		if waitForBudget(Enum.DataStoreRequestType.GetAsync, 8) then
			success, saved = pcall(function()
				return backupStore:GetAsync(key)
			end)
		end
	end

	if success and type(saved) == "table" then
		profile.cash = math.max(0, tonumber(saved.cash) or profile.cash)
		profile.xp = math.max(0, tonumber(saved.xp) or profile.xp)
		profile.completedOrders = math.max(0, tonumber(saved.completedOrders) or profile.completedOrders)
		copyNumbers(profile.inventory, saved.inventory)
		copyQuality(profile.ingredientQuality, saved.ingredientQuality)
		copyNumbers(profile.equipment, saved.equipment)
		copyNumbers(profile.playerUpgrades, saved.playerUpgrades)

		for id, level in profile.equipment do
			profile.equipment[id] = math.max(1, level)
		end
		for id, level in profile.playerUpgrades do
			profile.playerUpgrades[id] = math.max(0, level)
		end

		if type(saved.staff) == "table" then
			for id, value in saved.staff do
				if Economy.Staff[id] and type(value) == "table" then
					profile.staff[id] = {
						training = math.max(0, math.floor(tonumber(value.training) or 0)),
					}
				end
			end
		end

		if type(saved.pendingDeliveries) == "table" then
			for _, delivery in saved.pendingDeliveries do
				local amount = type(delivery) == "table" and tonumber(delivery.amount) or nil
				local quality = type(delivery) == "table" and tonumber(delivery.quality) or nil
				local arrivesAt = type(delivery) == "table" and tonumber(delivery.arrivesAt) or nil
				if type(delivery) == "table" and Economy.Ingredients[delivery.ingredientId] and amount and quality and arrivesAt then
					table.insert(profile.pendingDeliveries, {
						ingredientId = delivery.ingredientId,
						amount = math.max(1, math.floor(amount)),
						quality = math.clamp(quality, 0, 1),
						arrivesAt = math.floor(arrivesAt),
						supplier = tostring(delivery.supplier or "Supplier"),
					})
				end
			end
		end

		profile.reputation = math.clamp(tonumber(saved.reputation) or profile.reputation, 1, 5)
		profile.reputationSamples = math.max(0, math.floor(tonumber(saved.reputationSamples) or 0))
		profile.lastServiceScore = math.clamp(tonumber(saved.lastServiceScore) or 0, 0, 1)
		profile.expansion = math.max(1, math.floor(tonumber(saved.expansion) or 1))

		copyNumbers(profile.furnitureOwned, saved.furnitureOwned)
		if type(saved.furnitureOwned) == "table" then
			for id, count in saved.furnitureOwned do
				if Meta.Furniture[id] then
					profile.furnitureOwned[id] = math.max(0, math.floor(tonumber(count) or 0))
				end
			end
		end

		if type(saved.furniturePlacements) == "table" then
			for _, placement in saved.furniturePlacements do
				if type(placement) == "table" and Meta.Furniture[placement.itemId] and type(placement.id) == "string" then
					table.insert(profile.furniturePlacements, {
						id = placement.id,
						itemId = placement.itemId,
						x = math.round(tonumber(placement.x) or 0),
						z = math.round(tonumber(placement.z) or 0),
						rotation = math.round((tonumber(placement.rotation) or 0) / 90) * 90 % 360,
					})
				end
			end
		end

		profile.challengeDay = math.floor(tonumber(saved.challengeDay) or 0)
		if type(saved.dailyChallenges) == "table" then
			for _, progress in saved.dailyChallenges do
				local valid
				if type(progress) == "table" then
					for _, challenge in Meta.Challenges do
						if challenge.id == progress.id then valid = challenge break end
					end
				end
				if valid then
					table.insert(profile.dailyChallenges, {
						id = valid.id,
						progress = math.clamp(math.floor(tonumber(progress.progress) or 0), 0, valid.target),
						target = valid.target,
						claimed = progress.claimed == true,
					})
				end
			end
		end

		profile.lastLoginDay = math.floor(tonumber(saved.lastLoginDay) or 0)
		profile.loginStreak = math.clamp(math.floor(tonumber(saved.loginStreak) or 0), 0, 7)
		profile.lastDailyClaimDay = math.floor(tonumber(saved.lastDailyClaimDay) or 0)
		if type(saved.menu) == "table" then profile.menu = saved.menu end
		if type(saved.settings) == "table" then
			for keyName, defaultValue in profile.settings do
				if type(saved.settings[keyName]) == type(defaultValue) then profile.settings[keyName] = saved.settings[keyName] end
			end
		end
		if type(saved.purchasedGamepasses) == "table" then
			for id, owned in saved.purchasedGamepasses do
				if Meta.Gamepasses[id] and type(owned) == "boolean" then profile.purchasedGamepasses[id] = owned end
			end
		end
		if type(saved.redeemedCodes) == "table" then
			for code, redeemed in saved.redeemedCodes do
				if type(code) == "string" and redeemed == true then
					profile.redeemedCodes[code] = true
				end
			end
		end
		profile.earningsBoostEndsAt = math.max(0, math.floor(tonumber(saved.earningsBoostEndsAt) or 0))
		profile.legacyStars = math.max(0, math.floor(tonumber(saved.legacyStars) or math.floor(profile.completedOrders / 250)))
		profile.lifetimeCash = math.max(profile.cash, tonumber(saved.lifetimeCash) or profile.cash)
		if type(saved.features) == "table" then
			profile.features = saved.features
		end
	elseif not success then
		warn(`Could not load profile for {player.Name}; using session defaults`)
	end

	-- Migrate existing saves to the new slower curve using total XP as the truth.
	profile.level = ProfileService.LevelForXP(profile.xp)
	profiles[player] = profile
	return profile
end

local function fingerprint(profile: Profile): string
	local success, encoded = pcall(function()
		return HttpService:JSONEncode(profile)
	end)
	return success and encoded or tostring(os.clock())
end

function ProfileService.Save(player: Player, force: boolean?): boolean
	local profile = profiles[player]
	if not profile then return true end

	local now = os.clock()
	if not force and now - (lastSaveAt[player] or 0) < MIN_SAVE_INTERVAL then
		return true
	end

	local currentFingerprint = fingerprint(profile)
	if not force and lastFingerprint[player] == currentFingerprint then
		return true
	end

	local key = `player_{player.UserId}`
	local success, message

	-- One primary write, but only once Roblox reports request budget. This avoids
	-- the engine-level "request was added to queue" warning during Studio tests.
	local budgetTimeout = force and (RunService:IsStudio() and 8 or 15) or 4
	if not waitForBudget(Enum.DataStoreRequestType.UpdateAsync, budgetTimeout) then
		if force then
			warn(`Could not save {player.Name}: DataStore write budget unavailable`)
		end
		return false
	end

	success, message = pcall(function()
		store:UpdateAsync(key, function()
			return profile
		end)
	end)

	if success then
		lastSaveAt[player] = now
		lastFingerprint[player] = currentFingerprint

		-- Backups are useful live, but Studio play/stop testing can quickly
		-- exhaust request budget, so skip backup writes in Studio.
		if not RunService:IsStudio() then
			task.spawn(function()
				if waitForBudget(Enum.DataStoreRequestType.SetIncrementAsync, 8) then
					pcall(function()
						backupStore:SetAsync(key, profile)
					end)
				end
			end)
		end
	else
		warn(`Could not save {player.Name}: {tostring(message)}`)
	end

	return success
end

function ProfileService.Award(player: Player, cash: number, xp: number)
	local profile = profiles[player]
	if not profile then return end
	local earnedCash = math.max(0, math.floor(cash))
	profile.cash += earnedCash
	profile.lifetimeCash += earnedCash
	profile.xp += math.max(0, math.floor(xp))
	profile.completedOrders += 1
	profile.legacyStars = math.floor(profile.completedOrders / 250)
	profile.level = ProfileService.LevelForXP(profile.xp)
end

function ProfileService.Start()
	task.spawn(function()
		while true do
			task.wait(RunService:IsStudio() and STUDIO_AUTOSAVE_SECONDS or Config.AutoSaveSeconds)

			local active = {}
			for player in profiles do
				table.insert(active, player)
			end

			for index, player in active do
				ProfileService.Save(player, false)
				-- Stagger requests instead of sending every player's write at once.
				if index < #active then task.wait(2) end
			end
		end
	end)

	game:BindToClose(function()
		for player in profiles do
			ProfileService.Save(player, true)
		end
	end)
end

function ProfileService.Release(player: Player)
	profiles[player] = nil
	lastSaveAt[player] = nil
	lastFingerprint[player] = nil
end

return ProfileService
