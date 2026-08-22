# Affogato Café — Beta v1

This is the first beta release candidate of the consolidated Affogato Café project.

## Beta v1 release focus
- Fixed traffic placement so cars/scooters stay on actual road lanes.
- Rebuilt traffic vehicles with softer silhouettes, roofs, windows, mirrors, headlights, taillights, hubcaps, plates, and delivery-van details.
- Added visible road center markings so lane placement reads correctly at a glance.
- Preserved the v9.2 district-spacing fix and rebuilt residential neighborhood.
- Preserved espresso-machine orientation, stable bakery display props, 4-item starter tray, table service, City/Life systems, events, staff, live ops, and mobile prep controls.
- Added release metadata (`Beta v1`) without changing the existing DataStore name.

## Before publishing
1. Run `rojo serve` from this exact folder.
2. Connect Studio to this project.
3. Stop Play mode before syncing a full replacement.
4. Test with at least two players in Studio.
5. Publish the place and enable Studio API Services before testing persistent DataStores.
6. Configure any Developer Product / Game Pass IDs that are still `0`.

## Important
This release passed the included static regression checks, but there is no Luau compiler/analyzer installed in the artifact environment. Roblox Studio's Output window is the final runtime check.
