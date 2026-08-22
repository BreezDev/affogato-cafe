--!strict

-- Community/update codes live here.
-- Players can type codes in any capitalization.
-- Supported reward fields:
-- cash, xp, tipJar, ingredients, sticker, earningsBoostSeconds, expiresAt, enabled

return table.freeze({
	BETA = {
		enabled = true,
		description = "Beta launch gift",
		cash = 500,
		xp = 75,
		ingredients = {
			CoffeeBeans = 5,
			Milk = 5,
			PastryDough = 4,
		},
		sticker = "Beta Barista",
	},

	WELCOME = {
		enabled = true,
		description = "Welcome to Affogato City",
		cash = 250,
		tipJar = 50,
		ingredients = {
			VanillaGelato = 4,
			CoffeeBeans = 4,
		},
	},

	AFFOGATO = {
		enabled = true,
		description = "A sweet little boost",
		earningsBoostSeconds = 10 * 60,
		ingredients = {
			VanillaGelato = 6,
			CoffeeBeans = 6,
		},
	},
})
