# Affogato Café Architecture Notes

## Audit summary

Affogato Café is a single-place Rojo project. Shared immutable catalogs define recipes, economy, furniture, features, codes, remotes, and release configuration. `init.server.lua` composes focused server services and is the only remote dispatch layer. `init.client.lua` owns the responsive HUD, management menus, preparation interactions, build preview, prompts, tutorial camera, and feedback.

### Existing gameplay and data flow

- **Core loop:** `OrderService` creates a party, the owner takes its ticket, `PreparationService` consumes server-owned ingredients and validates sequential recipe steps, the physical tray updates, and the server calculates service rewards before progression/reputation recording.
- **Customer/order flow:** orders are server-owned and linked to physical models and seats. The high-impact pass formalizes the states `Entering`, `WaitingForSeat`, `ReadyToOrder`, `WaitingForFood`, `Eating`, `Finished`, and `Leaving`. Parties reserve seats, expose contextual prompts, visibly consume served items, leave dishes, and free seats only when departure starts.
- **Preparation:** recipe definitions provide multi-step station flows. The client supplies bounded interaction-quality samples; the server validates station/recipe/unlock, inventory, tray capacity, sequencing, rate, and minimum bake time, then combines interaction, ingredient, equipment, and event quality.
- **Build mode:** `BuildService` validates ownership, grid bounds, collisions, rotations, moves, stores/sells, and expansions; `WorldService` renders recognizable multi-part furniture. The client provides placement previews and design cards.
- **Staff:** `StaffService` schedules server-side role pulses while `WorldService` moves visible workers and gives them props/chat. Servers/baristas/bakers support orders; cleaners/dishwashers physically target dish work.
- **Progression/economy:** profiles keep cash, XP, levels, menu, stock, equipment, staff, décor, reputation, dailies, and long-form feature progress. Pricing, purchases, awards, and recipe consumption remain server-authoritative.
- **Monetization and codes:** `MonetizationService` owns receipts/pass refresh with IDs in `Meta`; `CodeService` performs case-insensitive, one-time, persisted, configurable redemptions. No displayed Robux price is embedded in the HUD.
- **Persistence:** `ProfileService` retains `AffogatoCafe_Phase1_v1`, migrates missing fields through defaults, budgets reads/writes, fingerprints unchanged profiles, autosaves, saves on leave, and participates in shutdown save handling.
- **World:** `WorldService` constructs café lots, equipment, districts, traffic, event dressing, furniture, customer/staff models, prompts, tray visuals, lighting, and weather using anchored/non-colliding decoration where practical.
- **UI:** one client controller creates a compact top HUD, ticket/tray cards, navigation and modal pages. It scales on viewport changes rather than recalculating layout every frame; RenderStepped is limited to active preparation/build interactions.

## First high-impact implementation plan

### Critical gameplay polish
- Preserve the existing order economy while making delivery table-specific.
- Hold completed guests at their table for a readable meal phase, then create cleanable dishes and release the table.

### World polish
- Reuse the established pastel/wood/brass café and district builders; add world-visible service props rather than replacing generated content.
- Keep traffic bounded and non-colliding; defer a Studio visual pass for route and intersection tuning.

### Customer AI
- Make explicit server-owned states, retry seating without per-frame pathfinding, expose useful status text, and keep parties together.
- Use humanoid waypoint movement with bounded fallback and a delayed departure lifecycle.

### Food preparation
- Preserve forgiving touch/mouse station interactions and server quality validation.
- Add centralized sound hooks and retain physical tray representations.

### UI/UX
- Show ticket state/table identity in the compact order card and use contextual customer prompts for delivery.
- Preserve safe viewport scaling, collapsible deep menus, tween feedback, and tutorial highlights.

### Progression/retention
- Preserve dailies, events, codes, unlock previews, milestones, franchises, and procedural tiers.
- Continue presenting one next unlock/expansion goal instead of adding competing progress bars.

### Social/multiplayer
- Preserve server café browsing, likes, ratings, guestbooks, visits, and owner boundaries.
- Keep rewards and edit permissions server-authoritative and session-limited.

### Performance/mobile
- Avoid new RenderStepped work or path recomputation loops; use short delayed lifecycle tasks and bounded customer counts.
- Keep prompts large, touch-native, and streaming-tolerant; clean temporary meal visuals with the customer model.

### Bugs/regressions
- Fix table delivery ambiguity and wrong-table consumption.
- Pair every dirty cup with its own dish, restore the cleaned seat, and rate-limit general action remote traffic.
- Preserve DataStore name/schema, Rojo mappings, product IDs, receipt handling, and code authority.

## Security boundaries

Clients submit only intent: recipe ID/station, bounded interaction sample, action identifier, selected target, or placement coordinates. Servers derive all prices, rewards, ownership, quality bonuses, capacity, unlocks, permissions, and order matches. `GetState` is read-only; action traffic is throttled and preparation has its own tighter sequencing guard.

## Runtime verification note

This update was statically inspected in the container. A Rojo binary was unavailable, and installing it was blocked by the environment network proxy. Roblox Studio multiplayer, device emulation, animation, navigation, audio ownership, Marketplace, and live DataStore behavior still require the hands-on passes in `QA_CHECKLIST.md`.
