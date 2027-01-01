# UI kit: guide for screen authors

Everything a menu needs is in three places:

- `src/client/UI`: the kit (`Kit.button`, `Kit.unitTile`, ...).
- `src/client/App`: the shell (server requests, profile, moving between screens).
- `src/client/Screens`: one module per screen, named by its id.

Look at the pieces before you start: `lune run tools/ui/preview/render Gallery rich params=page:cards`
(pages: `buttons`, `cards`, `displays`, `overlay`; code in `tools/ui/preview/Gallery.luau`).

## A screen

Put `src/client/Screens/Codes.luau` in the folder and it exists: `Router.open("Codes")` works,
the smoke test opens it, and if the hub has a button for it (see `MAIN` and `LEFT` in `Screens/Home/Hud.luau`, and `ITEMS` in `Screens/Home/Menu.luau`) that shows up.

```lua
--!strict
-- Type a code, get a gift.

local Act = require("../App/Act")
local Kit = require("../UI")
local Screens = require("../Screens")

return {
	title = "CODES",
	backdrop = "FESTIVAL",
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Codes", Size = UDim2.fromScale(1, 1) })
		local panel = Kit.panel(root, {
			title = "TYPE A CODE",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 60),
			Size = UDim2.fromOffset(520, 180),
		})
		local input = Kit.textInput(panel, {
			placeholder = "Your code",
			upper = true,
			Position = UDim2.fromOffset(20, 60),
			Size = UDim2.fromOffset(300, 48),
		})
		Kit.button(panel, {
			Name = "Redeem",
			text = "REDEEM",
			kind = "primary",
			Position = UDim2.fromOffset(336, 60),
			Size = UDim2.fromOffset(164, 48),
			onPress = function(button)
				if Act.claim(button, "Codes.redeem", { code = input.text() }).ok then
					input.clear()
				end
			end,
		})
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
```

`ctx`:

| Field | What it is |
|---|---|
| `params` | What the screen was opened with. Kept in the back history, so store the open tab in it. |
| `scope` | `ctx.scope:add(x)`: a function, connection, instance or thread to undo when the screen closes. |
| `size` | Room for `root`: 960×476 under the header, 960×540 with `header = false`. |

Screen fields: `title`, `backdrop` (`PLAZA DUSK DOJO ALTAR MARKET STUDY ROAD FESTIVAL
CROWN QUIET`), `header`, `wallet` (currencies in the header; `{}` for none), `build`. `Built` may
also have `onOpen` and `onClose`. Flags and unlocks per screen are in `GATES` in `Screens/init.luau`.

## The app

| Call | What it does |
|---|---|
| `Store.profile`, `Store.session` | Read only. The server changes them. |
| `Store.watch({ "wallet", "roster" }, draw)` | Runs `draw` now and after each change. Returns a stop function: give it to `ctx.scope:add`. `Store.on` skips the first run. `"session"` is a section too. |
| `Store.now()`, `Store.ctx()`, `Store.flag(id)` | Server time; the ctx Meta's pure functions want; a feature flag. |
| `Act.run(button, name, args, { good, quiet })` | Asks the server, shows the button as busy, toasts the error. Yields for the `Result`. |
| `Act.claim(button, name, args, title)` | The same, then shows the reward popup from `data.granted`. |
| `Net.request(name, args)` | The bare request. Never errors; no answer is `TIMEOUT`. |
| `Router.open(id, params)`, `replace`, `back`, `home`, `current` | `open` returns false if the player can't go there. |
| `Router.modal(id, params, size)` | Opens a screen as a window over this one. |
| `Screens.canOpen(id)` | Check before you draw a button that leads somewhere. |
| `Ready.check(id)` | Should this screen wear a red dot? |
| `EarnGuide.open(resource)` | How to earn more. Every "+" goes here, never to the shop. |
| `Text.number short percent countdown plural resource error` | Words and numbers. Add new error codes to `ERRORS`; a test fails if one is missing. |

## Clean and simple

- One `primary` (red, with snow on it while snow lies in town) button on a screen: what most players came for. The rest is `quiet`, or
  `secondary` where it needs to be found. What is chosen (tabs, filters, one of several) is `picked`
  (snow white), never red. Claiming is `good` (green), "Claim All" too.
