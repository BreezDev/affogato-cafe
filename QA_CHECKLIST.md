# Affogato Café QA Checklist

> Check these in Roblox Studio against a non-production test universe. This file is a test plan, not a claim that Studio runtime testing occurred.

## Fresh player
- [ ] Spawn into the assigned café without errors or a prolonged frozen camera.
- [ ] Mira/camera introduction plays once, can be skipped, and points toward the first customer.
- [ ] First customer enters, seats, exposes **Take Order**, and requests only unlocked/owned stations.
- [ ] First reward and next-unlock feedback are understandable without opening management menus.
- [ ] Tutorial progresses through order, preparation, tray, table delivery, cleaning, décor placement, and completion reward.

## Returning player
- [ ] Existing cash, XP, inventory, menu, furniture, staff, codes, tutorial state, features, and placements migrate intact.
- [ ] Tutorial does not replay after completion.
- [ ] Pending supplier delivery and active earnings boost retain correct remaining time.

## Two-player test
- [ ] Each owner receives independent customers, tickets, trays, staff, build plots, and rewards.
- [ ] A visitor cannot take/serve another owner's order, prepare at private equipment, or edit/steal furniture.
- [ ] Visit, like, décor rating, guestbook, featured café, photo mode, and one-per-session visit reward cannot be farmed.
- [ ] Leaving during a meal/customer queue cleans models and reservations without affecting the other café.

## Mobile emulation
- [ ] HUD respects phone/tablet safe areas and no ticket, tray, toast, event, or navigation elements overlap.
- [ ] All preparation gestures have large hit targets and tolerate release/re-grab.
- [ ] Proximity prompts, build rotation/placement, modal scrolling, and tutorial skip work with touch.
- [ ] Frame time remains stable during rush, traffic, weather, event dressing, staff, and four-customer groups.

## Café loop
- [ ] Guests walk from the entrance, do not visibly cut through counter/tables, and retry a blocked/full table.
- [ ] Group members travel together and remain visually attached through seating/departure.
- [ ] Status changes: waiting → ready → food wait → eating → finished → leaving.
- [ ] Delivery at a different table does not consume tray items; correct table delivery does.
- [ ] Speed, quality, price, cleanliness, ambience, and personality affect reaction/tip/reputation.
- [ ] Food/drink visuals shrink during consumption, customer remains seated, and dishes remain after departure.
- [ ] Check-in and water refill interactions are contextual and cannot reward-spam.
- [ ] Clearing dishes removes the matching cup/plate, restores cleanliness, and makes seating reusable.

## Preparation
- [ ] Test Coffee, Affogato, Bakery, Tea/Matcha, Boba, Smoothie, Cake, Waffle, Pancake, and advanced topping steps.
- [ ] Station visuals/feedback match each step; bake timing is forgiving and quality errors reduce rather than destroy output.
- [ ] Cancelling refunds once, tray capacity is enforced, and rapid/reordered remote calls cannot complete a recipe.
- [ ] Tray item order is stable and cup/liquid/ice/boba/pastry/cake/waffle visuals do not overlap badly.

## Staff
- [ ] Every hired role spawns in uniform, walks to its task area, carries appropriate props, consumes energy, rests, and resumes.
- [ ] Server visibly visits tables; barista/baker visibly visits equipment.
- [ ] Cleaner/dishwasher clears the intended physical dish and does not delete unrelated dishes.
- [ ] Manager automation, employee slots, traits, training, wages, and breaks remain correct.

## Build mode
- [ ] Preview is green/red correctly, grid snapping/rotation works, and invalid entrance/equipment overlap is rejected server-side.
- [ ] Buy/place/move/rotate/store/sell respect ownership and counts across rejoin.
- [ ] Categories, search/filter, locked state, ambience, premium marks, and compact mobile cards remain readable.
- [ ] Expansion visibly changes the café while retaining old placements.

## Events and retention
- [ ] Daily three-objective panel, daily special, event, code reminder, trending recipe, milestones, collectibles, reviews, and unlock preview update correctly.
- [ ] Rush/birthday/seasonal events alter physical world/customers and clean up afterward.
- [ ] Prestige/franchise/procedural equipment tiers retain long-session progression.

## City
- [ ] Walk every district and inspect roads, sidewalks, entrances, buildings, props, photo spots, and dead space.
- [ ] Cars/scooters stay centered in lanes, never cross grass/buildings, are non-colliding, and remain within the moving-part budget.
- [ ] Transit destinations, waterfront, park, residential, shopping, downtown, supplier area, plaza, and festival square are reachable.

## Codes
- [ ] Redeem valid codes in mixed case; rewards are server-issued and toast once.
- [ ] Invalid, disabled, expired, and already-used responses are distinct.
- [ ] Redemption survives leave/rejoin and cannot be duplicated by concurrent requests.

## Monetization
- [ ] Store distinguishes permanent passes and consumables and retrieves live localized Robux prices.
- [ ] No purchase prompt opens without deliberate input.
- [ ] Test every configured product and pass in the test universe; receipt grants exactly once and remains server-side.
- [ ] Emergency restock, cash packs, both timed boosts, instant delivery, VIP, staff slot, premium décor, and café cat preserve configured IDs/benefits.

## Save/load
- [ ] Confirm DataStore remains `AffogatoCafe_Phase1_v1` and old profiles load without lost fields.
- [ ] Autosave is throttled/budget-aware; unchanged profiles do not spam writes.
- [ ] Save on leave and BindToClose complete in online test; Studio budget exhaustion degrades safely.
- [ ] Forced disconnect during an order does not persist transient customer/tray duplication.

## Regression/performance console pass
- [ ] No parse/type errors, malformed interpolation, invalid Enum, missing module/service, nil callback, or duplicate initialization warnings.
- [ ] No player-facing debug labels, double-dollar prices, accidental floating geometry, furniture intersections, or off-road traffic.
- [ ] Inspect MicroProfiler for unbounded RenderStepped work, connection leaks, excessive BillboardGuis/particles, or hundreds of task loops.
- [ ] Verify temporary meal props, particles, prompts, customers, staff props, and event decorations are destroyed.
