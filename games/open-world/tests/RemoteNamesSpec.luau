--!strict
local RemoteNames = require("../src/ReplicatedStorage/Shared/RemoteNames")

local function isPascalCase(name: string): boolean
	if string.match(name, "^%u") == nil then
		return false
	end
	if string.match(name, "[^%w]") ~= nil then
		return false
	end
	if string.find(name, "_", 1, true) ~= nil then
		return false
	end
	return true
end

return {
	{
		name = "remote names are unique PascalCase strings",
		run = function()
			assert(type(RemoteNames) == "table", "RemoteNames must be a list")
			local seen: { [string]: boolean } = {}
			for index, name in RemoteNames do
				assert(type(index) == "number", "RemoteNames must be an array")
				assert(type(name) == "string", "remote name must be a string")
				assert(isPascalCase(name), "remote name must be PascalCase: " .. name)
				assert(seen[name] ~= true, "duplicate remote name " .. name)
				seen[name] = true
			end
		end,
	},
}
