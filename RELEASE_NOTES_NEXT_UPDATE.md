# Next Update — First Ten Minutes Polish Pass

## Café service

- Added a server-owned customer lifecycle from arrival and seating through ordering, meal, finish, and departure.
- Customers now wait when every seat is occupied and automatically retry seating when a table becomes available.
- Added readable world status text for waiting for a table, ready to order, waiting for food, eating, finishing, and leaving.
- Delivery is now tied to the prompted customer/table. A wrong table cannot silently consume the active tray.
- Served customers remain seated and visibly consume shrinking drink/food props before departing.
- Influencer and critic personalities retain specialized meal moments within the physical customer lifecycle.
- Rewards remain immediate and server-calculated at successful delivery while the visual meal completes asynchronously.

## Tables and cleaning

- Dirty plates and cups remain after happy customers leave.
- Every cup is paired to its specific dish instead of one shared cup being removed unpredictably.
- Clearing a table restores that table's cleanliness, making it available for the next service cycle.
- Cleaner and dishwasher automation continues to clear physical dishes.

## Feedback and audio

- Added `SoundConfig`, a central set of configurable owned-asset hooks for UI, purchases, cash, XP, preparation, trays, customers, levels, and events.
- Zero-valued sound hooks safely skip playback, avoiding broken or unlicensed audio.

## Security and performance

- Added a server-side throttle for mutating action requests while retaining a read-only state request path.
- Preserved preparation sequencing, ingredient consumption, ownership checks, and server-derived cash/XP/tips.
- The new customer lifecycle uses bounded delayed work and the existing one-second service tick; it adds no permanent frame loop or repeated pathfinding recomputation.
- Preserved the production DataStore name, save shape, monetization IDs, server receipt processing, and server code redemption.

## Documentation

- Added architecture/audit notes and a hands-on QA checklist for fresh/returning players, multiplayer, mobile, core service, preparation, staff, building, live systems, city, codes, monetization, and persistence.

## Verification scope

Repository checks are documented in the change summary. Roblox Studio runtime verification is intentionally not claimed and remains required before publishing.
