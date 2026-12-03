--!strict
-- The server creates Remotes. Do not Instance.new a remote from the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
if not remotesFolder:IsA("Folder") then
	error("Remotes must be a Folder created by the server")
end
