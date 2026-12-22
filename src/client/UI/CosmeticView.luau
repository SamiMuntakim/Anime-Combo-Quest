--!strict
-- A cosmetic as it really looks when used, live and big: a skin, aura or trail
-- on a unit, a frame around a portrait, a nameplate, a sound to try.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require("./Button")
local CosmeticArt = require("./CosmeticArt")
local CosmeticFx = require("./CosmeticFx")
local Figure = require("./Figure")
local Icon = require("./Icon")
local Label = require("./Label")
local Motion = require("./Motion")
local Press = require("./Press")
local Props = require("./Props")
local Sound = require("./Sound")
local Theme = require("./Theme")
local Tiles = require("./Tiles")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)

local CosmeticView = {}

local SHOW = { "ATTACK", "SKILL", "ULT", "CHASE" }

-- Taps on a unit make it show its moves, one after another.
function CosmeticView.stage(parent: Instance, figure: Figure.Figure, size: Vector2, at: UDim2): TextButton
	local tap = Press.button("ShowOff")
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.Position = at
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(size.X, size.Y)
	tap.ZIndex = 4
	tap.Parent = parent
	local turn = 0
	Press.bind(tap, {
		quiet = true,
		press = function()
			turn = turn % #SHOW + 1
			Sound.play("dash")
			figure:play(SHOW[turn])
		end,
	})
	return tap
end

-- A portrait in a frame, `side` canvas pixels wide.
function CosmeticView.portrait(
	parent: Instance,
	unitId: string,
	skin: string?,
	frameId: string?,
	side: number,
	props: Props.Props
): Frame
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundColor3 = Theme.tone("raised").base
	face.BorderSizePixel = 0
	face.Size = UDim2.fromOffset(side, side)
	Props.apply(face, props, {})
	Icon.portrait(face, unitId, { Size = UDim2.fromScale(1, 1), ZIndex = 1 }, Tiles.skin(skin))
	CosmeticArt.frame(face, frameId, side)
	face.Parent = parent
	return face
end

-- Options: cosmeticId, unitId (who shows it; a skin brings its own unit), skin
-- (what they wear), scale (of the unit, default 1.5). `Size` must be offsets;
-- units stand at the bottom.
function CosmeticView.new(parent: Instance, props: Props.Props): Frame
	local def = Cosmetics.byId[props.cosmeticId]
	local root = Instance.new("Frame")
	root.Name = "CosmeticView"
	root.BackgroundTransparency = 1
	Props.apply(root, props, { "cosmeticId", "unitId", "skin", "scale" })
	root.Parent = parent
	local width, height = root.Size.X.Offset, root.Size.Y.Offset
	local scale: number = props.scale or 1.5
	local kind = def.kind
	local unitId: string = props.unitId
	local skin: string? = props.skin
	if kind == "SKIN" and def.unitId then
		unitId, skin = def.unitId, def.id
	end

	if kind == "FRAME" then
		local side = math.min(128, (math.min(width, height) - 40) // 2 * 2)
		local face = CosmeticView.portrait(root, unitId, skin, def.id, side, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
		Motion.pop(face, 0.8)
	elseif kind == "TITLE" then
		local face = CosmeticView.portrait(root, unitId, skin, nil, 80, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
		})
		face.ZIndex = 1
		Label.body(root, (Players.LocalPlayer :: Player).DisplayName, {
			Name = "PlayerName",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(1, 0, 0, 26),
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Center,
			fit = true,
		})
		local wide = math.min(width, math.max(140, #def.name * 13 + 56))
		local plate = CosmeticArt.nameplate(root, def.id, {
			height = 36,
			width = wide // 2 * 2,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, 40),
		})
		Motion.pop(plate, 0.8)
	elseif kind == "FINISHER_SOUND" then
		local pulse = Icon.new(root, "SOUND", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -30),
			Size = UDim2.fromOffset(96, 96),
		})
		Button.new(root, {
			Name = "Hear",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, 30),
			Size = UDim2.fromOffset(150, 48),
			text = "HEAR IT",
			kind = "secondary",
			quietPress = true,
			onPress = function()
				CosmeticFx.finisher(def.id)
				Motion.pop(pulse, 0.6, 0.4)
			end,
		})
	else
		local feet = UDim2.new(0.5, if kind == "TRAIL" then width // 10 * 2 else 0, 1, -16)
		if kind == "VICTORY_POSE" then
			CosmeticFx.victory(root, def.id, { Vector2.new(width / 2, height - 16) }, scale / 1.5)
		end
		local figure = Figure.new(root, {
			unitId = unitId,
			skin = skin,
			scale = scale,
			aura = if kind == "AURA" then def.id else nil,
			trail = if kind == "TRAIL" then def.id else nil,
			Position = feet,
			ZIndex = 2,
		})
		CosmeticView.stage(root, figure, Vector2.new(100, 124) * scale, feet)
		if kind ~= "TRAIL" then
			-- A little show when it appears.
			figure:play("ATTACK")
		end
	end
	return root
end

return CosmeticView
