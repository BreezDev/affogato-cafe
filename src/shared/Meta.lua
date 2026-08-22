--!strict

-- Long-term content/progression metadata.
-- Expansion and fame are intentionally procedural so the game never reaches
-- a hard "fully upgraded" wall.

local Meta = {}

Meta.Furniture = table.freeze({
	CozyTable = { name = "Cozy Table", theme = "Cozy", cost = 90, ambience = 5, size = { 2, 2 }, color = { 133, 87, 55 } },
	WoodChair = { name = "Wood Chair", theme = "Cozy", cost = 45, ambience = 3, size = { 1, 1 }, color = { 154, 103, 67 } },
	Monstera = { name = "Monstera Plant", theme = "Natural", cost = 70, ambience = 6, size = { 1, 1 }, color = { 80, 139, 83 } },
	CreamSofa = { name = "Cream Sofa", theme = "Parisian", cost = 240, ambience = 15, size = { 3, 1 }, color = { 236, 220, 196 } },
	MarbleTable = { name = "Marble Table", theme = "Modern", cost = 180, ambience = 8, size = { 2, 2 }, color = { 220, 220, 214 } },
	PinkFlowers = { name = "Pink Flower Vase", theme = "Pink Café", cost = 85, ambience = 7, size = { 1, 1 }, color = { 232, 153, 175 } },
	VintagePainting = { name = "Vintage Coffee Painting", theme = "Italian Café", cost = 140, ambience = 10, size = { 2, 1 }, color = { 115, 70, 52 } },
	IndustrialLamp = { name = "Industrial Floor Lamp", theme = "Industrial", cost = 120, ambience = 6, size = { 1, 1 }, color = { 67, 68, 69 } },

	-- Additional long-session decoration targets.
	PendantLamp = { name = "Rose Pendant Lamp", theme = "Pink Café", cost = 325, ambience = 18, size = { 1, 1 }, color = { 218, 151, 165 } },
	DessertShelf = { name = "Dessert Display Shelf", theme = "Cozy", cost = 480, ambience = 24, size = { 3, 1 }, color = { 172, 120, 80 } },
	WindowBooth = { name = "Window Booth", theme = "Parisian", cost = 650, ambience = 32, size = { 4, 2 }, color = { 239, 211, 218 } },
	ArchPlanter = { name = "Flower Arch Planter", theme = "Natural", cost = 900, ambience = 42, size = { 3, 1 }, color = { 104, 157, 103 } },
	TrophyCase = { name = "Café Trophy Case", theme = "Luxury", cost = 1800, ambience = 75, size = { 3, 1 }, color = { 196, 160, 83 } },
	NeonCoffeeSign = { name = "Neon Coffee Sign", theme = "Modern", cost = 2400, ambience = 90, size = { 3, 1 }, color = { 242, 152, 181 } },
	GrandPiano = { name = "Grand Café Piano", theme = "Luxury", cost = 6000, ambience = 180, size = { 4, 3 }, color = { 48, 42, 40 } },
	IndoorFountain = { name = "Indoor Dessert Fountain", theme = "Luxury", cost = 12000, ambience = 300, size = { 4, 4 }, color = { 208, 192, 163 } },
	HeartRug = { name = "Blush Heart Rug", theme = "Pink Café", cost = 420, ambience = 22, size = { 3, 3 }, color = { 240, 180, 195 } },
	MacaronTower = { name = "Macaron Display Tower", theme = "Parisian", cost = 980, ambience = 48, size = { 2, 2 }, color = { 235, 205, 214 } },
	CakeCart = { name = "Strawberry Cake Cart", theme = "Pink Café", cost = 1450, ambience = 65, size = { 3, 2 }, color = { 233, 167, 184 } },
	FlowerWall = { name = "Flower Photo Wall", theme = "Natural", cost = 2200, ambience = 110, size = { 4, 1 }, color = { 128, 168, 119 } },
	CatBed = { name = "Café Cat Nook", theme = "Cozy", cost = 1250, ambience = 60, size = { 2, 2 }, color = { 226, 198, 170 } },
	BunnyLamp = { name = "Bunny Night Lamp", theme = "Cute", cost = 1750, ambience = 80, size = { 2, 1 }, color = { 249, 220, 231 } },

	-- Premium Decor gamepass collection.
	VelvetHeartSofa = { name = "Velvet Heart Sofa", theme = "Premium", cost = 1800, ambience = 95, size = { 4, 2 }, color = { 235, 164, 190 }, premium = true },
	GoldenMacaronCart = { name = "Golden Macaron Cart", theme = "Premium", cost = 2600, ambience = 125, size = { 3, 2 }, color = { 231, 198, 103 }, premium = true },
	CrystalFlowerLamp = { name = "Crystal Flower Lamp", theme = "Premium", cost = 3200, ambience = 150, size = { 2, 2 }, color = { 229, 205, 240 }, premium = true },
	LuxuryPhotoWall = { name = "Luxury Photo Wall", theme = "Premium", cost = 4800, ambience = 220, size = { 4, 1 }, color = { 243, 188, 208 }, premium = true },
})

