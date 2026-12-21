# Lightning Avenger

Open **Preview.html** in a browser after extracting the ZIP. It works offline. Choose a move, pause, then step through each contact. Toggle effects to inspect the clean body. The chase dummy and dash travel belong to the preview only. Showcase.gif plays the four moves in place.

## Assets

- Reference.png is the separate 128×128 standing reference. The approved navy hair, silver shirt, violet rope and charcoal trousers use one body palette.
- Body/ contains 50 transparent frames. BodyAtlas.png is the same set in eight columns. All grounded poses reach row 116. Position the actor at (64,116) inside a 128×128 frame.
- Effects/ contains eight effects across 43 frames. EffectsAtlas.png uses eight columns and 128×128 cells. The effects pivot is (64,64). Position the flame base directly on the target ground point.
- Timeline.json lists durations in milliseconds. Atlas offsets start at zero, move frames start at one. Named pins follow the current pose for looping effects. One-shots use their starting pose. Angle is clockwise in degrees. The eye cut-in uses a local preview position and can be moved to the HUD.
- Move-cards.md records choreography, hit cues, attachment coordinates and proposed state links. Combat outcomes come from the server. The passive is always active in game logic and has no body clip.

| Clip | Frames | Playback |
|---|---:|---|
| idle | 4 | Loop |
| dash | 2 | Loop during travel |
| hurt | 1 | Hold until changed |
| airborne | 2 | Loop during either float, with height supplied by the game |
| knockdown, knockback, ko | 1 each | Hold until changed |
| attack | 6 | 500 ms, hits 2 / 3 / 5 |
| skill | 10 | 1000 ms, hit 7 |
| chase | 8 | 800 ms, hits 4 / 6 |
| ult | 14 | 2220 ms, hit 10 |

## Roblox

Use this pack's Player and Timeline modules together. The earlier Standard72 layout does not fit these sheets. Import the two atlas PNGs as images. Copy both Lua files into sibling ModuleScripts called Player and Timeline. Put a LocalScript alongside them with a square transparent Frame named Fighter as a sibling. Set ClipsDescendants to false on the frame and its ancestors. Use a size like 256×256 and an AnchorPoint of (0.5, 116/128). Replace both IDs below.

```lua
local Player = require(script.Parent.Player)
local actor = Player.new(script.Parent.Fighter, "rbxassetid://BODY_ID", "rbxassetid://EFFECTS_ID")
actor.speed = 1
actor.left = false
actor:Play("chase", function(frame, point)
    print("Visual contact", frame, point[1], point[2])
end, function()
    print("Finished")
end)
```

The client updates body and effects automatically. Play a new clip to interrupt. Set speed to 0, 1 or 2 for pause, normal or double speed. Call actor:Play("idle") to skip to ready or actor:Destroy() for cleanup. Set actor.target to the target's local ground coordinates for the ult, in unmirrored cell units. The game supplies world travel and the actor's screen position. For the proposed Knockback → Knockback chase, close the gap during frames 1–3 and start the target's outward movement at frame 6. Use the battle log for final state, damage and status decisions.

## Checks

Verified the two atlases against individual frames, binary alpha, boundaries, 23 body colours, 50 distinct body poses, grounded baseline and hand / tip pixels. Reviewed key contacts at a 390 px browser viewport. Tested the Luau timeline with simulated UI objects facing both ways. Actual Roblox Studio chase, game camera, device and opponent tests remain pending. The supplied roster lacks complete move sets for other fighters, so cross-roster uniqueness still needs review as those moves are built.
