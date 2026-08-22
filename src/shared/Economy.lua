--!strict

-- Economy data plus procedural helpers. Base tiers are hand-authored; tiers
-- beyond them are generated forever with diminishing, balanced gains.

local Economy = {}

Economy.Ingredients = table.freeze({
	CoffeeBeans = { name = "Coffee Beans", unit = "drinks", starting = 20 },
	Milk = { name = "Milk", unit = "drinks", starting = 12 },
	OatMilk = { name = "Oat Milk", unit = "drinks", starting = 0 },
	VanillaGelato = { name = "Vanilla Gelato", unit = "scoops", starting = 10 },
	ChocolateGelato = { name = "Chocolate Gelato", unit = "scoops", starting = 6 },
	Syrup = { name = "Syrup", unit = "servings", starting = 8 },
	Chocolate = { name = "Chocolate", unit = "servings", starting = 6 },
	PastryDough = { name = "Pastry Dough", unit = "pastries", starting = 12 },
	CookieDough = { name = "Cookie Dough", unit = "cookies", starting = 10 },
	MuffinBatter = { name = "Muffin Batter", unit = "muffins", starting = 8 },
	TeaLeaves = { name = "Tea Leaves", unit = "servings", starting = 8 },
	BobaPearls = { name = "Boba Pearls", unit = "cups", starting = 6 },
	Fruit = { name = "Fresh Fruit", unit = "servings", starting = 10 },
	CakeBatter = { name = "Cake Batter", unit = "cakes", starting = 4 },
	WaffleBatter = { name = "Waffle Batter", unit = "waffles", starting = 4 },
	PancakeBatter = { name = "Pancake Batter", unit = "stacks", starting = 4 },
	Bread = { name = "Artisan Bread", unit = "sandwiches", starting = 4 },
	Cheese = { name = "Fresh Cheese", unit = "servings", starting = 4 },
})

Economy.Suppliers = table.freeze({
	Budget = {
		name = "Budget Supplier", unlockLevel = 1, quality = 0.82, deliverySeconds = 20,
		products = {
			CoffeeBeans = { cost = 20, amount = 20 }, Milk = { cost = 8, amount = 10 },
			VanillaGelato = { cost = 15, amount = 10 }, ChocolateGelato = { cost = 17, amount = 10 },
			Syrup = { cost = 8, amount = 10 }, Chocolate = { cost = 10, amount = 10 },
			PastryDough = { cost = 12, amount = 12 }, CookieDough = { cost = 10, amount = 10 },
			MuffinBatter = { cost = 11, amount = 10 },
			TeaLeaves = { cost = 12, amount = 10 }, BobaPearls = { cost = 14, amount = 10 },
			Fruit = { cost = 14, amount = 12 }, CakeBatter = { cost = 18, amount = 8 },
			WaffleBatter = { cost = 16, amount = 8 }, PancakeBatter = { cost = 16, amount = 8 },
			Bread = { cost = 15, amount = 8 }, Cheese = { cost = 16, amount = 8 },
		},
	},
	Local = {
		name = "Local Supplier", unlockLevel = 5, quality = 0.92, deliverySeconds = 35,
		products = {
			CoffeeBeans = { cost = 38, amount = 30 }, Milk = { cost = 15, amount = 20 }, OatMilk = { cost = 18, amount = 15 },
			VanillaGelato = { cost = 27, amount = 20 }, ChocolateGelato = { cost = 30, amount = 20 },
			Syrup = { cost = 15, amount = 20 }, Chocolate = { cost = 18, amount = 20 },
			PastryDough = { cost = 21, amount = 24 }, CookieDough = { cost = 18, amount = 20 }, MuffinBatter = { cost = 19, amount = 20 },
			TeaLeaves = { cost = 24, amount = 20 }, BobaPearls = { cost = 27, amount = 20 },
			Fruit = { cost = 28, amount = 24 }, CakeBatter = { cost = 32, amount = 16 },
			WaffleBatter = { cost = 30, amount = 16 }, PancakeBatter = { cost = 30, amount = 16 },
			Bread = { cost = 27, amount = 16 }, Cheese = { cost = 30, amount = 16 },
		},
	},
	Premium = {
		name = "Premium Supplier", unlockLevel = 12, quality = 1, deliverySeconds = 50,
		products = {
			CoffeeBeans = { cost = 65, amount = 40 }, Milk = { cost = 25, amount = 30 }, OatMilk = { cost = 30, amount = 25 },
			VanillaGelato = { cost = 45, amount = 30 }, ChocolateGelato = { cost = 49, amount = 30 },
			Syrup = { cost = 25, amount = 30 }, Chocolate = { cost = 30, amount = 30 },
			PastryDough = { cost = 35, amount = 36 }, CookieDough = { cost = 29, amount = 30 }, MuffinBatter = { cost = 31, amount = 30 },
			TeaLeaves = { cost = 39, amount = 30 }, BobaPearls = { cost = 43, amount = 30 },
			Fruit = { cost = 45, amount = 36 }, CakeBatter = { cost = 52, amount = 24 },
			WaffleBatter = { cost = 48, amount = 24 }, PancakeBatter = { cost = 48, amount = 24 },
			Bread = { cost = 42, amount = 24 }, Cheese = { cost = 46, amount = 24 },
		},
	},
})

