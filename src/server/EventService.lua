--!strict

local Meta = require(game.ReplicatedStorage.Affogato.Meta)

local EventService = { Current = nil :: any }
EventService.Changed = Instance.new("BindableEvent")

local lastEventId: string? = nil

local function clearWorldAttributes()
	workspace:SetAttribute("AffogatoEventId", nil)
	workspace:SetAttribute("AffogatoEventName", nil)
	workspace:SetAttribute("AffogatoGoldenCoffee", false)
end

function EventService.GetModifier(name: string): number
	local current = EventService.Current
	if not current or current.endsAt <= os.time() then return 1 end
	local value = current.data[name]
	return type(value) == "number" and value or 1
end

function EventService.GetData(name: string): any
	local current = EventService.Current
	if not current or current.endsAt <= os.time() then return nil end
	return current.data[name]
end

function EventService.StartEvent(eventId: string?)
	if EventService.Current then return end

	local ids = {}
	for id in Meta.Events do
		if id ~= lastEventId then table.insert(ids, id) end
	end
	if #ids == 0 then
		for id in Meta.Events do table.insert(ids, id) end
	end

	eventId = eventId or ids[math.random(1, #ids)]
	local data = Meta.Events[eventId]
	if not data then return end

	lastEventId = eventId
	EventService.Current = {
		id = eventId,
		name = data.name,
		description = data.description,
		icon = data.icon or "✨",
		color = data.color or "Pink",
		endsAt = os.time() + data.duration,
		data = data,
	}

	workspace:SetAttribute("AffogatoEventId", eventId)
	workspace:SetAttribute("AffogatoEventName", data.name)
	workspace:SetAttribute("AffogatoGoldenCoffee", eventId == "GoldenCoffee")

	EventService.Changed:Fire(EventService.Current)

	task.delay(data.duration, function()
		if EventService.Current and EventService.Current.id == eventId then
			EventService.Current = nil
			clearWorldAttributes()
			EventService.Changed:Fire(nil)
		end
	end)
end

function EventService.Start()
	clearWorldAttributes()
	task.spawn(function()
		task.wait(30)
		while true do
			if not EventService.Current then
				EventService.StartEvent()
			end

			while EventService.Current do
				task.wait(5)
			end

			-- Small breather, then another event. Sessions should feel alive,
			-- not like players are waiting five minutes for something to happen.
			task.wait(math.random(45, 85))
		end
	end)
end

return EventService
