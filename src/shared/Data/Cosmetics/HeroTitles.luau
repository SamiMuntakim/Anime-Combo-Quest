--!strict
-- The title of every Hero Story, for finishing it. Name, text and color are written
-- in the hero's own file in Data/HeroStories, so there is nothing to add here.

local HeroStories = require("../HeroStories")

local list: { any } = {}
for _, hero in HeroStories.order do
	local title = HeroStories.byId[hero].title
	table.insert(list, {
		id = title.id,
		kind = "TITLE",
		name = title.name,
		text = title.text,
		color = title.color,
		source = "Hero Stories",
	})
end

return list
