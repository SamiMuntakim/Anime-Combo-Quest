--!strict
-- The team being edited. Taps show at once; the server is told right after, and
-- if it says no the team goes back to what is really saved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Net = require("../../App/Net")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

export type Draft = {
	index: number,
	name: string,
	slots: { string }, -- always four; "" is empty
	load: () -> (), -- reads the saved team, unless taps are still on their way
	save: () -> (),
	settle: () -> (), -- yields until the server has it
	place: (slot: number, unitId: string) -> (),
	swap: (a: number, b: number) -> (),
	count: () -> number,
}

local Draft = {}

-- `onChange` runs whenever the slots or the name may look different.
function Draft.new(onChange: () -> ()): Draft
	local saving, dirty = false, false
	local draft: Draft

	local function read()
		local limit = Teams.limit(Store.session.passes)
		local active = Store.profile.teams.active
		local preset = Teams.active(Store.profile, Store.session.passes)
		draft.index = if active <= limit then active else 1
		draft.name = preset.name
		draft.slots = table.clone(preset.slots)
	end

	draft = {
		index = 1,
		name = "",
		slots = { "", "", "", "" },
		load = function()
			if not saving then
				read()
				onChange()
			end
		end,
		save = function()
			onChange()
			dirty = true
			if saving then
				return -- the loop below sends the newest version
			end
			saving = true
			task.spawn(function()
				local failed: string? = nil
				while dirty and not failed do
					dirty = false
					local result = Net.request("Teams.setPreset", {
						index = draft.index,
						name = draft.name,
						slots = table.clone(draft.slots),
					})
					failed = if result.ok then nil else result.err or "INTERNAL"
				end
				saving, dirty = false, false
				if failed then
					Kit.toast(Text.error(failed), "bad")
					read()
					onChange()
				end
			end)
		end,
		settle = function()
			while saving do
				task.wait()
			end
		end,
		place = function(slot, unitId)
			local from = table.find(draft.slots, unitId)
			if from then
				draft.slots[from] = draft.slots[slot]
			end
			draft.slots[slot] = unitId
			draft.save()
		end,
		swap = function(a, b)
			draft.slots[a], draft.slots[b] = draft.slots[b], draft.slots[a]
			draft.save()
		end,
		count = function()
			local total = 0
			for _, unitId in draft.slots do
				total += if unitId ~= "" then 1 else 0
			end
			return total
		end,
	}
	read()
	return draft
end

return Draft
