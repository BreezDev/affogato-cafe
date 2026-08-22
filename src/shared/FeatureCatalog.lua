--!strict

local Catalog = {}

Catalog.CustomerGroups = table.freeze({
	Solo = { name = "Solo Guest", min = 1, max = 1, tip = 1.0 },
	Couple = { name = "Couple", min = 2, max = 2, tip = 1.15 },
	Friends = { name = "Friend Group", min = 2, max = 4, tip = 1.25 },
	Family = { name = "Family", min = 2, max = 4, tip = 1.2 },
	Office = { name = "Coworkers", min = 2, max = 4, tip = 1.3 },
	Tourists = { name = "Tourists", min = 2, max = 3, tip = 1.25 },
	Birthday = { name = "Birthday Group", min = 3, max = 5, tip = 1.65 },
	InfluencerCrew = { name = "Creator Crew", min = 2, max = 3, tip = 1.7 },
})

Catalog.Personalities = table.freeze({
	Chill = { name = "Chill", patience = 1.25, tip = 1.0, review = 0.1 },
	Impatient = { name = "Impatient", patience = 0.7, tip = 1.1, review = -0.05 },
	Picky = { name = "Picky", patience = 0.9, tip = 1.15, review = 0 },
	Generous = { name = "Generous", patience = 1.0, tip = 1.8, review = 0.08 },
	Foodie = { name = "Foodie", patience = 1.0, tip = 1.35, review = 0.14 },
	Regular = { name = "Regular", patience = 1.2, tip = 1.25, review = 0.12 },
	Influencer = { name = "Influencer", patience = 0.95, tip = 1.35, review = 0.18 },
	Critic = { name = "Food Critic", patience = 0.85, tip = 1.5, review = 0.25 },
	Celebrity = { name = "Celebrity", patience = 1.05, tip = 2.2, review = 0.2 },
	Tourist = { name = "Tourist", patience = 1.1, tip = 1.25, review = 0.06 },
})

Catalog.RecipeRarity = table.freeze({
	Common = { color = { 238, 233, 224 }, multiplier = 1.0 },
	Uncommon = { color = { 190, 225, 184 }, multiplier = 1.1 },
	Rare = { color = { 180, 211, 245 }, multiplier = 1.25 },
	Epic = { color = { 223, 191, 245 }, multiplier = 1.5 },
	Legendary = { color = { 249, 211, 105 }, multiplier = 2.0 },
	Seasonal = { color = { 246, 180, 203 }, multiplier = 1.55 },
	Secret = { color = { 103, 88, 116 }, multiplier = 2.5 },
})

Catalog.SpecialStations = table.freeze({
	Tea = { name = "Tea Bar", unlock = 4, cost = 850, icon = "🫖" },
	Boba = { name = "Boba Bar", unlock = 6, cost = 1600, icon = "🧋" },
	Smoothie = { name = "Smoothie Bar", unlock = 8, cost = 2300, icon = "🥤" },
	Cake = { name = "Cake Studio", unlock = 10, cost = 3600, icon = "🎂" },
	Waffle = { name = "Waffle Bar", unlock = 12, cost = 4800, icon = "🧇" },
	Pancake = { name = "Pancake Bar", unlock = 14, cost = 6200, icon = "🥞" },
	Sandwich = { name = "Lunch Counter", unlock = 16, cost = 7600, icon = "🥪" },
	Seasonal = { name = "Seasonal Kitchen", unlock = 18, cost = 9000, icon = "✨" },
})

Catalog.Pets = table.freeze({
	CafeCat = { name = "Café Cat", cost = 2500, bonus = 0.03, icon = "🐱" },
	Bunny = { name = "Bunny", cost = 3500, bonus = 0.04, icon = "🐰" },
	Corgi = { name = "Corgi", cost = 5000, bonus = 0.05, icon = "🐶" },
	Bird = { name = "Songbird", cost = 6500, bonus = 0.06, icon = "🐦" },
})

Catalog.Titles = table.freeze({
	{ id = "NewOwner", name = "New Café Owner", requirement = 0 },
	{ id = "LatteLegend", name = "Latte Legend", requirement = 50 },
	{ id = "CroissantQueen", name = "Croissant Royalty", requirement = 125 },
	{ id = "CityFavorite", name = "City Favorite", requirement = 300 },
	{ id = "MasterBarista", name = "Master Barista", requirement = 650 },
	{ id = "CafeIcon", name = "Café Icon", requirement = 1500 },
	{ id = "AffogatoEmpire", name = "Affogato Empire", requirement = 5000 },
})

