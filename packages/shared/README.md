# packages/shared

Pure Luau used by every game. Games mount this folder at `ReplicatedStorage.Packages.Shared` from their Rojo project (`$path` to `packages/shared/src`).

`RateLimit` is the remote throttle. One window is one bucket: build one window per player per remote, and call `allow` with the server's `os.clock()`. Files under `src` that tests require must not use Roblox services. `init.luau` is the Roblox entry and is not loaded by Lune.
