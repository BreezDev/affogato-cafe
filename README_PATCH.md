# Affogato Café Infinite Progression Patch

Copy the files in this patch over the matching files in your repository.

## Replace these files

### src/shared
- Config.lua
- Economy.lua
- Meta.lua

### src/server
- BuildService.lua
- EconomyService.lua
- MonetizationService.lua
- OrderService.lua
- PreparationService.lua
- ProfileService.lua
- ProgressionService.lua
- ReputationService.lua
- StaffService.lua
- WorldService.lua
- init.server.lua

### src/client
- init.client.lua

Leave your other project files in place.

## Main changes

- Manual customer order-taking remains intact.
- Customers have much more procedural visual variety.
- The default Roblox backpack UI is hidden and replaced by a compact custom tray button.
- Toasts no longer collide with the tray.
- The permanent top HUD is much smaller.
- Fame now depends on both rating and meaningful lifetime order milestones.
- Viral Café requires 600 completed orders and at least 4.15 reputation.
- Café expansion is procedural and has no hard final tier.
- Equipment tiers are generated beyond the hand-authored tiers.
- Player upgrades no longer have a hard max.
- Staff training no longer has a hard max.
- Legacy Stars are earned automatically every 250 completed orders and give a small permanent earnings boost.
- Level unlocks continue procedurally after the authored unlock list.
- Café lots were moved farther from city stores so no market/shop can overlap a player's entrance.
- Café storefronts now have a glass entrance, awning, flower boxes, facade trim and warm exterior lights.
- City plaza gets a grand entrance arch, columns, planters, lights and denser decoration.
- Logical expansion can continue forever while visual skyline rendering is performance-capped.
- Existing DataStore throttling is preserved.

## Important

This patch is designed to replace the previous generated versions together. Do not mix old WorldService / OrderService / init.server versions with this patch.

After copying:
1. Keep `rojo serve` running.
2. Stop any active Studio play session.
3. Let Rojo sync.
4. Press Play.
5. Test with 2 Studio clients when checking multiple cafe lots.

If Studio reports a red error, use the first red error as the debugging target.


## Additional cute/city polish
- Customer queue orientation fixed.
- Customer prompt now uses readable customer type names.
- Pastel Market is now interactable via a Browse Supplies prompt that opens Inventory.
- Market visuals are cuter and more decorative.
- Customer waiting icon uses a heart icon instead of a harsh exclamation.
- Added a playful dessert statue landmark to the city center.


## Cute / premium art-direction pass
- Rebuilt espresso machine with gauges, portafilters, steam wand, pitcher, cups and warm indicator lights.
- Rebuilt gelato display with flavor tubs, ridged gelato, cone holder and metal/glass trim.
- Rebuilt bakery display with real shelves, layered croissants, muffin wrappers/blueberries and chocolate-chip cookies.
- Café counters now use slatted wood, green cabinetry, marble surfaces, gold rails and a premium POS.
- Added back-wall shelving, cup rows, syrup bottles, glowing menu boards and countertop jars.
- NPCs now have a much wider procedural wardrobe/hair pool: bob hair, buns, pigtails, bucket hats, flower clips, headphones, glasses, scarves, hoodies, cardigans, blazers and bags.
- Rebuilt leaderboard plaza as a Hall of Fame pavilion with framed boards, winner podiums, trophy statue, lights and seating.
- Added multiple screenshot/photo spots, flower carts and a giant affogato landmark.
- Rebuilt tray food visuals with latte foam/art, ice/straws, detailed croissants, muffin wrappers/blueberries, cookie chips and affogato drizzle/spoon.
- Rebuilt Build UI as a premium Design Studio with expansion hero card and collectible décor cards.
- Rebuilt Robux Shop as a premium two-column boutique grid with icon cards and product/gamepass badges.


## Full cute world / storefront correction pass
- Lot ownership sign moved to the side of the property; it no longer blocks the café entrance.
- Storefront rebuilt with tinted glass window bays, clearly framed double glass doors, handles, awning and flower boxes.
- Café owner sign moved above the storefront instead of occupying the doorway.
- Replaced the long-bar plant look with rounded anchored plants and flower pots.
- Added warm floor zoning, dining inset, checker accents, welcome mat, pendant lights and front patios.
- Furniture models now render as actual sofas, lamps, dessert shelves, planters, trophy cases, neon signs, piano, fountain, rugs, macaron towers, cake carts, flower walls, cat nook and bunny lamp rather than generic blocks.
- Furniture showroom, supplier store, city event pavilion and code kiosk are now interactive destinations.
- Added more useful town routing: supplier panels, build/design panels, daily rewards, events and codes open from world prompts.
- Staff now receive the same cute procedural accessory system as customers.


## Full-service café / gameplay depth pass
- Customers now have actual names separate from archetypes (for example, "Maya • Regular").
- Accepted customers walk to real café seats and sit at tables while their food is prepared.
- Server employees now have a meaningful table-service loop: walk to waiting guests, take orders, then deliver completed service to seated customers.
- Queue re-positioning no longer pulls seated customers back into line.
- Seated customers stand up before leaving.
- Current Order UI can be collapsed/hidden with a +/- button.
- Preparation minigames were rebuilt:
  - moving tap targets for scooping/portioning/shaping
  - animated perfect-zone timing meter for espresso/baking
  - visible filling cup for hold-to-pour steps
  - moving ingredient catch interaction for generic steps
  - large recipe/step visual icons and clearer feedback