- Gold is for rewards, Legendary and highlights. Purple is for Epic. Neither is a colour for panels or buttons.
- What can't be undone is `danger`: dark with a red edge, so nobody takes it for the main button.
- Titles are `snow`. A window takes another `tone` only for a rarity or danger.
- More than four choices, or two rows of controls: one `picker`, or one button with a window.
- Buttons and titles are flat, with no dots behind the words. Words on snow and gold are dark (`Theme.inkOn`), light on everything else.
- No words in all capitals. `heading` shows "PICK A TEAM" as "Pick a Team" by itself (`UI/Casing`); abbreviations such as HP and ATK stay. In tests, ask for such words in capitals.
- No box around something that is already in a box, and none around a single number.

## The kit

Pieces are called `Kit.piece(parent, props)`. Capitalised keys are Roblox properties of the
root (`Position`, `Size`, `LayoutOrder`, `Name`). Lower-case keys are options of the piece; a misspelled
one is an error. Windows, toasts, tips and rewards take no parent.

**Words and pictures**

| Piece | Options and result |
|---|---|
| `heading(parent, text, props)` | Centred. Words get the pixel font (Silkscreen, `UI/TitleFont`), text with a number in it and the whole battle screen the slim one (Oswald). Pixel words shrink rather than spill. `TextSize`: `SMALL` 20, `LABEL` 26, `HEADING` 34, `TITLE` 50, `HUGE` 68, and never more than the height of its box. `outline` (only over pictures), `fit` (shrink to fit), `raw` (a player's name: slim font, leave its capitals), `title` (pixel font even with a number behind the words, as in "SUMMON 10"; buttons, tabs and plates have it) |
| `body(parent, text, props)` | Sentences. `BODY` 18, `NOTE` 16. Left aligned, wraps. `fit` |
| `explained(parent, text, props)` | `body` for text about a move, passive or item: keywords such as Burn or Lifeline are coloured, underlined and explained on a hover or tap. `ink` on paper. Needs a `Size` that is known at once. New keywords go in `Battle/Keywords.luau`; the data writes them with a capital. For a tip about a move, pass `true` as the last value of `tip` |
| `icon(parent, name, props)`, `setIcon` | 16×16 art: use 32 or 48. Names are in `tools/ui/draw_menu_icons.py`; resource, element and combo state ids work too |
| `portrait(parent, unitId, props, Kit.skin(id))` | A unit's head |
| `figure` | `unitId skin scale look aura trail still shadow` (`aura` and `trail` are cosmetic ids); `:play("ATTACK", done)`. Position is its feet |
| `pet` | `petId scale look still shadow locked`; `:hop()`; `:draw(seconds, walking, look)` makes it follow a walking player. Position is its feet; scale 1 is 64 px, so use halves |
| `petFace(parent, petId, props)` | A pet's face as an icon: 32 or 48 |

**Layout:** `group`, `stack` (`gap across alignX alignY wrap`), `panel` (`tone edge title`), `plate`
(`text tone width height textSize icon`), `grid`.
`grid` takes `cell gap items columns render(parent, item, index)`, draws only what is visible, and returns
`set(items, keepPlace) refresh() scrollTo(i) count()`. `render` returns the tile's root.

**Buttons and controls**

| Piece | Options and result |
|---|---|
| `button` | `text icon iconSize kind tone textSize note enabled ready onPress(button) onDenied`. Kinds: `primary secondary quiet picked danger good`. Methods: `setText setNote setIcon setTone setEnabled setBusy setReady`. Put extra content in `button.face`, never in `root` |
| `hero` | The slanted one, for the main action. `Size` in offsets |
| `iconButton(parent, icon, props)` | 48×48 |
| `priceButton` | `price` is the live price from `Shop.prices`; the button waits while it is nil. `owned`, `setPrice(price, owned)` |
| `cycle` | A button that goes through choices, one a tap (sorting, short filters): `options = { { id, text } }`, `selected onPick(id)`, and a button's options |
| `picker` | A button that says what is chosen and opens a window with every choice, in place of a row of buttons: `options = { { id, text, name, icon, note } }`, `selected title columns onPick(id)`, and a button's options |
| `tabs` | `tabs = { { id, text, icon, ready, width } }` (`width` only for one that differs), `selected onSelect(id) tabWidth height`; `select setReady` |
| `toggle` | `on onChange(on)`; `set` |
| `slider` | `value steps onChange onDone(value)`; save in `onDone` |
| `textInput` | `placeholder text limit upper onSubmit(text)`; `text() clear()` |

**Small displays:** `pill` (`text tone icon textColor`), `bar` (`value max tone text`; `set`), `countdown`
(`endsAt now prefix doneText onDone`; pass `now = Store.now`), `currencies` (`resources onPlus`; `set(wallet)`),
`empty` (`icon title text button onPress`), `loading` (`text`), `dot`.

**Units and rewards**

| Piece | Options |
|---|---|
| `unitTile` | 112×156. `unitId level awakening skin locked slot selected ready onPress` |
| `gearTile` | 92×92, like the rest. `defId level equippedBy favorite dim selected ready onPress` |
| `petTile` | `petId level helping favorite hearts locked dim done selected ready onPress` |
| `itemTile` | `resource amount have done dim selected ready onPress` |
| `cosmeticTile` | `cosmeticId done dim selected ready onPress` |
| `rewardTile` | `entry done dim ready onPress` |
| `grades`, `chase` | `(parent, unitId, props)`: HP/ATK/DEF/CRIT badges; what the chase needs and leaves. The mouse over `chase` says it in words; with `explain = true` a tap does too, so use that wherever it isn't on a card |
| `rewardEntries(reward)`, `grantedEntries(granted, gear)` | Lists for `rewardTile` and `Kit.rewards`: what could be won, what was given |

**Over the screen**

| Piece | |
|---|---|
| `window({ title, tone, size, sticky, onClose })` | Fill `window.body` (`window.size`); `window.scope`, `window.close()`. A `sticky` one closes only by `close()` or when the screen changes |
| `confirm({ title, text, yes, no, danger, icon })` | Yields. Closing it means no. Name the button after what happens: `SALVAGE`, not `OK` |
| `toast(text, "info" / "good" / "bad")` | |
| `tip(target, title, text)` | Explains a thing on tap |
| `rewards(entries, { title, note, button, onClose })` | |

**Motion:** `Kit.Motion.run pop slide loop`. Reduced motion is handled there, so don't use TweenService or
Heartbeat. **Sound:** buttons already tap; `Kit.Sound.confirm deny reward play(cue)`.
**Guide:** `Kit.anchor("Home.Summon", button.root)` lets the first-session guide point at something. Two more arguments: where "Skip tips" goes, and `true` to point from the side.

## Looks

- One clear main action per screen: one `hero` or `primary` button. The rest is `secondary` or `quiet`.
- Work in multiples of 2 px: one art pixel is 2 canvas pixels.
- Tap targets are 40 px or more, at least 4 px apart (6 looks best). A slanted button is `height / 2` narrower than its `Size`.
- Tones: `panel raised quiet gold blue red green pink violet teal`, and `RARE EPIC LEGENDARY MYTHIC` for rarity only.
- Never write a price, or any number from `src/shared/Data`, into a screen.

## See it and test it

```
lune run tools/ui/preview/render list
lune run tools/ui/preview/render Codes midgame
lune run tools/ui/preview/render Shop rich device=all params=tab:gems click=Buy out=/tmp/shots
lune run tools/ui/preview/battle s4-10 list
lune run tools/ui/preview/battle s4-10 "phase:Next: The Sleeper" move:railway_conductor_whistle device=phone out=/tmp/shots
lune run tools/ui/collisions screen=Shop state=rich deep=1
lune run tests/run client/
```

`collisions` lists buttons that touch (4 px is the least between two), words under a button, and buttons half on a card; `deep=1` also looks behind every button.

`battle` photographs any moment of a story battle: a move, a boss phase, a passive, a battlefield pulse, a revive. `list` names what a stage has; without moments it shows all of it.

States: `new`, `midgame`, `buyer` (launch features, all three launch products bought), `rich` (lots of everything, all features on), `everything` (also every cosmetic, and an
event and a season running). `people=8` sets how many others walk on the hub (default 11). The preview runs the real client code against the real `Meta` rules, and prints text that
spills, buttons off the canvas, and errors. It needs Roblox Studio (for its fonts) and Chrome installed (on Windows, set `FONTS` and `CHROME` to where they are); tests need neither.
It is a close copy, not Roblox: check a finished screen in Studio too.

In a test, `Page` is a running client:

```lua
local page = Page.new({ state = "rich", device = "phone" })
page:open("Codes")
page:type("Entry", "HELLO")
page:click("Redeem")
t.expect(page:has("That code doesn't work. Check the spelling.")).toBe(true)
```

`page:click` takes a name, the end of a path (`Left.Back`) or the exact text. `page.server.requests` lists what was
asked, and `page.server.failWith = "TRY_AGAIN"` makes every action fail.
`tests/client/screens.spec.luau` opens each screen in each state. If yours needs params, add them to `PARAMS` there.
