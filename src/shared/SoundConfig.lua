--!strict

-- Replace zeroes with owned/moderated Roblox audio asset IDs. Keeping audio in
-- one module prevents UI code from silently introducing unlicensed sounds.
return table.freeze({
	UIClick = 0,
	Purchase = 0,
	Cash = 0,
	XP = 0,
	Espresso = 0,
	MilkPour = 0,
	Oven = 0,
	Ding = 0,
	Footsteps = 0,
	TrayPickup = 0,
	Plate = 0,
	CustomerHappy = 0,
	CustomerUnhappy = 0,
	LevelUp = 0,
	EventStart = 0,
	Upgrade = 0,
	Construction = 0,
	Clean = 0,
	MusicCatalog = table.freeze({
		CozyMorning = 0,
		CafeAfternoon = 0,
		EveningJazz = 0,
		RainyCafe = 0,
		Festival = 0,
	}),
	Playlists = table.freeze({
		Cafe = table.freeze({ "CozyMorning", "CafeAfternoon", "EveningJazz" }),
		City = table.freeze({ "CafeAfternoon", "EveningJazz" }),
		RainyDay = table.freeze({ "RainyCafe" }),
		Festival = table.freeze({ "Festival" }),
	}),
})
