--!strict

local Recipes = require(game.ReplicatedStorage.Affogato.Recipes)

local PreparationService = {}
local eventService: any = nil

type Session = {
	recipeId: string,
	step: number,
	qualities: { number },
	startedAt: number,
	ingredientQuality: number,
}

local sessions: { [Player]: Session } = {}
local prepared: { [Player]: { any } } = {}
local lastAction: { [Player]: number } = {}
local economyService
local profileService

local function trayCapacity(player: Player): number
	local profile = profileService.Get(player)
	local carryLevel = profile and (profile.playerUpgrades.Carry or 0) or 0
	-- A serving tray should handle a full small table from the beginning.
	return 4 + carryLevel
end

function PreparationService.GetPrepared(player: Player)
	prepared[player] = prepared[player] or {}
	return prepared[player]
end

function PreparationService.GetCapacity(player: Player): number
	return trayCapacity(player)
end

function PreparationService.StartRecipe(player: Player, recipeId: string, station: string): (boolean, any)
	local recipe = Recipes.ById[recipeId]
	if not recipe or recipe.station ~= station then return false, "That recipe is not available here." end
	if sessions[player] then return false, "Finish your current item first." end

	local profile = profileService.Get(player)
	if profile and profile.level < (recipe.unlockLevel or 1) then
		return false, `Reach level {recipe.unlockLevel} to unlock {recipe.displayName}.`
	end

	local capacity = trayCapacity(player)
	if #PreparationService.GetPrepared(player) >= capacity then
		return false, `Your tray is full ({capacity} items).`
	end

	local consumed, message, ingredientQuality = economyService.ConsumeRecipe(player, recipeId)
	if not consumed then return false, message end

	sessions[player] = {
		recipeId = recipeId,
		step = 1,
		qualities = {},
		startedAt = os.clock(),
		ingredientQuality = ingredientQuality,
	}

	return true, {
		recipeId = recipeId,
		displayName = recipe.displayName,
		step = recipe.steps[1],
		stepNumber = 1,
		totalSteps = #recipe.steps,
	}
end

function PreparationService.CompleteStep(player: Player, reportedQuality: number): (boolean, any)
	local session = sessions[player]
	if not session then return false, "Start a recipe at a station." end

	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.08 then return false, "One moment…" end
	lastAction[player] = now

	local recipe = Recipes.ById[session.recipeId]
	local quality = math.clamp(tonumber(reportedQuality) or 0, 0, 1)

	if recipe.steps[session.step] == "Bake" then
		local profile = profileService.Get(player)
		local ovenTier = profile and profile.equipment.Oven or 1
		local oven = require(game.ReplicatedStorage.Affogato.Economy).GetEquipmentTier("Oven", ovenTier)
		if now - session.startedAt < 1.25 / oven.speed then
			return false, "Give it just another moment — it is almost golden."
		end
	end

	table.insert(session.qualities, quality)
	session.step += 1

	if session.step <= #recipe.steps then
		return true, {
			recipeId = recipe.id,
			displayName = recipe.displayName,
			step = recipe.steps[session.step],
			stepNumber = session.step,
			totalSteps = #recipe.steps,
		}
	end

	local total = 0
	for _, score in session.qualities do total += score end
	local interactionQuality = total / #session.qualities
	local profile = profileService.Get(player)
	local bonus = 0

	if recipe.station == "Coffee" or recipe.station == "Affogato" then
		local tier = profile and profile.equipment.EspressoMachine or 1
		bonus = require(game.ReplicatedStorage.Affogato.Economy).GetEquipmentTier("EspressoMachine", tier).quality or 0
	end

	local eventBonus = eventService and eventService.GetModifier("qualityBonus") or 1
	if eventBonus == 1 then eventBonus = 0 end
	local finalQuality = math.clamp(
		interactionQuality * 0.6
			+ session.ingredientQuality * 0.4
			+ bonus
			+ eventBonus,
		0,
		1
	)
	local inventory = PreparationService.GetPrepared(player)
	table.insert(inventory, { recipeId = recipe.id, quality = finalQuality })
	sessions[player] = nil

	return true, {
		completed = true,
		recipeId = recipe.id,
		displayName = recipe.displayName,
		quality = finalQuality,
	}
end

function PreparationService.Cancel(player: Player)
	local session = sessions[player]
	if session then economyService.RefundRecipe(player, session.recipeId) end
	sessions[player] = nil
end

function PreparationService.Cleanup(player: Player)
	PreparationService.Cancel(player)
	prepared[player] = nil
	lastAction[player] = nil
end

function PreparationService.AddPrepared(player: Player, recipeId: string, quality: number): boolean
	local inventory = PreparationService.GetPrepared(player)
	if #inventory >= trayCapacity(player) then return false end
	table.insert(inventory, {
		recipeId = recipeId,
		quality = math.clamp(quality, 0, 1),
	})
	return true
end

function PreparationService.Start(economy, profiles, events)
	eventService = events
	economyService = economy
	profileService = profiles
end

return PreparationService