local BASE_EXPANSIONS = {
	{ name = "Starter Café", cost = 0, halfWidth = 14, halfDepth = 10, floorCount = 1 },
	{ name = "Larger Seating Area", cost = 800, halfWidth = 18, halfDepth = 13, floorCount = 1 },
	{ name = "Bakery Kitchen", cost = 2200, halfWidth = 22, halfDepth = 16, floorCount = 1 },
	{ name = "Large Café Floor", cost = 5000, halfWidth = 27, halfDepth = 20, floorCount = 1 },
	{ name = "Outdoor Patio", cost = 10000, halfWidth = 32, halfDepth = 23, floorCount = 1 },
	{ name = "Premium Second Floor", cost = 22000, halfWidth = 36, halfDepth = 27, floorCount = 2 },
}

Meta.Expansions = table.freeze(BASE_EXPANSIONS)

function Meta.GetExpansion(level: number)
	level = math.max(1, math.floor(level))
	if BASE_EXPANSIONS[level] then
		return BASE_EXPANSIONS[level]
	end

	local extra = level - #BASE_EXPANSIONS
	-- The lot footprint eventually caps; long-term expansion becomes vertical
	-- and prestige-oriented instead of spilling into neighboring player lots.
	local halfWidth = math.min(40, 36 + extra * 1.2)
	local halfDepth = math.min(31, 27 + extra)
	local floorCount = 2 + math.floor((extra - 1) / 3)
	local cost = math.floor(22000 * (1.42 ^ extra) / 100) * 100
	local districtTier = math.floor((extra - 1) / 5) + 1
	return {
		name = `Sky Café {districtTier}-{extra}`,
		cost = cost,
		halfWidth = halfWidth,
		halfDepth = halfDepth,
		floorCount = floorCount,
		procedural = true,
	}
end

Meta.CustomerTypes = table.freeze({
	Normal = { name = "Customer", patience = 1, spending = 1, tip = 1 },
	Student = { name = "Student", patience = 1.2, spending = 0.82, tip = 0.8 },
	OfficeWorker = { name = "Office Worker", patience = 0.72, spending = 1.1, tip = 1.35 },
	ParentChild = { name = "Parent + Child", patience = 1.05, spending = 1.35, tip = 1 },
	CoffeeSnob = { name = "Coffee Snob", patience = 0.9, spending = 1.4, tip = 1.5, minReputation = 2.5 },
	Influencer = { name = "Influencer", patience = 1, spending = 1.45, tip = 1.35, minReputation = 3 },
	Tourist = { name = "Tourist", patience = 1.1, spending = 1.3, tip = 1.2, minReputation = 2 },
	Regular = { name = "Regular", patience = 1.15, spending = 1.15, tip = 1.3, minReputation = 2.5 },
	FoodCritic = { name = "Food Critic", patience = 0.85, spending = 1.6, tip = 1.7, minReputation = 3.5, rare = true },
	Celebrity = { name = "Celebrity", patience = 0.92, spending = 2, tip = 2.2, minReputation = 4, rare = true },
	CafeInvestor = { name = "Café Investor", patience = 1, spending = 1.7, tip = 1.5, minReputation = 4.25, rare = true },
	Mystery = { name = "Mystery Guest", patience = 1, spending = 2.2, tip = 2.4, minReputation = 3.75, rare = true },
	FamousChef = { name = "Famous Chef", patience = 0.9, spending = 2.0, tip = 2.0, minReputation = 4, rare = true },
	VIP = { name = "VIP Guest", patience = 1.15, spending = 2.3, tip = 2.5, minReputation = 4.2, rare = true },
})

