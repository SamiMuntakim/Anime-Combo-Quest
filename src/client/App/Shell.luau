--!strict
-- Starts the app: the canvas and its layers, the connection to the server, and
-- the first screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Guide = require("./Guide")
local Icon = require("../UI/Icon")
local Kit = require("../UI")
local Manifests = require("../Battle/Manifests")
local Net = require("./Net")
local Overlay = require("../UI/Overlay")
local PixelText = require("../Battle/PixelText")
local Plaza = require("./Plaza")
local RaidNews = require("./RaidNews")
local Router = require("./Router")
local Screen = require("./Screen")
local Store = require("./Store")
local Tiles = require("../UI/Tiles")
local Unlocks = require("./Unlocks")

local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)

local Shell = {}

local function applySettings()
	local settings = Store.profile.settings
	Kit.Motion.reduced = settings.reducedMotion
	Kit.Sound.setVolume(settings.sfx)
	Kit.Music.setVolume(settings.music)
end

-- Art that was taken down shows a stand-in from the next picture on.
local function applySession()
	Manifests.setDisabled(Store.session.disabledArt)
	Tiles.petsOn = Store.flag("PETS")
end

local function firstScreen()
	-- A new player starts in a battle, not in a menu.
	if Store.profile.ftue.step == "PROLOGUE" and Router.open("Battle", { stageId = "prologue" }) then
		return
	end
	Router.open("Home")
end

-- Menus are the whole game: Roblox's own backpack, health, emotes and player list
-- have no use here, and would cover our buttons. The chat stays, out of the way at
-- the bottom right, until the player opens it from Roblox's bar.
local function makeRoom()
	for _, name in { "Backpack", "Health", "EmotesMenu", "PlayerList" } do
		pcall(function()
			StarterGui:SetCoreGuiEnabled((Enum.CoreGuiType :: any)[name], false)
		end)
	end
	task.spawn(function()
		local window = TextChatService:WaitForChild("ChatWindowConfiguration", 10) :: any
		if window then
			window.HorizontalAlignment = Enum.HorizontalAlignment.Right
			window.VerticalAlignment = Enum.VerticalAlignment.Bottom
			window.HeightScale = 0.6
		end
	end)
	-- Roblox may not be ready for this yet, and says so with an error.
	task.spawn(function()
		for _ = 1, 10 do
			local ok = pcall(function()
				StarterGui:SetCore("ChatActive", false)
			end)
			if ok then
				return
			end
			task.wait(1)
		end
	end)
end

function Shell.start()
	local mounted = Screen.mount()
	Router.setLayer(mounted.layer("Screens", 1))
	Overlay.setLayer(mounted.layer("Overlay", 50))
	local guideLayer = mounted.layer("GuideLayer", 40)

	makeRoom()

	-- Before any other picture, so that the words and icons are never the ones left out.
	local drawn = PixelText.load() and Icon.load()
	local splash = mounted.layer("Splash", 60)
	Kit.backdrop(splash, "PLAZA")
	Kit.loading(splash, { text = "GETTING READY" })
	if not drawn then
		warn("No image memory. In a published game, turn on Game Settings > Security > Allow Mesh / Image APIs.")
	end
	Net.start(function(attempt)
		if attempt == 2 then
			Kit.toast("Can't reach the server yet. Still trying!", "info")
		end
	end)
	Plaza.start()
	RaidNews.start()
	applySettings()
	Store.on({ "settings" }, applySettings)
	Store.watch({ "session" }, applySession)
	Net.notice:connect(function(notice: { kind: string, text: string })
		Kit.toast(notice.text, "info")
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.ButtonB or (input.KeyCode == Enum.KeyCode.Backspace and not processed) then
			Kit.Sound.back()
			Router.back()
		end
	end)
	-- The town is decorated, and sounds like it, while an event's stages are open.
	Kit.Music.festive = function(): boolean
		local _, phase = LiveOps.event(Store.now(), Store.session.flags)
		return phase == "ACTIVE"
	end
	Router.changed:connect(Kit.Music.screen)
	Unlocks.start()
	firstScreen()
	splash:Destroy()
	if not drawn then
		Kit.toast("Some pictures can't load on this device. You can still play!", "info")
	end
	Guide.start(guideLayer)
end

return Shell
