--!strict
-- Short ways to write down cosmetics that are won by playing. Skins are palette
-- work on the unit's own sprites; only an edition or showpiece has a glow
-- (`color`) and finishing-hit color (`color2`). `text` may only promise what the
-- client really draws.

export type Rgb = { number }

return function()
	local list: { any } = {}
	local make = { list = list }

	function make.add(kind: string, id: string, name: string, text: string, source: string, color: Rgb?, color2: Rgb?)
		table.insert(list, {
			id = id,
			kind = kind,
			name = name,
			text = text,
			color = color,
			color2 = color2,
			source = source,
		})
	end

	function make.skin(
		unitId: string,
		look: string,
		name: string,
		text: string,
		source: string,
		shift: { number }, -- hue, saturation, value
		tier: string?, -- default RECOLOR
		glow: Rgb?,
		finisher: Rgb?
	)
		table.insert(list, {
			id = `skin_{unitId}_{look}`,
			kind = "SKIN",
			name = name,
			text = text,
			tier = tier or "RECOLOR",
			unitId = unitId,
			recolor = { hue = shift[1], saturation = shift[2], value = shift[3], keepSkin = true },
			color = glow,
			color2 = finisher,
			source = source,
		})
	end

	return make
end
