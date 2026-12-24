# Meta Game Architecture — Menus, Shop, Economy, LiveOps

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Combat side:** [implementation-plan.md](./implementation-plan.md)
> **Rules come from:** [03-menus-and-shop](../03-menus-and-shop/OVERVIEW.md), [04-economy-and-liveops](../04-economy-and-liveops/OVERVIEW.md)

Everything outside a battle works the way `BattleSim` does: the rules are pure Luau, and Roblox is a thin layer around them.

```text
CLIENT                                   SERVER                               SHARED (pure)
Screens ── App/Net.request(name,args) ─► Router: rate limit ─► Meta.run ────► Meta/Domains/*
   ▲                                        │   (on a copy)                    Meta/Ledger, Counters
   └── App/Store ◄── changed sections ◄─────┴─► ProfileStore, Analytics        Data/*
```

## The rules

1. **`src/shared/Meta` is pure.** No `game`, `Instance`, `os.time` or `math.random`. Time, dice, passes and flags come in through `Ctx`. It runs on the server, in Lune tests and behind the UI preview.
2. **Every change is an action.** `Meta.run(profile, ctx, "Domain.action", args, fromClient)` checks the arguments, runs the action on a copy and keeps the copy only if it succeeds. A refusal or an error changes nothing.
3. **Only `Ledger` adds or removes things a player owns.** Every change names a source and is logged.
4. **Only `Counters` counts activity.** Quests, achievements, events and seasons read its buckets and store nothing but claims.
5. **The client decides nothing.** It sends an action name with arguments and draws the profile it gets back. It may run pure functions to show previews and costs.
6. **The only random thing Robux can lead to is a summon,** through the gems in a product. Everything with gems has a gem-free version for players Roblox bars from that, and the server picks it (PRD D-02). `tests/content` enforces this.
7. **Prices are never written in the UI.** They come live from Roblox.
8. **Switched-off features are invisible** and the server refuses them (`Meta/Flags.luau`).

## Battles that pay out

The server does not trust a battle result. `Stages.begin` creates a battle ticket (both teams resolved to numbers, plus a seed). The client plays it locally and sends back its list of inputs. The server replays the same battle in `BattleSim` and pays out from its own result, once per ticket, and not sooner than the battle could really be played. The per-turn protocol in the implementation plan (M3) can replace this later without touching the economy.

## Purchases

`ProcessReceipt` → find the product → skip if this purchase was already granted (profile, then archive) → run `Store.grantPurchase` → wait until the save holds the purchase → `PurchaseGranted`. Passes are asked for live; only gifted and bundled ones are saved. Details: [persistence-and-commerce-infra.md](./persistence-and-commerce-infra.md) §3.2.

## When a day, week or season ends

`Meta.run` moves the profile into the current period before every action. Finished but uncollected quest and season rewards go to the inbox first, so a missed day costs nothing. Rewards of the paid season track get their own inbox item, so a refund can take them back.

## Where things live

| Path | What |
|---|---|
| `src/shared/Data/*` | Content and numbers. Anything a client may read. |
| `src/server/DataPrivate/*` | Promo codes and other things a client must not see. |
| `src/shared/Meta/*` | Rules. One file per domain under `Domains/`. |
| `src/server/Services/*` | ProfileStore, router, battles, commerce, policy, analytics. |
| `src/client/UI/*` | The pixel UI kit. |
| `src/client/App/*` | Router, profile store, network, app shell. |
| `src/client/Screens/*` | One file per screen. |
| `tools/ui/preview/*` | Renders real screens to PNG without Studio. |
| `tools/perf_report.luau`, `tools/perf/*` | Counts what the game costs a phone (scripts, images, instances, writes per frame) beside budgets. |
