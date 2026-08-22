--!strict

export type Recipe = {
	id: string,
	displayName: string,
	category: "Drink" | "Bakery" | "Affogato" | "Tea" | "Boba" | "Smoothie" | "Meal" | "Seasonal",
	price: number,
	steps: { string },
	station: string,
	ingredients: { [string]: number },
	unlockLevel: number?,
	rarity: string?,
	season: string?,
	secret: boolean?,
}

local list: { Recipe } = {
	{ id = "Espresso", displayName = "Espresso", category = "Drink", price = 5, steps = { "SelectCup", "PullEspresso" }, station = "Coffee", ingredients = { CoffeeBeans = 1 }, rarity = "Common" },
	{ id = "Latte", displayName = "Latte", category = "Drink", price = 7, steps = { "SelectCup", "PullEspresso", "AddMilk", "LatteArt" }, station = "Coffee", ingredients = { CoffeeBeans = 1, Milk = 1 }, rarity = "Common" },
	{ id = "CaramelLatte", displayName = "Caramel Latte", category = "Drink", price = 8, steps = { "SelectCup", "PullEspresso", "AddMilk", "AddCaramel", "LatteArt" }, station = "Coffee", ingredients = { CoffeeBeans = 1, Milk = 1, Syrup = 1 }, unlockLevel = 3, rarity = "Uncommon" },
	{ id = "IcedLatte", displayName = "Iced Latte", category = "Drink", price = 8, steps = { "SelectIcedCup", "AddIce", "PullEspresso", "AddMilk" }, station = "Coffee", ingredients = { CoffeeBeans = 1, Milk = 1 }, unlockLevel = 2, rarity = "Uncommon" },
	{ id = "Mocha", displayName = "Chocolate Mocha", category = "Drink", price = 9, steps = { "SelectCup", "PullEspresso", "AddChocolate", "AddMilk", "LatteArt" }, station = "Coffee", ingredients = { CoffeeBeans = 1, Milk = 1, Chocolate = 1 }, unlockLevel = 4, rarity = "Uncommon" },
	{ id = "HotChocolate", displayName = "Hot Chocolate", category = "Drink", price = 8, steps = { "SelectCup", "AddChocolate", "AddMilk", "AddTopping" }, station = "Coffee", ingredients = { Milk = 1, Chocolate = 1 }, unlockLevel = 4, rarity = "Uncommon" },

	{ id = "ClassicAffogato", displayName = "Classic Vanilla Affogato", category = "Affogato", price = 10, steps = { "SelectVanilla", "ScoopGelato", "PullEspresso", "PourEspresso" }, station = "Affogato", ingredients = { VanillaGelato = 1, CoffeeBeans = 1 }, rarity = "Uncommon" },
	{ id = "ChocolateAffogato", displayName = "Chocolate Mocha Affogato", category = "Affogato", price = 12, steps = { "SelectChocolate", "ScoopGelato", "PullEspresso", "PourEspresso", "AddChocolate" }, station = "Affogato", ingredients = { ChocolateGelato = 1, CoffeeBeans = 1, Chocolate = 1 }, unlockLevel = 5, rarity = "Rare" },
	{ id = "BerryAffogato", displayName = "Berry Affogato", category = "Affogato", price = 14, steps = { "SelectVanilla", "ScoopGelato", "AddFruit", "PullEspresso", "PourEspresso" }, station = "Affogato", ingredients = { VanillaGelato = 1, Fruit = 1, CoffeeBeans = 1 }, unlockLevel = 9, rarity = "Epic" },

	{ id = "Cookie", displayName = "Chocolate Chip Cookie", category = "Bakery", price = 4, steps = { "SelectCookieDough", "PortionDough", "Bake" }, station = "Bakery", ingredients = { CookieDough = 1 }, rarity = "Common" },
	{ id = "Croissant", displayName = "Butter Croissant", category = "Bakery", price = 5, steps = { "SelectPastryDough", "ShapeDough", "Bake" }, station = "Bakery", ingredients = { PastryDough = 1 }, rarity = "Common" },
	{ id = "Muffin", displayName = "Blueberry Muffin", category = "Bakery", price = 5, steps = { "SelectMuffinBatter", "PortionBatter", "Bake" }, station = "Bakery", ingredients = { MuffinBatter = 1 }, unlockLevel = 2, rarity = "Common" },
	{ id = "CakeSlice", displayName = "Strawberry Cake Slice", category = "Bakery", price = 9, steps = { "MixBatter", "Bake", "PipeFrosting", "AddFruit" }, station = "Cake", ingredients = { CakeBatter = 1, Fruit = 1 }, unlockLevel = 10, rarity = "Rare" },
	{ id = "DecoratedCookie", displayName = "Iced Heart Cookie", category = "Bakery", price = 7, steps = { "SelectCookieDough", "PortionDough", "Bake", "DecorateCookie" }, station = "Cake", ingredients = { CookieDough = 1, Syrup = 1 }, unlockLevel = 10, rarity = "Rare" },

	{ id = "MatchaLatte", displayName = "Strawberry Matcha", category = "Tea", price = 10, steps = { "ScoopTea", "WhiskTea", "AddMilk", "AddFruit" }, station = "Tea", ingredients = { TeaLeaves = 1, Milk = 1, Fruit = 1 }, unlockLevel = 5, rarity = "Rare" },
	{ id = "HoneyTea", displayName = "Honey Blossom Tea", category = "Tea", price = 8, steps = { "ScoopTea", "SteepTea", "AddSyrup" }, station = "Tea", ingredients = { TeaLeaves = 1, Syrup = 1 }, unlockLevel = 4, rarity = "Uncommon" },
	{ id = "MilkTea", displayName = "Classic Milk Tea", category = "Tea", price = 9, steps = { "ScoopTea", "SteepTea", "AddMilk" }, station = "Tea", ingredients = { TeaLeaves = 1, Milk = 1 }, unlockLevel = 4, rarity = "Uncommon" },

	{ id = "BrownSugarBoba", displayName = "Brown Sugar Boba", category = "Boba", price = 11, steps = { "CookBoba", "AddBoba", "AddMilk", "AddSyrup" }, station = "Boba", ingredients = { BobaPearls = 1, Milk = 1, Syrup = 1 }, unlockLevel = 6, rarity = "Rare" },
	{ id = "StrawberryBoba", displayName = "Strawberry Boba", category = "Boba", price = 12, steps = { "CookBoba", "AddBoba", "AddMilk", "AddFruit" }, station = "Boba", ingredients = { BobaPearls = 1, Milk = 1, Fruit = 1 }, unlockLevel = 7, rarity = "Rare" },

	{ id = "BerrySmoothie", displayName = "Berry Cloud Smoothie", category = "Smoothie", price = 11, steps = { "AddFruit", "AddIce", "Blend", "AddTopping" }, station = "Smoothie", ingredients = { Fruit = 2, Milk = 1 }, unlockLevel = 8, rarity = "Rare" },
	{ id = "MatchaSmoothie", displayName = "Matcha Cream Smoothie", category = "Smoothie", price = 12, steps = { "ScoopTea", "AddIce", "AddMilk", "Blend" }, station = "Smoothie", ingredients = { TeaLeaves = 1, Milk = 1 }, unlockLevel = 9, rarity = "Epic" },

	{ id = "Waffle", displayName = "Strawberry Waffle", category = "Meal", price = 13, steps = { "PourBatter", "CookWaffle", "AddFruit", "AddTopping" }, station = "Waffle", ingredients = { WaffleBatter = 1, Fruit = 1 }, unlockLevel = 12, rarity = "Rare" },
	{ id = "Pancakes", displayName = "Fluffy Café Pancakes", category = "Meal", price = 13, steps = { "PourBatter", "FlipPancake", "StackPancakes", "AddSyrup" }, station = "Pancake", ingredients = { PancakeBatter = 1, Syrup = 1 }, unlockLevel = 14, rarity = "Rare" },
	{ id = "CafeSandwich", displayName = "Caprese Café Sandwich", category = "Meal", price = 14, steps = { "SliceBread", "AddCheese", "AddFruit", "ToastSandwich" }, station = "Sandwich", ingredients = { Bread = 1, Cheese = 1, Fruit = 1 }, unlockLevel = 16, rarity = "Epic" },

	{ id = "PumpkinLatte", displayName = "Pumpkin Spice Latte", category = "Seasonal", price = 12, steps = { "SelectCup", "PullEspresso", "AddMilk", "AddSyrup", "AddTopping" }, station = "Seasonal", ingredients = { CoffeeBeans = 1, Milk = 1, Syrup = 1 }, unlockLevel = 18, rarity = "Seasonal", season = "Autumn" },
	{ id = "PeppermintMocha", displayName = "Peppermint Mocha", category = "Seasonal", price = 13, steps = { "SelectCup", "PullEspresso", "AddChocolate", "AddMilk", "AddTopping" }, station = "Seasonal", ingredients = { CoffeeBeans = 1, Milk = 1, Chocolate = 1 }, unlockLevel = 18, rarity = "Seasonal", season = "Winter" },
	{ id = "BlossomLatte", displayName = "Cherry Blossom Latte", category = "Seasonal", price = 13, steps = { "SelectCup", "PullEspresso", "AddMilk", "AddFruit", "LatteArt" }, station = "Seasonal", ingredients = { CoffeeBeans = 1, Milk = 1, Fruit = 1 }, unlockLevel = 18, rarity = "Seasonal", season = "Spring" },
	{ id = "GoldenAffogato", displayName = "Golden Affogato", category = "Seasonal", price = 30, steps = { "SelectVanilla", "ScoopGelato", "PullEspresso", "PourEspresso", "AddTopping" }, station = "Seasonal", ingredients = { VanillaGelato = 1, CoffeeBeans = 1, Syrup = 1 }, unlockLevel = 25, rarity = "Secret", secret = true },
}

local byId: { [string]: Recipe } = {}
for _, recipe in list do
	byId[recipe.id] = table.freeze(recipe)
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
})
