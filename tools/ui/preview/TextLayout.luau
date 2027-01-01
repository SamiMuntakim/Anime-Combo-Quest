--!strict
-- Measures and wraps text the way Roblox does: TextSize is the line height,
-- lines break at spaces, and rich text tags take no room.

local FontMetrics = require("./FontMetrics")

export type Run = { text: string, color: string?, size: number?, bold: boolean, italic: boolean, underlined: boolean? }
export type Line = { runs: { Run }, width: number }
export type Laid = { lines: { Line }, width: number, height: number, lineHeight: number }

type Piece = { char: string, width: number, run: Run }

local TextLayout = {}

local FALLBACK: { [string]: string } = { SourceSans = "BuilderSans", SourceSansBold = "BuilderSansBold" }

-- The font of a label: its FontFace if that is a font of the Creator Store, else its Font.
function TextLayout.fontOf(node: any): string
	for name, metrics in FontMetrics do
		if metrics.asset and node.FontFace.Family == metrics.asset then
			return name
		end
	end
	return TextLayout.fontName(node.Font)
end

-- `font` is an Enum.Font item.
function TextLayout.fontName(font: any): string
	local name = string.match(tostring(font), "(%w+)$") or "BuilderSans"
	name = FALLBACK[name] or name
	assert(FontMetrics[name], `no metrics for font {name}: add it to font_metrics.py`)
	return name
end

local ENTITIES: { [string]: string } =
	{ ["&lt;"] = "<", ["&gt;"] = ">", ["&amp;"] = "&", ["&quot;"] = '"', ["&apos;"] = "'" }

local function parse(text: string, rich: boolean): { Run }
	if not rich then
		return { { text = text, bold = false, italic = false } }
	end
	local runs: { Run } = {}
	local stack: { Run } = { { text = "", bold = false, italic = false } }
	local at = 1
	while at <= #text do
		local from, to, closing, tag, attributes = string.find(text, "<(/?)(%w+)([^>]*)>", at)
		local plain = string.sub(text, at, (from or #text + 1) - 1)
		if plain ~= "" then
			local run = table.clone(stack[#stack])
			run.text = string.gsub(plain, "&%a+;", ENTITIES)
			table.insert(runs, run)
		end
		if not from then
			break
		end
		if tag == "br" then
			table.insert(runs, { text = "\n", bold = false, italic = false })
		elseif closing == "/" then
			assert(#stack > 1, `rich text closes <{tag}> too often: {text}`)
			table.remove(stack)
		else
			local run = table.clone(stack[#stack])
			run.color = string.match(attributes :: string, 'color="([^"]+)"') or run.color
			run.size = tonumber(string.match(attributes :: string, 'size="(%d+)"')) or run.size
			run.bold = run.bold or tag == "b"
			run.italic = run.italic or tag == "i"
			run.underlined = run.underlined or tag == "u"
			table.insert(stack, run)
		end
		at = (to :: number) + 1
	end
	assert(#stack == 1, `rich text leaves a tag open: {text}`)
	return runs
end

local function toLine(pieces: { Piece }): Line
	-- Spaces at the end of a line take no room.
	local last = #pieces
	while last > 0 and pieces[last].char == " " do
		last -= 1
	end
	local runs: { Run } = {}
	local width = 0
	local from: Run? = nil
	for i = 1, last do
		local piece = pieces[i]
		if piece.run ~= from then
			local run = table.clone(piece.run)
			run.text = ""
			table.insert(runs, run)
			from = piece.run
		end
		runs[#runs].text ..= piece.char
		width += piece.width
	end
	return { runs = runs, width = width }
end

function TextLayout.lay(
	text: string,
	font: string,
	size: number,
	maxWidth: number?,
	rich: boolean,
	lineHeight: number?
): Laid
	local lines: { Line } = {}
	local current: { Piece } = {}
	local width = 0
	local breakAt = 0 -- index in `current` of the last space
	local tallest = size

	local function flush(upTo: number)
		local kept = {}
		for i = upTo + 1, #current do
			table.insert(kept, current[i])
			current[i] = nil :: any
		end
		table.insert(lines, toLine(current))
		current, width, breakAt = kept, 0, 0
		for _, piece in kept do
			width += piece.width
		end
	end

	for _, run in parse(text, rich) do
		local metrics = FontMetrics[if run.bold and font == "BuilderSans" then "BuilderSansBold" else font]
		local em = (run.size or size) / metrics.line
		tallest = math.max(tallest, run.size or size)
		for _, code in utf8.codes(run.text) do
			local char = utf8.char(code)
			if char == "\n" then
				flush(#current)
				continue
			end
			local advance = (metrics.widths[code] or 1) * em
			if maxWidth and char ~= " " and width + advance > maxWidth + 0.01 and #current > 0 then
				flush(if breakAt > 0 then breakAt else #current)
			end
			table.insert(current, { char = char, width = advance, run = run })
			width += advance
			if char == " " then
				breakAt = #current
			end
		end
	end
	table.insert(lines, toLine(current))

	local widest = 0
	for _, line in lines do
		widest = math.max(widest, line.width)
	end
	local pitch = tallest * (lineHeight or 1)
	return { lines = lines, width = widest, height = pitch * #lines, lineHeight = pitch }
end

return TextLayout
