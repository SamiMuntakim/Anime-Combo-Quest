--!strict
-- Writes RGBA pixels as a PNG, and bytes as base64.

local serde = require("@lune/serde")

local Png = {}

local CRC: { number } = table.create(256, 0)
for i = 0, 255 do
	local c = i
	for _ = 1, 8 do
		c = if c % 2 == 1 then bit32.bxor(0xEDB88320, bit32.rshift(c, 1)) else bit32.rshift(c, 1)
	end
	CRC[i + 1] = c
end

local function crc(data: string): number
	local c = 0xFFFFFFFF
	for i = 1, #data do
		c = bit32.bxor(CRC[bit32.band(bit32.bxor(c, string.byte(data, i)), 0xFF) + 1], bit32.rshift(c, 8))
	end
	return bit32.bxor(c, 0xFFFFFFFF)
end

local function chunk(kind: string, data: string): string
	return string.pack(">I4", #data) .. kind .. data .. string.pack(">I4", crc(kind .. data))
end

function Png.encode(width: number, height: number, pixels: buffer): string
	local raw = buffer.create(height * (width * 4 + 1))
	for y = 0, height - 1 do
		buffer.copy(raw, y * (width * 4 + 1) + 1, pixels, y * width * 4, width * 4)
	end
	return "\137PNG\r\n\26\n"
		.. chunk("IHDR", string.pack(">I4I4BBBBB", width, height, 8, 6, 0, 0, 0))
		.. chunk("IDAT", serde.compress("zlib", buffer.tostring(raw)) :: any)
		.. chunk("IEND", "")
end

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

function Png.base64(data: string): string
	local out = table.create(#data // 3 + 2)
	local function letter(n: number): string
		return string.sub(ALPHABET, n + 1, n + 1)
	end
	for i = 1, #data, 3 do
		local a, b, c = string.byte(data, i, i + 2)
		local n = a * 0x10000 + (b or 0) * 0x100 + (c or 0)
		table.insert(
			out,
			letter(n // 0x40000)
				.. letter(n // 0x1000 % 64)
				.. (if b then letter(n // 64 % 64) else "=")
				.. (if c then letter(n % 64) else "=")
		)
	end
	return table.concat(out)
end

return Png
