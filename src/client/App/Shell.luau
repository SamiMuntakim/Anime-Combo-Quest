--!strict
-- Starts the app: the canvas and its layers, the connection to the server, and
-- the first screen.

local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Guide = require("./Guide")
local Kit = require("../UI")
local Manifests = require("../Battle/Manifests")
local Net = require("./Net")
local Overlay = require("../UI/Overlay")
local Plaza = require("./Plaza")
local RaidNews = require("./RaidNews")
local Router = require("./Router")
local Screen = require("./Screen")
local Store = require("./Store")
local Tiles = require("../UI/Tiles")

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

function Shell.start()
	local mounted = Screen.mount()
	Router.setLayer(mounted.layer("Screens", 1))
	Overlay.setLayer(mounted.layer("Overlay", 50))
	local guideLayer = mounted.layer("GuideLayer", 40)

	-- Menus are the whole game: Roblox's own backpack, health and emotes have no use here.
	for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(kind, false)
		end)
	end

	local splash = mounted.layer("Splash", 60)
	Kit.backdrop(splash, "PLAZA")
	Kit.loading(splash, { text = "GETTING READY" })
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
	Router.changed:connect(Kit.Music.screen)
	firstScreen()
	splash:Destroy()
	Guide.start(guideLayer)
end

return Shell
