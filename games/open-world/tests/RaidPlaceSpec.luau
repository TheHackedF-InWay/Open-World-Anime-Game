--!strict
local RaidPlace = require("../places/raid-arena/src/ReplicatedStorage/RaidPlace")

return {
	{
		name = "raid arena id is stable",
		run = function()
			assert(type(RaidPlace.id) == "string", "raid id must be a string")
			assert(RaidPlace.id == "raid-arena", "raid id changed")
		end,
	},
}