Catalog.Investments = table.freeze({
	Marketing = { name = "Local Marketing", baseCost = 500, description = "Increases customer traffic." },
	Delivery = { name = "Delivery Network", baseCost = 750, description = "Improves delivery rewards." },
	SocialMedia = { name = "Social Media", baseCost = 900, description = "Boosts viral event odds." },
	Maintenance = { name = "Equipment Maintenance", baseCost = 1100, description = "Improves preparation quality." },
	Training = { name = "Staff Academy", baseCost = 1250, description = "Improves employee growth." },
})

Catalog.Franchises = table.freeze({
	Downtown = { name = "Downtown Café", cost = 30000, icon = "🏙️" },
	Beach = { name = "Beach Café", cost = 65000, icon = "🏖️" },
	Ski = { name = "Snowy Lodge Café", cost = 110000, icon = "🏔️" },
	Tokyo = { name = "Neon City Café", cost = 180000, icon = "🌃" },
	Paris = { name = "Parisian Café", cost = 275000, icon = "🗼" },
	Garden = { name = "Magic Garden Café", cost = 400000, icon = "🌸" },
})

Catalog.Districts = table.freeze({
	"Central Plaza", "Bakery Row", "Downtown", "Riverside", "Residential",
	"Shopping Street", "Festival Square", "City Park",
})

Catalog.Weather = table.freeze({
	Sunny = { name = "Sunny", icon = "☀️", demand = 1.0 },
	Rain = { name = "Rain", icon = "🌧️", demand = 1.12 },
	Storm = { name = "Thunderstorm", icon = "⛈️", demand = 0.9 },
	Snow = { name = "Snow", icon = "❄️", demand = 1.08 },
	Fog = { name = "Fog", icon = "🌫️", demand = 0.95 },
	Blossoms = { name = "Spring Blossoms", icon = "🌸", demand = 1.18 },
	Heat = { name = "Heatwave", icon = "🔥", demand = 1.1 },
})

Catalog.Seasons = table.freeze({ "Spring", "Summer", "Autumn", "Winter" })

Catalog.Holidays = table.freeze({
	Valentines = { name = "Valentine's Week", icon = "💗" },
	Easter = { name = "Spring Egg Hunt", icon = "🐣" },
	Summer = { name = "Summer Festival", icon = "🎆" },
	Halloween = { name = "Halloween", icon = "🎃" },
	Christmas = { name = "Winter Holidays", icon = "🎄" },
	Lunar = { name = "Lunar New Year", icon = "🧧" },
	Anniversary = { name = "Affogato Anniversary", icon = "🎂" },
})

Catalog.Collectibles = table.freeze({
	"Golden Bean", "City Postcard", "Pink Plush", "Mira's Stamp",
	"Secret Recipe Book", "River Shell", "Festival Ticket", "Tiny Trophy",
})

Catalog.Stickers = table.freeze({
	"Latte Heart", "Croissant", "Mira", "Café Cat", "Golden Bean",
	"City Hall", "Birthday Cake", "Snowflake", "Cherry Blossom", "VIP Crown",
})

Catalog.QuestChains = table.freeze({
	{
		id = "MiraWelcome", name = "Mira's Welcome", npc = "Mira",
		steps = {
			"Visit Mira's Market", "Order a premium ingredient", "Serve 3 customers", "Decorate your café",
		},
	},
	{
		id = "CriticStory", name = "The Hidden Critic", npc = "Food Critic",
		steps = { "Reach 4.0 reputation", "Serve a 90%+ quality order", "Complete a rush", "Earn a 5-star review" },
	},
	{
		id = "DecoratorStory", name = "The Perfect Corner", npc = "Celeste",
		steps = { "Place 5 decorations", "Build a photo spot", "Reach 150 ambience", "Win a décor contest" },
	},
	{
		id = "RivalStory", name = "Friendly Rivalry", npc = "Rival Owner",
		steps = { "Meet your rival", "Beat their daily score", "Host a catering job", "Win City Favorite" },
	},
})

Catalog.DailyChallenges = table.freeze({
	"Bakery Day", "Perfect Latte Day", "VIP Day", "No Staff Challenge",
	"Speed Service", "Dessert Only", "Tea Time", "Clean Café",
})

Catalog.Packaging = table.freeze({
	Basic = { name = "Basic Packaging", cost = 0, tip = 1.0 },
	Pastel = { name = "Pastel Branded Boxes", cost = 2500, tip = 1.05 },
	Premium = { name = "Premium Ribbon Packaging", cost = 7500, tip = 1.12 },
	Luxury = { name = "Luxury Café Packaging", cost = 20000, tip = 1.2 },
})

Catalog.Music = table.freeze({
	"Cozy Morning", "Bossa Café", "Soft Piano", "City Pop", "Rainy Lo-fi", "Evening Jazz",
})

Catalog.UniformColors = table.freeze({ "Blush", "Sage", "Cream", "Cocoa", "Lavender", "Gold" })

return table.freeze(Catalog)