Meta.Events = table.freeze({
	MorningRush = {
		name = "Morning Rush", icon = "☀️", color = "Peach",
		description = "Breakfast crowds are pouring in!", duration = 90,
		spawnMultiplier = 0.48, tipMultiplier = 1.15,
		preferences = { "Espresso", "Latte", "Croissant", "Muffin" },
	},
	AfterSchool = {
		name = "After-School Rush", icon = "🎒", color = "Lilac",
		description = "Students want sweet treats and quick drinks.", duration = 90,
		spawnMultiplier = 0.58, patienceMultiplier = 1.15,
		preferences = { "IcedLatte", "Cookie", "Muffin", "Latte" },
	},
	GoldenCoffee = {
		name = "Golden Coffee", icon = "✨", color = "Gold",
		description = "Coffee orders are glowing and completed orders pay 3x!", duration = 75,
		spawnMultiplier = 0.68, earningsMultiplier = 3.0,
		preferences = { "Espresso", "Latte", "CaramelLatte", "Mocha" },
	},
	MegaRush = {
		name = "Mega Rush", icon = "🔥", color = "Pink",
		description = "A huge rush has hit the city!", duration = 70,
		spawnMultiplier = 0.28, earningsMultiplier = 1.65, patienceMultiplier = 1.25,
	},
	DoubleXP = {
		name = "Double XP", icon = "⭐", color = "Gold",
		description = "Every completed order gives double XP.", duration = 100,
		xpMultiplier = 2.0,
	},
	TripleTips = {
		name = "Tip Frenzy", icon = "💸", color = "Green",
		description = "Customers are leaving triple tips!", duration = 95,
		tipMultiplier = 3.0,
	},
	RainyDay = {
		name = "Cozy Rain", icon = "🌧️", color = "Blue",
		description = "Warm drinks and pastries are extra popular.", duration = 120,
		spawnMultiplier = 0.80, earningsMultiplier = 1.4, patienceMultiplier = 1.35,
		preferences = { "Espresso", "Latte", "HotChocolate", "Croissant", "Cookie" },
	},
	HeatWave = {
		name = "Gelato Heatwave", icon = "☀️", color = "Gold",
		description = "Iced drinks and affogatos are trending.", duration = 120,
		spawnMultiplier = 0.72, earningsMultiplier = 1.6,
		preferences = { "IcedLatte", "ClassicAffogato", "ChocolateAffogato", "BerryAffogato" },
	},
	ViralPost = {
		name = "Viral Post", icon = "📱", color = "Pink",
		description = "Your café is trending across Affogato City!", duration = 85,
		spawnMultiplier = 0.36, earningsMultiplier = 1.45, tipMultiplier = 1.3,
	},
	SupplierSale = {
		name = "Supplier Sale", icon = "🛒", color = "Green",
		description = "Suppliers are running a city-wide sale.", duration = 120,
		supplierDiscount = 0.7,
	},
	ExpressDelivery = {
		name = "Express Delivery", icon = "🚚", color = "Blue",
		description = "Supplier trucks are moving extra fast.", duration = 110,
		deliveryMultiplier = 0.25, supplierDiscount = 0.9,
	},
	LocalFestival = {
		name = "Dessert Festival", icon = "🎪", color = "Pink",
		description = "Festival visitors are flooding the city.", duration = 110,
		spawnMultiplier = 0.42, earningsMultiplier = 1.85,
		preferences = { "ClassicAffogato", "ChocolateAffogato", "Cookie", "Croissant", "CakeSlice" },
	},
	BirthdayParty = {
		name = "Birthday Party", icon = "🎂", color = "Pink",
		description = "A birthday crowd is celebrating at the café!", duration = 100,
		spawnMultiplier = 0.60, tipMultiplier = 1.7, extraItemChance = 0.72,
		preferences = { "CakeSlice", "Cookie", "Croissant", "Muffin", "Latte" },
	},
	HappyHour = {
		name = "Happy Hour", icon = "😊", color = "Peach",
		description = "Guests are relaxed and extra generous.", duration = 110,
		patienceMultiplier = 1.65, tipMultiplier = 1.4,
	},
	PerfectBeans = {
		name = "Perfect Bean Batch", icon = "🫘", color = "Green",
		description = "A perfect roast gives a quality bonus.", duration = 100,
		qualityBonus = 0.08,
		preferences = { "Espresso", "Latte", "CaramelLatte", "Mocha" },
	},
	LuckyDay = {
		name = "Lucky Café Day", icon = "🍀", color = "Green",
		description = "Cash, XP, and patience all get a boost.", duration = 100,
		earningsMultiplier = 1.5, xpMultiplier = 1.5, patienceMultiplier = 1.3,
	},
	NightMarket = {
		name = "Night Market", icon = "🌙", color = "Lilac",
		description = "Late-night visitors fill the streets.", duration = 115,
		spawnMultiplier = 0.62, tipMultiplier = 1.75,
	},
	CroissantCraze = {
		name = "Croissant Craze", icon = "🥐", color = "Peach",
		description = "Butter croissants are the city's obsession.", duration = 90,
		earningsMultiplier = 1.5, preferences = { "Croissant", "Latte", "Espresso" },
	},
	AffogatoFever = {
		name = "Affogato Fever", icon = "🍨", color = "Pink",
		description = "Affogatos are everywhere!", duration = 90,
		earningsMultiplier = 2.0, preferences = { "ClassicAffogato", "ChocolateAffogato", "BerryAffogato" },
	},
	TeaTime = {
		name = "Tea Time", icon = "🫖", color = "Green",
		description = "Tea drinks are trending around the city.", duration = 95,
		earningsMultiplier = 1.5, preferences = { "MatchaLatte", "HoneyTea", "MilkTea" },
	},
	BobaBoom = {
		name = "Boba Boom", icon = "🧋", color = "Pink",
		description = "Boba is all over the social feed.", duration = 95,
		earningsMultiplier = 1.6, preferences = { "BrownSugarBoba", "StrawberryBoba" },
	},
	BrunchBoom = {
		name = "Brunch Boom", icon = "🥞", color = "Peach",
		description = "Big brunch groups are ordering larger tables.", duration = 110,
		spawnMultiplier = 0.56, extraItemChance = 0.80, earningsMultiplier = 1.35,
		preferences = { "Latte", "CaramelLatte", "Croissant", "Muffin", "Waffle", "Pancakes" },
	},
	CelebrityVisit = {
		name = "Celebrity Visit", icon = "🌟", color = "Gold",
		description = "Rare VIP guests are arriving today.", duration = 105,
		rareCustomerMultiplier = 6.0, tipMultiplier = 1.5,
	},
	CriticWeek = {
		name = "Critic Spotlight", icon = "📝", color = "Gold",
		description = "Food critics are visiting cafés around town.", duration = 100,
		rareCustomerMultiplier = 4.0, qualityBonus = 0.03,
	},
	CityFavorite = {
		name = "City Favorite Spotlight", icon = "🏆", color = "Gold",
		description = "The city featured your café!", duration = 80,
		earningsMultiplier = 2.0, tipMultiplier = 2.0,
	},
	CateringWave = {
		name = "Catering Wave", icon = "🍽️", color = "Lilac",
		description = "Off-site events are requesting huge café orders.", duration = 105,
		earningsMultiplier = 1.5, extraItemChance = 0.75,
	},
	WeddingWeekend = {
		name = "Wedding Weekend", icon = "💍", color = "Pink",
		description = "Wedding parties are booking desserts and drinks.", duration = 105,
		tipMultiplier = 2.0, extraItemChance = 0.8,
		preferences = { "CakeSlice", "Latte", "BlossomLatte", "ClassicAffogato" },
	},
	SchoolFundraiser = {
		name = "School Fundraiser", icon = "🎈", color = "Blue",
		description = "A community fundraiser brings a steady crowd.", duration = 110,
		spawnMultiplier = 0.55, patienceMultiplier = 1.4, earningsMultiplier = 1.25,
	},
	SecretMenu = {
		name = "Secret Menu Hunt", icon = "🔐", color = "Lilac",
		description = "Guests are asking about rare recipes.", duration = 90,
		earningsMultiplier = 1.7, rareCustomerMultiplier = 2.0,
	},
	SnowDay = {
		name = "Snow Day", icon = "❄️", color = "Blue",
		description = "Cozy winter drinks are selling fast.", duration = 110,
		patienceMultiplier = 1.3, earningsMultiplier = 1.4,
		preferences = { "HotChocolate", "PeppermintMocha", "Latte", "Cookie" },
	},
	BlossomFestival = {
		name = "Blossom Festival", icon = "🌸", color = "Pink",
		description = "Spring blossoms bring tourists and photo crowds.", duration = 110,
		spawnMultiplier = 0.55, tipMultiplier = 1.45,
		preferences = { "BlossomLatte", "MatchaLatte", "BerryAffogato" },
	},
})

