--!strict
-- Every component takes one table. Capitalised keys are Roblox properties of
-- the component's root (Position, Size, LayoutOrder...). Lower-case keys are
-- the component's own options, and a misspelled one is an error.

export type Props = { [string]: any }

local Props = {}

function Props.apply(root: Instance, props: Props, options: { string })
	for key, value in props do
		if string.match(key, "^%u") then
			(root :: any)[key] = value
		elseif not table.find(options, key) then
			error(`{root.Name} has no option "{key}". It takes: {table.concat(options, ", ")}`, 3)
		end
	end
end

-- Calls an option such as onPress if it was given.
function Props.call(fn: unknown, ...: any)
	if type(fn) == "function" then
		(fn :: any)(...)
	end
end

return Props
