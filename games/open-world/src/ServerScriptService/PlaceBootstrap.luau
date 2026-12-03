--!strict
-- Server-only startup. The client cannot create remotes or apply outcomes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Shared"))
local RemoteNames = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RemoteNames"))
local RateLimit = Shared.RateLimit

local DEFAULT_LIMIT = 5
local DEFAULT_WINDOW_SECONDS = 1

local buckets: { [Player]: { [string]: any } } = {}

local function windowFor(player: Player, remoteName: string): any
	local byRemote = buckets[player]
	if byRemote == nil then
		byRemote = {}
		buckets[player] = byRemote
	end
	local window = byRemote[remoteName]
	if window == nil then
		window = RateLimit.new(DEFAULT_LIMIT, DEFAULT_WINDOW_SECONDS)
		byRemote[remoteName] = window
	end
	return window
end

local function readPlaceId(): string
	local marker = ReplicatedStorage:FindFirstChild("RaidPlace")
	if marker == nil then
		return "overworld"
	end
	if not marker:IsA("ModuleScript") then
		error("RaidPlace must be a ModuleScript")
	end
	local raid = require(marker)
	local placeId = raid.id
	if type(placeId) ~= "string" or placeId == "" then
		error("RaidPlace.id must be a non-empty string")
	end
	return placeId
end

local function start()
	local placeId = readPlaceId()

	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing ~= nil then
		existing:Destroy()
	end

	local remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder:SetAttribute("PlaceId", placeId)

	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
	end)

	local names = RemoteNames :: { string }
	local seen: { [string]: boolean } = {}
	for _, remoteName in names do
		if type(remoteName) ~= "string" or remoteName == "" then
			error("remote name must be a non-empty string")
		end
		if seen[remoteName] then
			error("duplicate remote " .. remoteName)
		end
		seen[remoteName] = true

		local remote = Instance.new("RemoteEvent")
		remote.Name = remoteName
		remote.Parent = remotesFolder
		remote.OnServerEvent:Connect(function(player: Player)
			if typeof(player) ~= "Instance" or not player:IsA("Player") then
				return
			end
			local window = windowFor(player, remoteName)
			if not RateLimit.allow(window, os.clock()) then
				return
			end
			-- Gameplay arrives with a spec. Nothing here trusts a client payload.
		end)
	end

	remotesFolder.Parent = ReplicatedStorage
end

return {
	start = start,
}