Meta.LevelUnlocks = table.freeze({
	{ level = 1, name = "Basic Coffee & Bakery" },
	{ level = 5, name = "Local Supplier" },
	{ level = 10, name = "Pistachio Collection" },
	{ level = 15, name = "Matcha Collection" },
	{ level = 20, name = "Advanced Staff" },
	{ level = 25, name = "Tiramisu" },
	{ level = 30, name = "Major Café Expansion" },
	{ level = 40, name = "Macarons" },
	{ level = 50, name = "Luxury Furniture" },
})

function Meta.GetNextUnlock(level: number)
	for _, unlock in Meta.LevelUnlocks do
		if unlock.level > level then return unlock end
	end
	local nextLevel = math.ceil((level + 1) / 10) * 10
	return { level = nextLevel, name = `Mastery Collection {math.floor(nextLevel / 10)}` }
end

-- Fame is no longer rating-only. The service also checks completed orders,
-- which prevents "Viral Café" after two good customers.
Meta.FameTiers = table.freeze({
	{ orders = 0, rating = 1.0, name = "New Café" },
	{ orders = 5, rating = 1.6, name = "Neighborhood Starter" },
	{ orders = 20, rating = 2.2, name = "Local Favorite" },
	{ orders = 50, rating = 2.8, name = "Busy Café" },
	{ orders = 100, rating = 3.3, name = "City Favorite" },
	{ orders = 250, rating = 3.8, name = "Trending Café" },
	{ orders = 600, rating = 4.15, name = "Viral Café" },
	{ orders = 1500, rating = 4.45, name = "Famous Café" },
	{ orders = 4000, rating = 4.7, name = "Iconic Café" },
	{ orders = 10000, rating = 4.88, name = "World-Famous Empire" },
})

Meta.Challenges = table.freeze({
	{ id = "ServeOrders", description = "Serve 10 customer orders", target = 10, rewardCash = 150, rewardXP = 80 },
	{ id = "PerfectOrders", description = "Complete 3 perfect orders", target = 3, rewardCash = 200, rewardXP = 100 },
	{ id = "EarnCash", description = "Earn $300 from orders", target = 300, rewardCash = 125, rewardXP = 75 },
	{ id = "MakeAffogato", description = "Make 5 affogatos", target = 5, rewardCash = 175, rewardXP = 90 },
})

Meta.Gamepasses = table.freeze({
	VIP = 0,
	ExtraEmployeeSlot = 0,
	PremiumDecor = 0,
	CafeCat = 0,
})

Meta.DeveloperProducts = table.freeze({
	EmergencyRestock = 3709248098,
	CashSmall = 3709248164,
	CashMedium = 3709248241,
	CashLarge = 3709248361,
	Earnings15 = 3709248504,
	Earnings30 = 3709248580,
	InstantDelivery = 3709248823,
})

return table.freeze(Meta)
