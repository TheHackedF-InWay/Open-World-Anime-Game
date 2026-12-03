--!strict
local RaidPlace = require("../places/raid-example/src/ReplicatedStorage/RaidPlace")

return {
	{
		name = "example raid id is stable",
		run = function()
			assert(type(RaidPlace.id) == "string", "raid id must be a string")
			assert(RaidPlace.id == "raid-example", "raid id changed")
		end,
	},
}
