--!strict
-- Help for the first battles: an arrow at the thing to tap, and one short tip.
-- Neither blocks anything.

local Kit = require("../../UI")
local Rig = require("./Rig")
local Worlds = require("../../Battle/Worlds")

local BattleSim = require(game:GetService("ReplicatedStorage").Shared.BattleSim)

local Hint = {}

local WAIT = 0.5 -- seconds a move is waited for before the arrow shows
local TIP_SECONDS = 9

-- Where the arrow helps with the moves. The prologue is played by hand. After it Auto
-- is on, so the arrow only shows once the player turns that off: the tip of stage 4
-- is about it.
local ARROW: { [string]: boolean } = { prologue = true, ["s1-01"] = true, ["s1-04"] = true }

-- Points at a good move whenever one of these stages waits for the player.
function Hint.arrow(parent: Frame, rig: Rig.Rig, stageId: string)
	if not ARROW[stageId] then
		return
	end
	local root = Kit.group(parent, { Name = "Hint", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4 })
	local pill = Kit.panel(root, { tone = "gold", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(150, 40) })
	local word = Kit.heading(
		pill,
		"TAP HERE",
		{ Size = UDim2.fromScale(1, 1), TextColor3 = Kit.Theme.INK, TextSize = Kit.Theme.SMALL }
	)
	local arrow = Kit.icon(root, "ARROW_DOWN", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(48, 48) })
	local waitingFor: any, since = nil, 0
	local suggestion: any = nil
	Kit.Motion.loop(root, function(t)
		local controls = rig.controls
		local awaiting = if controls.thread then controls.awaiting else nil
		if awaiting ~= waitingFor then
			waitingFor, since = awaiting, t
			suggestion = if awaiting then BattleSim.suggest(controls.state, awaiting.unitId) else nil
		end
		root.Visible = awaiting ~= nil and t - since > WAIT and rig.clock.timeScale > 0
		if not awaiting or not root.Visible then
			return
		end
		local action = controls:action(controls.selected)
		local target = nil
		if action and #action.targets > 0 then
			local wanted = if suggestion then suggestion.targetId else nil
			target = controls.boxes[if table.find(action.targets, wanted) then wanted else action.targets[1]].button
			word.Text = "TAP TO HIT"
		elseif controls.selected then
			target = controls.cards[controls.selected].button
			word.Text = "TAP AGAIN"
		end
		if not target then
			root.Visible = false
			return
		end
		-- Everything is measured on the same canvas, which may be scaled.
		local scale = root.AbsoluteSize.X / Kit.Theme.CANVAS.X
		local at = (target.AbsolutePosition - root.AbsolutePosition) / scale
		local x = at.X + target.AbsoluteSize.X / scale / 2
		local y = at.Y - 4 - (if Kit.Motion.reduced then 0 else math.abs(math.sin(t * 3)) * 8)
		arrow.Position = UDim2.fromOffset(x, y)
		pill.Position = UDim2.fromOffset(math.clamp(x, 80, 880), y - 44)
	end, true)
end

-- What each early stage teaches. Shown until the stage is won once.
local TIPS: { [string]: string } = {
	prologue = "Pick a move, then tap an enemy. Your whole team chases!",
	["s1-01"] = "Your team fights by itself. Long chains do the most damage!",
	["s1-02"] = "Tap a small icon over a fighter to see what it does.",
	["s1-03"] = "Tap an enemy: your whole team will focus it.",
	["s1-04"] = "Turn Auto off to pick a move yourself, then tap an enemy.",
	["s1-05"] = "The faces under an enemy show who will chase.",
	["s1-06"] = "Hold a fighter to see its moves and when it can use them.",
	["s2-01"] = "They all go for your front row. Put your toughest unit there!",
	["s2-02"] = "Smoke dodges one move. Hit it with a small one first.",
	["s2-04"] = "Silence stops Skills and Ults for a turn. Attacks still work.",
	["s2-05"] = "Bosses can chase too! Watch what launches your team.",
	["s2-06"] = "Tap Salve so your team stops her from healing.",
	["s2-07"] = "Bramble hits back. A few big hits beat many small ones.",
}

for _, world in Worlds do
	for stageId, text in world.tips do
		TIPS[stageId] = text
	end
end

-- Returns for how many seconds it is up.
function Hint.tip(parent: Frame, stageId: string): number
	local text = TIPS[stageId]
	if not text then
		return 0
	end
	local panel = Kit.panel(parent, {
		Name = "StageTip",
		tone = "raised",
		edge = Kit.Theme.GOLD,
		-- Left of the turn order, under Roblox's own buttons.
		Position = UDim2.fromOffset(12, 64),
		Size = UDim2.fromOffset(300, 56),
		ZIndex = 4,
	})
	Kit.icon(panel, "INFO", { Position = UDim2.fromOffset(6, 12) })
	Kit.body(panel, text, {
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -54, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
	})
	Kit.Motion.slide(panel, 0, -30, 0.25)
	task.delay(TIP_SECONDS, function()
		panel:Destroy()
	end)
	return TIP_SECONDS
end

return Hint
