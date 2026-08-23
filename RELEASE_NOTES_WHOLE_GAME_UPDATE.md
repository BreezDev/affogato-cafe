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
- The phone is a polished screen-space interface rather than a held 3D Tool; this keeps it mobile-safe and avoids adding a new gameplay system during the visual pass.

## Visual and game-feel follow-up
- Replaced the visible side-button wall with a single phone launcher and a rounded app grid with contextual red badges.
- Added illustrated inventory cards with generated 3D ingredient previews, freshness color, and a prominent low-stock treatment.
- Added physical two-sided table-number cards and made work tickets use the corresponding table number.
- Dirty tables now accumulate plates, cups, a discarded napkin, crumbs, occasional spills, and an overhead cleaning cue; all mess props clear together.
- VIPs, influencers, critics, and celebrities now use distinct badges, restrained particles, bonus copy, and signature props.
- Expansion milestones now add recognizable dining, bakery, patio, stairs, and upstairs-lounge architecture.
- Equipment has physical tier nameplates and tier-colored trim; the delivery area now has a marked pickup pad, sign, branded boxes, and a visible courier.
- The event HUD is now a two-line illustrated banner with an icon, readable bonus description, and `M:SS` timer.
