--!strict
-- The scenes of a Hero Story: before the first win of an episode, after it, and all
-- of it again from the hero's page.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Store = require("../../App/Store")
local Story = require("../../App/Story")

local Data = require(ReplicatedStorage.Shared.Data.HeroStories)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local Scenes = require(ReplicatedStorage.Shared.Data.Scenes)

local Tell = {}

local function join(parts: { Scenes.Scene }): Scenes.Scene
	local out: Scenes.Scene = {}
	for _, lines in parts do
		table.move(lines, 1, #lines, #out + 1, out)
	end
	return out
end

local function ending(episode: Data.Episode): Scenes.Scene
	return join({ episode.after, episode.epilogue or {} })
end

function Tell.isWon(episode: Data.Episode): boolean
	return HeroStories.won(Store.profile, episode.hero) >= episode.index
end

-- Yields until it is over. Once a visit, so a lost fight doesn't start with it again.
function Tell.before(episode: Data.Episode)
	if not Tell.isWon(episode) then
		Story.once(`{HeroStories.stageId(episode)}:before`, episode.before, episode.music)
	end
end

-- What plays after the first win. Ask before the win is in the profile.
function Tell.after(episode: Data.Episode): (() -> ())?
	if Tell.isWon(episode) or not Store.profile.settings.storyScenes then
		return nil
	end
	return function()
		Story.once(`{HeroStories.stageId(episode)}:after`, ending(episode))
	end
end

-- The whole episode again. Yields.
function Tell.again(episode: Data.Episode)
	Story.replay(join({ episode.before, ending(episode) }), episode.music)
end

return Tell
