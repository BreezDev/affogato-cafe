# Affogato Café — Whole-Game Update

## Player-facing changes
- Corrected malformed interpolation so names, roles, rarities, schedules, colors, and other labels no longer receive a stray dollar sign; dollar signs remain on café-cash values.
- Added a compact **ORDERS / STAFF** work HUD. Staff cards show role, live server-owned activity, and energy.
- Staff nameplates now show only the employee's public first name, role/level, and current task. Internal model identifiers remain attributes/model names and are never placed in label text.
- Staff automation respects management preferences for order taking, serving, and cleaning. Manual customer prompts remain available.
- Daily rewards now wait for an explicit, server-validated **CLAIM** instead of granting on login. The seven-day display is retained and the grace window remains forgiving.
- Added a single-channel configurable music catalog with café, city, rainy-day, and festival playlists. Unconfigured (`0`) asset IDs are safely skipped.

## Existing physical systems retained and integrated
The procedural café continues to build numbered customer seats/tables, dirty dishes and cleanup prompts, physical staff, carried props, expansion geometry, furniture placement/editing, delivery presentation, event décor, machines, city districts/transit, branding, and customer/order prompts. Existing DataStore name, product/pass IDs, codes, progression, and profiles are unchanged.

## Operations
All rewards, hires, training, purchases, placement, upgrades, transit, claims, codes, deliveries, and order completion continue through server services. Runtime staff activity is deliberately not persisted.

## Known limitations
- Roblox Studio was not available in this environment, so live avatar pathfinding, device safe-area layout, sounds, prompts, and replication require Studio verification.
- Music IDs intentionally remain `0`; publish only audio the experience has rights to use.
- Procedural NPC movement uses `Humanoid:MoveTo`; complex player-created furniture layouts may still require future PathfindingService waypoint routing.
- The existing compact navigation remains available alongside management modals; a fully skinned handheld 3D phone shell is a future art/UI pass rather than a prerequisite for the functional app surfaces.