- Staff menu is now a premium Café Team screen explaining what each role actually does.
- Supplier screen is now a quality-tiered Supplier Market with visual ingredient cards.
- Current order now shows a customer name plus their archetype instead of only an internal-looking type.


## Relaxed hands-on prep + event / shop overhaul
- Minigames are now designed to feel physical instead of precision-heavy:
  - Croissant ShapeDough = drag a real rolling pin left/right over visible dough.
  - AddMilk / PourEspresso = drag a pitcher over the cup and physically fill it.
  - PullEspresso = start/stop a visible espresso extraction into the cup.
  - Bake = watch pastries turn golden and take them out in a large forgiving window.
  - ScoopGelato = drag the scoop through a visible gelato tub.
  - Selection/add-on steps are easy one-tap interactions instead of moving tiny targets.
- Clicking outside the preparation modal no longer cancels a recipe.
- Minigame quality floors are deliberately forgiving; these are tactile interactions, not failure traps.
- Bake server timing was shortened so it no longer forces a frustrating wait.

### Expanded event system
Frequent events now have real gameplay modifiers and visible city decorations.
Examples include:
- Golden Coffee: coffee-heavy orders + 3x completed-order cash + gold drink cups.
- Double XP.
- Tip Frenzy (3x tips).
- Mega Rush.
- Morning Rush / After-School Rush.
- Cozy Rain.
- Gelato Heatwave.
- Viral Post.
- City Dessert Festival.
- Birthday Party.
- Supplier Sale / Express Supplier Day.
- Happy Hour.
- Perfect Bean Batch.
- Lucky Café Day.
- Night Market.
- Croissant Craze.
- Affogato Fever.
- Celebrity Visit.
- Brunch Boom.
- City Favorite Spotlight.

Events can modify cash, XP, tips, patience, spawn rate, order size, recipe preferences,
supplier prices/delivery, preparation quality, and rare-customer odds.

### Café layout / upgrade presentation
- Reworked the floorplan into defined gameplay zones:
  - clear entrance-to-register order lane
  - brass queue posts + soft queue carpet
  - left/right dining zones
  - right-side window lounge
  - dedicated pickup counter
  - dessert feature island
  - U-shaped service-counter wings
- Expansion levels now visibly add flower garlands, balcony details, rooftop garden,
  prestige signage, and sparkle treatments.
- Equipment tiers now produce visible tier plaques and increasingly fancy sparkle trim.
- Added six more hireable staff candidates for a nine-person roster.

### UI
- Affogato Boutique rebuilt around a featured hero, permanent-perk section, and session-boost section.
- Upgrade Lab rebuilt with machine cards, tier information, skill cards, and endless-upgrade messaging.
- City Events page now shows the active event prominently and browses the full event pool.
- Event HUD banner changes color/icon based on the active event.


## v7 storefront / bakery / town-center cleanup
- Croissant rolling was rebuilt to track real horizontal drag distance instead of side-crossing thresholds.
- Rolling input now works from the rolling pin or the full dough board and explicitly supports touch.
- Recipes.lua is included in the replacement set so Croissant -> SelectPastryDough -> ShapeDough -> Bake stays version-matched.
- Removed player-facing development copy such as “no tiny targets”, “no penalty”, “relaxed mode”, and “mistakes won’t cancel”.
- Fixed double-dollar formatting throughout UI and leaderboard cash.
- Storefront center is now a genuinely open 16-stud entrance instead of fake non-collidable glass doors.
- Side glass is lighter/subtler and cannot collide/touch/query.
- Low facade trim no longer crosses the entrance.
- Tier-1 floating equipment plaques were removed; machine upgrades use integrated accent rails/sparkles instead.
- PICKUP label is integrated into the counter front instead of floating over the room.
- Hall of Fame moved to the back of an open social plaza.
- Added interactive central kiosks for Daily, Events, Boutique, and Empire.
- Rebuilt Cozy Home into a proper walk-in decorated furniture showroom.


## v8 Bubble City / Bakery polish
- Espresso machine rebuilt with controls, group heads, cups, pitcher and steam wand facing the playable side.
- Bakery case rebuilt as a stable anchored display with croissants, muffins, cookies, cake dome, bread basket and integrated signage.
- UI and world signage now use a bolder Fredoka/Gotham treatment.
- Premium cards use live 3D ViewportFrame previews for equipment, bakery items, gelato, furniture, staff, registers and general rewards.
- Birthday Party now dresses customers in party hats and adds balloons, cake, candles and confetti.
- Outside world uses layered meadow patches, flowers, stones, stepping stones and extra street props instead of one uninterrupted grass slab.
- Mira's Market, Bakery Supply, Cozy Home and the Event Pavilion gained large visual product walls and much denser shelf/display inventory.
- Café interior gained a condiment nook, wall-art gallery, hanging baskets and a plush/photo corner.
