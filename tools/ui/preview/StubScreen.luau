--!strict
-- Stands in for a screen nobody has written yet (see Page STUBS).

return {
	title = "SOON",
	build = function()
		local root = Instance.new("Frame")
		root.BackgroundTransparency = 1
		root.Size = UDim2.fromScale(1, 1)
		return {
			root = root,
			destroy = function() end,
		}
	end,
}
