--!strict

local Codes = require(game.ReplicatedStorage.Affogato.Codes)
local Economy = require(game.ReplicatedStorage.Affogato.Economy)

local CodeService = {}
CodeService.Changed = Instance.new("BindableEvent")

local profiles

local function normalize(raw: any): string
	local text = tostring(raw or "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return string.upper(text)
end

function CodeService.Redeem(player: Player, rawCode: any): (boolean, string)
	local profile = profiles.Get(player)
	if not profile then
		return false, "Your café profile is still loading."
	end

	local code = normalize(rawCode)
	if code == "" then
		return false, "Enter a code first."
	end

	local reward = Codes[code]
	if not reward or reward.enabled == false then
		return false, "That code is not valid."
	end
	if reward.expiresAt and os.time() >= reward.expiresAt then
		return false, "That code has expired."
	end

	profile.redeemedCodes = profile.redeemedCodes or {}
	if profile.redeemedCodes[code] then
		return false, "You already redeemed that code."
	end

	-- Mark before granting so duplicate rapid requests can't double-grant.
	profile.redeemedCodes[code] = true

	local summary = {}

	if reward.cash and reward.cash > 0 then
		local amount = math.floor(reward.cash)
		profile.cash += amount
		profile.lifetimeCash = (profile.lifetimeCash or 0) + amount
		table.insert(summary, `$${amount}`)
	end

	if reward.xp and reward.xp > 0 then
		local amount = math.floor(reward.xp)
		profile.xp += amount
		table.insert(summary, `{amount} XP`)
	end

	if reward.tipJar and reward.tipJar > 0 and profile.features then
		local amount = math.floor(reward.tipJar)
		profile.features.tipJar = (profile.features.tipJar or 0) + amount
		table.insert(summary, `$${amount} tips`)
	end

	if reward.earningsBoostSeconds and reward.earningsBoostSeconds > 0 then
		profile.earningsBoostEndsAt =
			math.max(profile.earningsBoostEndsAt or 0, os.time())
			+ math.floor(reward.earningsBoostSeconds)
		table.insert(summary, "2× earnings boost")
	end

	if type(reward.ingredients) == "table" then
		local ingredientCount = 0
		for ingredientId, amount in reward.ingredients do
			if Economy.Ingredients[ingredientId] and type(amount) == "number" and amount > 0 then
				profile.inventory[ingredientId] = (profile.inventory[ingredientId] or 0) + math.floor(amount)
				ingredientCount += math.floor(amount)
			end
		end
		if ingredientCount > 0 then
			table.insert(summary, `{ingredientCount} ingredients`)
		end
	end

	if reward.sticker and profile.features then
		profile.features.stickers = profile.features.stickers or {}
		profile.features.stickers[tostring(reward.sticker)] = true
		table.insert(summary, `${reward.sticker} sticker`)
	end

	CodeService.Changed:Fire(player)
	return true, `Code redeemed! {table.concat(summary, " • ")} ✨`
end

function CodeService.Start(profileService)
	profiles = profileService
end

return CodeService
