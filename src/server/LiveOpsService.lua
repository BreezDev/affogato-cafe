--!strict

local Players = game:GetService("Players")
local Catalog = require(game.ReplicatedStorage.Affogato.FeatureCatalog)

local LiveOpsService = {}
LiveOpsService.Changed = Instance.new("BindableEvent")

local state = {
	weeklyTheme = "Cozy City Week",
	showroom = { "Blush Heart Rug", "Macaron Display Tower", "Flower Photo Wall" },
	auction = { name = "Golden Café Clock", price = 5000, endsAt = os.time() + 900 },
	serverChallenge = { name = "Serve 250 Orders Together", progress = 0, target = 250 },
	cityLevel = 1,
	holiday = nil,
	featuredDistrict = "Central Plaza",
}

local showroomPool = {
	"Blush Heart Rug", "Macaron Display Tower", "Flower Photo Wall", "Café Cat Nook",
	"Bunny Night Lamp", "Vintage Painting", "Dessert Shelf", "Trophy Case",
	"Neon Coffee Sign", "Arch Planter", "Cream Sofa", "Grand Piano",
}

local auctionPool = {
	"Golden Café Clock", "Rare Strawberry Jukebox", "Crystal Affogato Statue",
	"Cherry Blossom Piano", "Vintage Delivery Scooter", "Royal Dessert Cart",
}

local function holidayForDate()
	local date = os.date("*t")
	if date.month == 2 and date.day <= 16 then return "Valentines" end
	if date.month == 3 or date.month == 4 then return "Easter" end
	if date.month >= 6 and date.month <= 8 then return "Summer" end
	if date.month == 10 then return "Halloween" end
	if date.month == 12 then return "Christmas" end
	if date.month == 1 and date.day <= 31 then return "Lunar" end
	return nil
end

local function rotate(daySeed: number)
	local start = (daySeed * 3) % #showroomPool + 1
	state.showroom = {}
	for offset = 0, 4 do
		table.insert(state.showroom, showroomPool[(start + offset - 1) % #showroomPool + 1])
	end

	local auctionName = auctionPool[(daySeed * 5) % #auctionPool + 1]
	state.auction = {
		name = auctionName,
		price = 4500 + (daySeed % 8) * 750,
		endsAt = os.time() + 900,
	}
	state.featuredDistrict = Catalog.Districts[(daySeed * 7) % #Catalog.Districts + 1]
	state.weeklyTheme = ({
		"Cozy City Week", "Dessert Festival Week", "Photo Tour Week",
		"Double Friendship Week", "Bakery Spotlight Week", "Night Market Week",
	})[(math.floor(daySeed / 7) % 6) + 1]
	state.holiday = holidayForDate()
	LiveOpsService.Changed:Fire(state)
end

function LiveOpsService.RecordOrder()
	state.serverChallenge.progress += 1
	local total = 0
	for _, player in Players:GetPlayers() do
		local completed = player:GetAttribute("AffogatoCompletedOrders")
		if type(completed) == "number" then total += completed end
	end
	state.cityLevel = math.max(1, math.floor(total / 100) + 1)
	LiveOpsService.Changed:Fire(state)
end

function LiveOpsService.GetState()
	local holiday = state.holiday and Catalog.Holidays[state.holiday]
	return {
		weeklyTheme = state.weeklyTheme,
		showroom = table.clone(state.showroom),
		auction = table.clone(state.auction),
		serverChallenge = table.clone(state.serverChallenge),
		cityLevel = state.cityLevel,
		holiday = holiday and { id = state.holiday, name = holiday.name, icon = holiday.icon } or nil,
		featuredDistrict = state.featuredDistrict,
	}
end

function LiveOpsService.NewDay(day: number)
	rotate(day)
end

function LiveOpsService.Start()
	rotate(math.floor(os.time() / 86400))
	task.spawn(function()
		while task.wait(60) do
			if state.auction.endsAt <= os.time() then
				rotate(math.floor(os.time() / 900))
			end
		end
	end)
end

return LiveOpsService
