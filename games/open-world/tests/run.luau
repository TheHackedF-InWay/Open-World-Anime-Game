--!strict
local run = require("../../../scripts/test-harness")

run({
	require("./RemoteNamesSpec"),
	require("./RaidPlaceSpec"),
})
