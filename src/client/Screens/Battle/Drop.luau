--!strict
-- Gear that just dropped and is better than what the team wears: the results offer to put
-- it on right there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Results = require("./Results")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Units = require(ReplicatedStorage.Shared.Data.Units)

export type Drop = { uid: string, unitId: string, before: number, after: number } -- the unit's power

local Drop = {}

-- In a slot that isn't empty it must raise the power by this much: less isn't worth a
-- tap, and a unique item's effect doesn't show in the power number.
local LEAST = 0.02

-- The piece among `uids` that helps somebody on the team most; nil if none does.
function Drop.best(p: Types.Profile, slots: { string }, uids: { string }): Drop?
	if not Ftue.unlocked(p, "GEAR") then
		return nil
	end
	local pick: Drop?, most = nil, 0
	for _, unitId in slots do
		local unit = p.roster[unitId]
		if not unit then
			continue
		end
		local before = Snapshot.unitPower(p, unitId)
		for _, uid in uids do
			local piece = p.gear[uid] -- not there if it waits in the inbox
			if not piece then
				continue
			end
			local weapon = GearData.byId[piece.defId].slot == "WEAPON"
			local worn = if weapon then unit.weapon else unit.charm
			local after = Snapshot.unitPower(p, unitId, if weapon then { weapon = uid } else { charm = uid })
			local gain = after - before
			if gain > most and (not worn or gain >= before * LEAST) then
				pick, most = { uid = uid, unitId = unitId, before = before, after = after }, gain
			end
		end
	end
	return pick
end

-- `granted` is what the battle paid (a Ledger.Granted), nil if nothing.
function Drop.offer(page: Results.Results, slots: { string }, granted: any)
	local drop = Drop.best(Store.profile, slots, if granted then granted.gear or {} else {})
	if not drop then
		return
	end
	local defId = Store.profile.gear[drop.uid].defId
	local who = Units.byId[drop.unitId].name
	local offered: Results.Offered
	offered = page.offer({
		icon = Kit.gearIcon(defId),
		title = `BETTER GEAR FOR {string.upper(who)}!`,
		text = `{GearData.byId[defId].name}: Power {Text.number(drop.before)} > {Text.number(drop.after)}`,
		button = "EQUIP",
	}, function(button)
		if Act.run(button, "Gear.equip", { unitId = drop.unitId, uid = drop.uid }).ok then
			Kit.Sound.confirm()
			offered.done("EQUIPPED!", `{who} now has {Text.number(drop.after)} Power`)
		end
	end)
end

return Drop
