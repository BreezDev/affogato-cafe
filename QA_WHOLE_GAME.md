# Whole-Game QA Checklist

## Required Roblox Studio tests
1. Start Server with two Players. Confirm both receive different lots and cannot use prompts, delivery boxes, or furniture actions owned by the other player.
2. Open every UI page and verify names/roles/rarities/schedules/colors have no leading `$`; verify all cash prices still do.
3. Let a customer sit. Confirm no ticket is accepted automatically without eligible enabled staff; use **TAKE ORDER**, prepare the exact items, carry the tray, and serve the matching table.
4. Confirm each ticket table number matches its physical table/seat. Let dining finish, inspect visible dishes, then use the cleaning prompt and confirm props disappear.
5. Hire one employee, try hiring the same employee again, fill all slots, and verify explicit duplicate/full errors. Train and verify the level/task nameplate and STAFF HUD update.
6. Test order-taking modes `Off`, `Hosts Only`, and `Hosts + Servers`; test serve/clean off and on. Confirm manual interactions still work.
7. Exhaust staff energy or schedule a break. Confirm **On Break** appears without any GUID/user/profile key in overhead UI.
8. Claim Daily Reward, reconnect, and confirm a second same-UTC-day claim is rejected. Advance a controlled test save/day and verify streak grace/reset behavior.
9. Complete each daily quest, verify no automatic payout, claim it, and verify a repeated claim is rejected.
10. Buy décor, place it, move, rotate, store, replace, and sell it. Attempt placement outside the lot, overlapping another placement, and without ownership.
11. Buy every expansion in a disposable test profile. Confirm geometry/style refreshes immediately and persists after reconnect.
12. Upgrade each machine and verify tier/UI state. Configure owned audio IDs temporarily and confirm feedback; restore approved production IDs afterward.
13. Order supplies. Confirm ETA/status, physical delivery presentation, and inventory behavior; verify another player cannot collect it.
14. Trigger each event. Confirm banner name, actual description/bonus, countdown, sound (if configured), and world décor/weather.
15. Use every transit destination repeatedly. Confirm cooldown/server validation and safe arrival above geometry.
16. Set café name/brand and reconnect. Confirm storefront and procedural style update and persist.
17. Configure two licensed music IDs. Toggle music off/on, transition between café/event contexts, and verify only `AffogatoMusic` plays.
18. Test phone/work HUD at desktop, tablet, and phone emulations with safe-area insets and ten accepted tickets/staff entries.
19. Run a 30-minute server soak with maximum customers/staff. Inspect Developer Console for errors, remote spam, unbounded instances, and pathing stalls.

## Static checks performed outside Studio
See the implementation commit's test list. Static checks cannot validate Roblox physics, audio permissions, DataStore budgets, avatar creation, or device rendering.

## Visual acceptance pass
20. Walk around every table at camera distances of 5–25 studs. Confirm the two-sided number card is readable and its number matches the work ticket.
21. Generate several dirty tables. Confirm cups, napkins, crumbs, optional spills, and the dirty cue do not float or clip, then clean them manually and with staff.
22. Spawn VIP, Influencer, Food Critic, and Celebrity customers. Confirm badges/props are distinct and particles remain subtle at maximum customer count.
23. Open the phone at all device emulations. Confirm the launcher badge and app badges are legible and no app tile is clipped.
24. Inspect expansion levels 1–6 from street, dining room, and roof. Confirm each unlocked wing has collision-safe access and does not intersect existing shell geometry.
25. Inspect all equipment at levels 1, 2, 5, and 8. Confirm physical nameplates face the player and the PRO label appears at level 5.
