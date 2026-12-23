--!strict
-- The title each townsperson gives for their last errand. Name, text and color are
-- written in the person's own file in Data/Townsfolk, so there is nothing to add here.

local Townsfolk = require("../Townsfolk")

local list: { any } = {}
for _, id in Townsfolk.order do
	local person = Townsfolk.byId[id]
	table.insert(list, {
		id = person.title.id,
		kind = "TITLE",
		name = person.title.name,
		text = person.title.text,
		color = person.title.color,
		source = `Errands for {person.name}`,
	})
end

return list