Economy.Equipment = table.freeze({
	EspressoMachine = {
		name = "Espresso Machine",
		tiers = {
			{ name = "Starter", cost = 0, speed = 1, quality = 0 },
			{ name = "Improved", cost = 250, speed = 1.15, quality = 0.02 },
			{ name = "Commercial", cost = 700, speed = 1.35, quality = 0.06 },
			{ name = "Dual", cost = 1600, speed = 1.6, quality = 0.08 },
			{ name = "Premium", cost = 3500, speed = 2, quality = 0.12 },
		},
	},
	Oven = {
		name = "Oven",
		tiers = {
			{ name = "Starter", cost = 0, speed = 1, capacity = 1 },
			{ name = "Double", cost = 400, speed = 1.15, capacity = 2 },
			{ name = "Commercial", cost = 1300, speed = 1.5, capacity = 4 },
			{ name = "Premium", cost = 3000, speed = 1.9, capacity = 6 },
		},
	},
	GelatoDisplay = {
		name = "Gelato Display",
		tiers = {
			{ name = "Starter", cost = 0, capacity = 2 },
			{ name = "Four Flavor", cost = 350, capacity = 4 },
			{ name = "Six Flavor", cost = 900, capacity = 6 },
			{ name = "Premium", cost = 2200, capacity = 10 },
		},
	},
	BakeryCase = {
		name = "Bakery Display Case",
		tiers = {
			{ name = "Starter", cost = 0, capacity = 12 },
			{ name = "Medium", cost = 300, capacity = 24 },
			{ name = "Large", cost = 850, capacity = 40 },
			{ name = "Premium", cost = 2000, capacity = 70 },
		},
	},
	Register = {
		name = "Register",
		tiers = {
			{ name = "Basic", cost = 0, speed = 1 },
			{ name = "Digital", cost = 300, speed = 1.15 },
			{ name = "Smart", cost = 850, speed = 1.3 },
			{ name = "Self-order Kiosk", cost = 2000, speed = 1.5 },
		},
	},
})

local TIER_NAMES = { "Artisan", "Masterwork", "Elite", "Luxury", "Prestige", "Diamond", "Celestial", "Empire" }

function Economy.GetEquipmentTier(equipmentId: string, tier: number)
	local equipment = Economy.Equipment[equipmentId]
	assert(equipment, `Unknown equipment {equipmentId}`)
	tier = math.max(1, math.floor(tier))

	if equipment.tiers[tier] then return equipment.tiers[tier] end

	local maxBase = #equipment.tiers
	local base = equipment.tiers[maxBase]
	local extra = tier - maxBase
	local generated = table.clone(base)
	generated.name = `{TIER_NAMES[(extra - 1) % #TIER_NAMES + 1]} {tier}`
	generated.cost = math.floor(math.max(base.cost, 100) * (1.52 ^ extra) / 25) * 25

	if base.speed then
		generated.speed = base.speed * (1 + 0.085 * extra)
	end
	if base.quality then
		generated.quality = math.min(0.32, base.quality + 0.012 * extra)
	end
	if base.capacity then
		generated.capacity = math.floor(base.capacity * (1 + 0.16 * extra))
	end
	return generated
end

Economy.PlayerUpgrades = table.freeze({
	Movement = { name = "Movement Speed", costs = { 100, 250, 500, 900, 1500, 2400 } },
	Carry = { name = "Carry Capacity", costs = { 175, 450, 900, 1750 } },
	Interaction = { name = "Interaction Speed", costs = { 125, 300, 650, 1200, 2200 } },
})

