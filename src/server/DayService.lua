--!strict

local DayService = {
	Day = 1,
	TimeLeft = 180,
	Changed = Instance.new("BindableEvent"),
}

local PERIODS = {
	{ name = "Morning", seconds = 180, spawnInterval = 10, preferences = { "Espresso", "Latte", "Croissant", "Muffin" } },
	{ name = "Afternoon", seconds = 180, spawnInterval = 9, preferences = { "IcedLatte", "Latte", "Cookie", "ClassicAffogato" } },
	{ name = "Evening", seconds = 180, spawnInterval = 11, preferences = { "Latte", "ClassicAffogato", "ChocolateAffogato", "Croissant" } },
	{ name = "Night", seconds = 150, spawnInterval = 13, preferences = { "Espresso", "HotChocolate", "Cookie", "CakeSlice" } },
}

local periodIndex = 1

function DayService.GetPeriod()
	return PERIODS[periodIndex]
end

function DayService.Start()
	task.spawn(function()
		while true do
			DayService.TimeLeft = PERIODS[periodIndex].seconds
			while DayService.TimeLeft > 0 do
				task.wait(1)
				DayService.TimeLeft -= 1
				if DayService.TimeLeft % 10 == 0 then
					DayService.Changed:Fire()
				end
			end

			periodIndex += 1
			if periodIndex > #PERIODS then
				periodIndex = 1
				DayService.Day += 1
			end
			DayService.Changed:Fire()
		end
	end)
end

return DayService
