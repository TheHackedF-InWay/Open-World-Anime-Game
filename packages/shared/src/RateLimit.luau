--!strict
-- One bucket. The server keeps a separate window per player per remote.
-- allow() uses the timestamp the server passes in. A denied call does not add a hit.

local RateLimit = {}

export type Window = {
	limit: number,
	windowSeconds: number,
	hits: { number },
}

local function isPositiveInteger(value: number): boolean
	return type(value) == "number" and value == value and value >= 1 and value % 1 == 0
end

local function isPositive(value: number): boolean
	return type(value) == "number" and value == value and value > 0
end

function RateLimit.new(limit: number, windowSeconds: number): Window
	if not isPositiveInteger(limit) then
		error("limit must be a positive integer", 2)
	end
	if not isPositive(windowSeconds) then
		error("windowSeconds must be positive", 2)
	end
	return {
		limit = limit,
		windowSeconds = windowSeconds,
		hits = {},
	}
end

function RateLimit.allow(window: Window, now: number): boolean
	if type(now) ~= "number" or now ~= now then
		error("now must be a number", 2)
	end
	local cutoff = now - window.windowSeconds
	local kept: { number } = {}
	for _, hitAt in window.hits do
		if hitAt > cutoff then
			table.insert(kept, hitAt)
		end
	end
	window.hits = kept
	if #kept >= window.limit then
		return false
	end
	table.insert(kept, now)
	return true
end

return RateLimit
