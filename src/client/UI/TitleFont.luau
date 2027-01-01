--!strict
-- The pixel font of menu titles and buttons: Silkscreen, from Roblox's Creator Store. Numbers,
-- player names, sentences and the battle keep their own fonts.

local TitleFont = {}

TitleFont.FACE = Font.new("rbxassetid://12187371840")
-- Off while the battle is on screen (App/Router).
TitleFont.on = true

local LINE = 1.28 -- line height, in em
-- Advances in eighths of an em. Small letters look and measure like capitals; all others are 6.
local EIGHTHS: { [number]: string } = {
	[3] = "!'.:I|",
	[4] = " (),;[]`",
	[5] = '"-/1<=>EFLTZ\\^{}',
	[7] = "#%*+@MNVWXY",
}
local advance: { [string]: number } = {}
for eighths, letters in EIGHTHS do
	for letter in string.gmatch(letters, ".") do
		advance[letter] = eighths / 8
	end
end

-- Whether `text` is words, not a number. With `title` a number may follow the words ("SUMMON 10").
function TitleFont.suits(text: string, title: boolean?): boolean
	local plain = string.gsub(text, "<[^>]+>", "")
	if not TitleFont.on or not string.find(plain, "%a") then
		return false
	end
	return if title then not string.find(plain, "^%W*%d") else not string.find(plain, "%d")
end

-- Width of one line of plain text. Roblox can only measure a store font by yielding.
function TitleFont.width(text: string, textSize: number): number
	local width = 0
	for letter in string.gmatch(string.upper(text), utf8.charpattern) do
		width += advance[letter] or 0.75
	end
	return width * textSize / LINE
end

return TitleFont
