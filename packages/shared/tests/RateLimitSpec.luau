--!strict
local RateLimit = require("../src/RateLimit")

local function rejects(call: () -> ())
	local ok = pcall(call)
	assert(ok == false, "expected an error")
end

return {
	{
		name = "allows calls under the limit and denies the next",
		run = function()
			local window = RateLimit.new(2, 10)
			assert(RateLimit.allow(window, 0) == true, "first call allowed")
			assert(RateLimit.allow(window, 1) == true, "second call allowed")
			assert(RateLimit.allow(window, 2) == false, "third call denied")
			assert(#window.hits == 2, "a denied call must not record a hit")
		end,
	},
	{
		name = "a denied call does not stick after the window expires",
		run = function()
			local window = RateLimit.new(1, 10)
			assert(RateLimit.allow(window, 0) == true, "first call allowed")
			assert(RateLimit.allow(window, 1) == false, "second call denied")
			assert(RateLimit.allow(window, 10) == true, "call allowed after the hit expires")
		end,
	},
	{
		name = "windows do not share hits",
		run = function()
			local first = RateLimit.new(1, 10)
			local second = RateLimit.new(1, 10)
			assert(RateLimit.allow(first, 1) == true, "first window allowed")
			assert(RateLimit.allow(second, 1) == true, "second window allowed")
			assert(RateLimit.allow(first, 2) == false, "first window denied")
		end,
	},
	{
		name = "rejects a bad limit or window",
		run = function()
			rejects(function()
				RateLimit.new(0, 1)
			end)
			rejects(function()
				RateLimit.new(-1, 1)
			end)
			rejects(function()
				RateLimit.new(1.5, 1)
			end)
			rejects(function()
				RateLimit.new(1, 0)
			end)
			rejects(function()
				RateLimit.new(1, -5)
			end)
		end,
	},
}
