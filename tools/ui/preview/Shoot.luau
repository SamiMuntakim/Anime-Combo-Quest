--!strict
-- Takes a picture of an HTML file with headless Chrome.

local fs = require("@lune/fs")
local process = require("@lune/process")

local CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

local function shoot(html: string, htmlPath: string, pngPath: string, width: number, height: number, density: number)
	fs.writeFile(htmlPath, html)
	if fs.isFile(pngPath) then
		fs.removeFile(pngPath)
	end
	local result = process.exec(process.env.CHROME or CHROME, {
		"--headless=new",
		"--disable-gpu",
		"--hide-scrollbars",
		"--allow-file-access-from-files",
		"--no-first-run",
		`--user-data-dir={htmlPath}.chrome`,
		`--force-device-scale-factor={density}`,
		`--window-size={width},{height}`,
		"--virtual-time-budget=2000",
		`--screenshot={pngPath}`,
		`file://{if string.sub(htmlPath, 1, 1) == "/" then "" else "/"}{htmlPath}`,
	})
	pcall(fs.removeDir, `{htmlPath}.chrome`)
	assert(fs.isFile(pngPath), `Chrome made no picture: {result.stderr}`)
end

return shoot
