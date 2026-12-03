--!strict
local process = require("@lune/process")

export type Case = {
	name: string,
	run: () -> (),
}

local function run(groups: { { Case } })
	local passed = 0
	local failed = 0
	for _, group in groups do
		for _, test in group do
			local ok, err = pcall(test.run)
			if ok then
				passed = passed + 1
				print("PASS " .. test.name)
			else
				failed = failed + 1
				print("FAIL " .. test.name)
				print(tostring(err))
			end
		end
	end
	print(string.format("%d passed, %d failed", passed, failed))
	if passed + failed == 0 then
		print("no tests ran")
		process.exit(1)
	end
	if failed > 0 then
		process.exit(1)
	end
end

return run
