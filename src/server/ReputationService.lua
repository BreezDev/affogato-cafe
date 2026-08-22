--!strict

local Meta = require(game.ReplicatedStorage.Affogato.Meta)

local ReputationService = {}
local profiles
local buildService

function ReputationService.RecordOrder(player: Player, metrics)
	local profile = profiles.Get(player)
	if not profile then return end

	local ambience = math.clamp(buildService.GetAmbience(player) / 250, 0, 1)
	local score = math.clamp(
		metrics.accuracy * 0.35
			+ metrics.speed * 0.25
			+ metrics.quality * 0.30
			+ ambience * 0.10,
		0,
		1
	)

	profile.reputationSamples += 1

	-- Bayesian-style smoothing: early orders matter, but two perfect orders
	-- cannot instantly create a 4-star/viral café.
	local alpha = 1 / math.min(profile.reputationSamples + 12, 50)
	local target = 1 + score * 4
	profile.reputation = math.clamp(
		profile.reputation * (1 - alpha) + target * alpha,
		1,
		5
	)

	if metrics.customerType == "Food Critic"
		and score >= 0.93
		and profile.completedOrders >= 100
	then
		profile.reputation = math.min(5, profile.reputation + 0.04)
	end

	profile.lastServiceScore = score
	return score
end

function ReputationService.GetFame(profileOrRating: any): string
	local rating: number
	local orders: number

	if type(profileOrRating) == "table" then
		rating = tonumber(profileOrRating.reputation) or 1
		orders = math.max(0, math.floor(tonumber(profileOrRating.completedOrders) or 0))
	else
		rating = tonumber(profileOrRating) or 1
		orders = 0
	end

	local title = Meta.FameTiers[1].name
	for _, tier in Meta.FameTiers do
		if orders >= tier.orders and rating >= tier.rating then
			title = tier.name
		end
	end

	if orders >= 10000 and rating >= 4.88 then
		local empireRank = math.max(1, math.floor(orders / 10000))
		return `World-Famous Empire ★{empireRank}`
	end

	return title
end

function ReputationService.Start(profileService, builds)
	profiles, buildService = profileService, builds
end

return ReputationService
