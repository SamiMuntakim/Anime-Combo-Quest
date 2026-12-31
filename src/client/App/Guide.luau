--!strict
-- The first-session guide: a ring and an arrow at the button to tap next. It
-- never blocks anything. Skip turns it off, and Settings on again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anchors = require("../UI/Anchors")
local Kit = require("../UI")
local Net = require("./Net")
local Overlay = require("../UI/Overlay")
local Router = require("./Router")
local Shapes = require("../UI/Shapes")
local Store = require("./Store")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)

local Guide = {}

local layer: Frame? = nil
local shown: Frame? = nil
local shownFor = ""

-- What to do next, or nil when the guide is over or skipped.
function Guide.step(): Ftue.StepView?
	if not Store.ready or Store.profile.ftue.skipped then
		return nil
	end
	local view = Ftue.view(Store.profile, Store.ctx())
	return if view.step == "DONE" then nil else view
end

local function hide()
	if shown then
		shown:Destroy()
	end
	shown, shownFor = nil, ""
end

local TIP = Vector2.new(164, 44)
local SKIP = Vector2.new(104, 40)

-- The hub's objective line already says why; this only says where. It sits
-- above a button in the bottom row, else beside it, towards the middle.
local function point(target: GuiObject, skipSpot: Vector2?, fromSide: boolean)
	local parent = layer :: Frame
	local scale = parent.AbsoluteSize.X / Kit.Theme.CANVAS.X
	local at = (target.AbsolutePosition - parent.AbsolutePosition) / scale
	local size = target.AbsoluteSize / scale
	local root = Kit.group(parent, { Name = "Guide", Size = UDim2.fromScale(1, 1) })
	local ring = Kit.group(root, {
		Name = "Ring",
		Position = UDim2.fromOffset(at.X, at.Y),
		Size = UDim2.fromOffset(size.X, size.Y),
	})
	local brackets = Shapes.brackets(ring, Kit.Theme.GOLD, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})

	-- On the Play page Story is as wide as the screen: the tip goes on it, beside its
	-- arrow, where it covers neither the name nor another mode.
	local insideStory = target.Name == "STORY" and Router.current() == "Modes"
	local beside = insideStory or at.Y < 400 or fromSide
	local left = insideStory or at.X > 320 -- the tip is on the left of the button
	local onLeft = beside and not left -- its arrow is on the left
	local tipAt = if insideStory
		then at + Vector2.new(size.X - TIP.X - 112, (size.Y - TIP.Y) / 2 - 4)
		elseif beside then Vector2.new(
			if left then at.X - TIP.X - 20 else at.X + size.X + 20,
			at.Y + size.Y / 2 - TIP.Y / 2
		)
		else Vector2.new(at.X, at.Y - TIP.Y - 20)
	local skipAt = if skipSpot
		then skipSpot
		elseif beside then tipAt + Vector2.new((TIP.X - SKIP.X) / 2, TIP.Y + 6)
		else tipAt + Vector2.new(if left then -SKIP.X - 10 else TIP.X + 10, 2)
	local tip = Kit.panel(root, {
		Name = "Tip",
		tone = "gold",
		Position = UDim2.fromOffset(tipAt.X, tipAt.Y),
		Size = UDim2.fromOffset(TIP.X, TIP.Y),
	})
	Kit.heading(tip, "TAP HERE", {
		Position = UDim2.fromOffset(if onLeft then 36 else 8, 0),
		Size = UDim2.new(1, -44, 1, 0),
		TextSize = Kit.Theme.SMALL,
	})
	-- Something the player may want lies under it, and the brackets say enough.
	tip.Visible = not target:GetAttribute("GuideNoLabel")
	Kit.icon(tip, if not beside then "ARROW_DOWN" elseif left then "ARROW_RIGHT" else "ARROW_LEFT", {
		AnchorPoint = Vector2.new(if onLeft then 0 else 1, 0.5),
		Position = UDim2.new(if onLeft then 0 else 1, if onLeft then 6 else -6, 0.5, 0),
	})
	Kit.button(root, {
		Name = "SkipGuide",
		Position = UDim2.fromOffset(skipAt.X, skipAt.Y),
		Size = UDim2.fromOffset(SKIP.X, SKIP.Y),
		kind = "quiet",
		text = "Skip tips",
		textSize = Kit.Theme.SMALL,
		onPress = function()
			local sure = Kit.confirm({
				title = "SKIP TIPS?",
				text = "The arrows that show you what to do next will go away. You can turn them on again in Settings.",
				yes = "SKIP TIPS",
				no = "KEEP TIPS",
				icon = "INFO",
			})
			if sure then
				Net.request("Ftue.skip")
			end
		end,
	})
	Kit.Motion.loop(root, function(t)
		local beat = math.abs(math.sin(t * 3))
		brackets.Size = UDim2.new(1, beat * 8, 1, beat * 8)
		local away = if not beside then Vector2.new(0, -6) elseif left then Vector2.new(-6, 0) else Vector2.new(6, 0)
		tip.Position = UDim2.fromOffset(tipAt.X + away.X * beat, tipAt.Y + away.Y * beat)
	end)
	shown = root
end

-- Points at the right thing for where the player is now.
function Guide.update()
	local step = Guide.step()
	local target = if step and step.target ~= "" then Anchors.get(step.target) else nil
	if not layer or not step or not target or Overlay.top() then
		hide()
		return
	end
	local where = target.AbsolutePosition
	local key = `{step.step}:{where.X}:{where.Y}`
	if key ~= shownFor then
		hide()
		shownFor = key
		point(target, Anchors.skipAt(step.target), Anchors.beside(step.target))
	end
end

function Guide.start(frame: Frame)
	layer = frame
	-- Opening the screen a "look" step points at finishes it.
	Router.changed:connect(function(id: string)
		local step = Guide.step()
		if step and step.look and step.target == `Home.{id}` then
			Net.request("Ftue.advance", { step = step.step })
		end
	end)
	-- Cheap to check, and it follows buttons that move or appear late.
	Kit.Motion.loop(frame, function()
		Guide.update()
	end, true)
end

return Guide
