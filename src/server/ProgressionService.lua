--!strict

local Meta = require(game.ReplicatedStorage.Affogato.Meta)

local ProgressionService = {}
ProgressionService.Changed = Instance.new("BindableEvent")
local profiles

local function utcDay(): number
	return math.floor(os.time() / 86400)
end

local function newChallenges(day: number)
	local first = day % #Meta.Challenges + 1
	local second = first % #Meta.Challenges + 1
	local result = {}
	for _, index in { first, second } do
		local challenge = Meta.Challenges[index]
		table.insert(result, { id = challenge.id, progress = 0, target = challenge.target, claimed = false })
	end
	return result
end

function ProgressionService.OnLoad(player: Player): string?
	local profile = profiles.Get(player)
	if not profile then return nil end
	local today = utcDay()

	if profile.challengeDay ~= today then
		profile.challengeDay = today
		profile.dailyChallenges = newChallenges(today)
	end
	if profile.lastDailyClaimDay == today then return nil end
	return "Your Daily Reward is ready to claim in the phone!"
end

function ProgressionService.ClaimDaily(player: Player): (boolean, string)
	local profile = profiles.Get(player)
	if not profile then return false, "Profile unavailable." end
	local today = utcDay()
	if profile.lastDailyClaimDay == today then return false, "Today's reward was already claimed." end
	local gap = today - (profile.lastDailyClaimDay or 0)
	profile.loginStreak = gap <= 2 and math.min((profile.loginStreak or 0) + 1, 7) or 1
	profile.lastLoginDay = today
	profile.lastDailyClaimDay = today
	local cashReward = 50 + profile.loginStreak * 25
	profile.cash += cashReward
	ProgressionService.Changed:Fire(player)
	return true, `Daily reward claimed: ${cashReward} (Day {profile.loginStreak})!`
end

function ProgressionService.Record(player: Player, kind: string, amount: number)
	local profile = profiles.Get(player)
	if not profile then return end
	for _, progress in profile.dailyChallenges do
		if not progress.claimed and progress.id == kind then
			progress.progress = math.min(progress.target, progress.progress + amount)
		end
	end
	ProgressionService.Changed:Fire(player)
end

function ProgressionService.Claim(player: Player, challengeId: string): (boolean, string)
	local profile = profiles.Get(player)
	if not profile then return false, "Profile unavailable." end

	for _, progress in profile.dailyChallenges do
		if progress.id == challengeId then
			if progress.claimed then return false, "Already claimed." end
			if progress.progress < progress.target then return false, "Challenge is not complete." end

			for _, challenge in Meta.Challenges do
				if challenge.id == challengeId then
					progress.claimed = true
					profile.cash += challenge.rewardCash
					profile.xp += challenge.rewardXP
					profiles.RecalculateLevel(player)
					ProgressionService.Changed:Fire(player)
					return true, `Challenge claimed: +${challenge.rewardCash}, +{challenge.rewardXP} XP!`
				end
			end
		end
	end

	return false, "Challenge not found."
end

function ProgressionService.Start(profileService)
	profiles = profileService
end

return ProgressionService