function Economy.GetPlayerUpgradeCost(upgradeId: string, currentLevel: number): number
	local upgrade = Economy.PlayerUpgrades[upgradeId]
	assert(upgrade, `Unknown player upgrade {upgradeId}`)
	currentLevel = math.max(0, math.floor(currentLevel))
	local nextIndex = currentLevel + 1

	if upgrade.costs[nextIndex] then return upgrade.costs[nextIndex] end

	local last = upgrade.costs[#upgrade.costs]
	local extra = nextIndex - #upgrade.costs
	return math.floor(last * (1.48 ^ extra) / 25) * 25
end

Economy.Staff = table.freeze({
	Ava = { name = "Ava", role = "Barista", rarity = "Common", trait = "Friendly", hireCost = 300, wage = 45, speed = 3, accuracy = 4, friendliness = 5 },
	Emi = { name = "Emi", role = "Barista", rarity = "Rare", trait = "Latte Artist", hireCost = 650, wage = 70, speed = 5, accuracy = 5, friendliness = 4 },
	Noa = { name = "Noa", role = "Barista", rarity = "Epic", trait = "Espresso Expert", hireCost = 1400, wage = 105, speed = 6, accuracy = 6, friendliness = 5 },
	Marco = { name = "Marco", role = "Baker", rarity = "Common", trait = "Fast Hands", hireCost = 450, wage = 60, speed = 5, accuracy = 3, friendliness = 3 },
	Poppy = { name = "Poppy", role = "Baker", rarity = "Rare", trait = "Decorator", hireCost = 900, wage = 85, speed = 5, accuracy = 5, friendliness = 5 },
	Juno = { name = "Juno", role = "Baker", rarity = "Epic", trait = "Pastry Star", hireCost = 1800, wage = 125, speed = 7, accuracy = 6, friendliness = 4 },
	Mia = { name = "Mia", role = "Server", rarity = "Common", trait = "Warm Welcome", hireCost = 250, wage = 40, speed = 4, accuracy = 4, friendliness = 4 },
	Theo = { name = "Theo", role = "Server", rarity = "Rare", trait = "Quick Feet", hireCost = 700, wage = 75, speed = 6, accuracy = 5, friendliness = 5 },
	Ruby = { name = "Ruby", role = "Server", rarity = "Epic", trait = "Guest Favorite", hireCost = 1500, wage = 110, speed = 7, accuracy = 6, friendliness = 6 },
	Nina = { name = "Nina", role = "Cashier", rarity = "Common", trait = "Organized", hireCost = 550, wage = 55, speed = 5, accuracy = 5, friendliness = 4 },
	Celeste = { name = "Celeste", role = "Cleaner", rarity = "Rare", trait = "Sparkling Clean", hireCost = 800, wage = 60, speed = 5, accuracy = 6, friendliness = 4 },
	Leo = { name = "Leo", role = "Host", rarity = "Rare", trait = "Charmer", hireCost = 950, wage = 70, speed = 4, accuracy = 4, friendliness = 7 },
	MiraManager = { name = "Mira Jr.", role = "Manager", rarity = "Legendary", trait = "Optimizer", hireCost = 4500, wage = 220, speed = 6, accuracy = 7, friendliness = 6 },
	Finn = { name = "Finn", role = "DeliveryDriver", rarity = "Rare", trait = "Courier", hireCost = 1200, wage = 85, speed = 7, accuracy = 4, friendliness = 4 },
	Jay = { name = "Jay", role = "Dishwasher", rarity = "Common", trait = "Steady", hireCost = 500, wage = 50, speed = 4, accuracy = 5, friendliness = 3 },
	Sol = { name = "Sol", role = "Security", rarity = "Rare", trait = "Calm", hireCost = 1300, wage = 95, speed = 4, accuracy = 5, friendliness = 4 },
	Liv = { name = "Liv", role = "SocialMedia", rarity = "Epic", trait = "Trendsetter", hireCost = 2200, wage = 140, speed = 5, accuracy = 5, friendliness = 6 },
	Bea = { name = "Bea", role = "StockClerk", rarity = "Common", trait = "Efficient", hireCost = 600, wage = 55, speed = 5, accuracy = 5, friendliness = 3 },
})

Economy.Training = table.freeze({ costs = { 500, 1200, 2500, 5000 } })

function Economy.GetTrainingCost(currentLevel: number): number
	currentLevel = math.max(0, math.floor(currentLevel))
	local nextIndex = currentLevel + 1
	if Economy.Training.costs[nextIndex] then return Economy.Training.costs[nextIndex] end
	local last = Economy.Training.costs[#Economy.Training.costs]
	local extra = nextIndex - #Economy.Training.costs
	return math.floor(last * (1.58 ^ extra) / 50) * 50
end

function Economy.GetMovementMultiplier(level: number): number
	level = math.max(0, level)
	-- Infinite but diminishing. It never explodes into unusable movement speed.
	return 1 + math.min(level, 10) * 0.04 + math.sqrt(math.max(0, level - 10)) * 0.012
end

return table.freeze(Economy)
