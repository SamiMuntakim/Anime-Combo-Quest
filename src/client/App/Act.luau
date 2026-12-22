--!strict
-- What nearly every button does: ask the server, show that it is working, and
-- say plainly what went wrong if it didn't.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Net = require("./Net")
local Store = require("./Store")
local Text = require("./Text")

local Types = require(ReplicatedStorage.Shared.Meta.Types)

local Act = {}

export type Options = {
	good: string?, -- toast after it worked
	quiet: boolean?, -- no error toast; the caller explains
}

-- Yields for the result. `button` shows it is busy meanwhile and ignores taps.
function Act.run(button: Kit.Button?, name: string, args: { [string]: any }?, options: Options?): Types.Result
	local opts: Options = options or {}
	if button then
		button:setBusy(true)
	end
	local result = Net.request(name, args)
	-- The screen may have closed while waiting.
	if button and button.root.Parent then
		button:setBusy(false)
	end
	if not result.ok then
		if not opts.quiet then
			Kit.toast(Text.error(result.err), "bad")
		end
	elseif opts.good then
		Kit.Sound.confirm()
		Kit.toast(opts.good, "good")
	end
	return result
end

-- A line for the reward popup when something had to go to the inbox instead.
function Act.waiting(granted: any): string?
	if (granted.toInbox or 0) > 0 then
		return "Your bag is full, so some gear is waiting in your inbox."
	elseif (granted.petsToInbox or 0) > 0 then
		return "Your pet home is full, so a pet is waiting in your inbox."
	end
	return nil
end

-- The same for anything that hands out rewards: shows them in a popup. Works
-- with every action whose data has `granted` (a Ledger.Granted).
function Act.claim(button: Kit.Button?, name: string, args: { [string]: any }?, title: string?): Types.Result
	local result = Act.run(button, name, args)
	if result.ok and result.data.granted then
		local granted = result.data.granted
		Kit.rewards(Kit.grantedEntries(granted, Store.profile.gear), {
			title = title,
			note = Act.waiting(granted),
		})
	end
	return result
end

return Act
