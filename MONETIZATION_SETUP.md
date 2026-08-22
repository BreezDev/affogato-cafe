# Affogato Café — Robux Monetization Setup

This build already supports **4 Game Passes** and **7 Developer Products**.  
Create them in the Roblox Creator Dashboard, copy their IDs, then paste those IDs into:

`src/shared/Meta.lua`

## A. Game Passes — create these first

Creator Dashboard:
**Creations → Affogato Café → Monetization → Passes → Create Pass**

Recommended beta prices are starting points, not hard requirements.

| Code key | Pass name | Suggested price | What it does |
|---|---|---:|---|
| `VIP` | VIP Café Owner | 149 Robux | Permanent +10% café earnings. |
| `ExtraEmployeeSlot` | Extra Employee Slot | 99 Robux | +1 simultaneous employee slot. |
| `PremiumDecor` | Premium Decor Collection | 129 Robux | Unlocks the premium décor collection in Build mode. |
| `CafeCat` | Permanent Café Cat | 79 Robux | Permanently grants/equips the Café Cat companion. |

After creating each pass, use **⋯ → Copy Asset ID**.

Paste them into `src/shared/Meta.lua`:

```lua
Meta.Gamepasses = table.freeze({
    VIP = YOUR_VIP_PASS_ID,
    ExtraEmployeeSlot = YOUR_EXTRA_STAFF_PASS_ID,
    PremiumDecor = YOUR_PREMIUM_DECOR_PASS_ID,
    CafeCat = YOUR_CAFE_CAT_PASS_ID,
})
```

Do **not** paste the Robux price into the Lua table. Paste the **asset ID**.

---

## B. Developer Products — repeat purchases

Creator Dashboard:
**Creations → Affogato Café → Monetization → Developer Products → Create developer product**

| Code key | Product name | Suggested price | Reward already coded |
|---|---|---:|---|
| `EmergencyRestock` | Emergency Restock | 15 Robux | Core ingredients are refilled to at least 20 each. |
| `CashSmall` | 500 Café Cash | 19 Robux | +500 café cash. |
| `CashMedium` | 2,000 Café Cash | 59 Robux | +2,000 café cash. |
| `CashLarge` | 6,000 Café Cash | 129 Robux | +6,000 café cash. |
| `Earnings15` | 2x Earnings — 15 Minutes | 39 Robux | 2x order earnings for 15 minutes. |
| `Earnings30` | 2x Earnings — 30 Minutes | 69 Robux | 2x order earnings for 30 minutes. |
| `InstantDelivery` | Instant Supplier Delivery | 19 Robux | Completes all pending supplier deliveries immediately. |

After creating each product, use **⋯ → Copy Asset ID**.

Paste them into `src/shared/Meta.lua`:

```lua
Meta.DeveloperProducts = table.freeze({
    EmergencyRestock = YOUR_RESTOCK_PRODUCT_ID,
    CashSmall = YOUR_500_CASH_PRODUCT_ID,
    CashMedium = YOUR_2000_CASH_PRODUCT_ID,
    CashLarge = YOUR_6000_CASH_PRODUCT_ID,
    Earnings15 = YOUR_15_MIN_PRODUCT_ID,
    Earnings30 = YOUR_30_MIN_PRODUCT_ID,
    InstantDelivery = YOUR_INSTANT_DELIVERY_PRODUCT_ID,
})
```

`src/server/MonetizationService.lua` already handles `MarketplaceService.ProcessReceipt`.

---

## C. Roblox Shop / Managed Pricing

After your passes/products exist, configure them under:

**Creator Dashboard → Creations → Affogato Café → Monetization → Shop**

Also review:

**Monetization → Managed Pricing**

The in-game Affogato Boutique does not hard-code Robux prices, so the Roblox purchase prompt remains the source of truth for the actual price.

---

## D. Creator Rewards

No product ID is required.

Creator Rewards are platform-side earnings for qualifying engagement/audience expansion. Focus on retention, direct-link acquisition, and getting players to genuinely stay/play.

---

## E. Subscriptions — optional after beta retention is proven

Creator Dashboard:
**Creations → Affogato Café → Monetization → Subscriptions**

Suggested future subscription:
**Affogato Club**

Possible monthly benefits:
- daily cosmetic gift
- monthly exclusive décor
- subscriber nameplate
- extra photo-mode frames
- small convenience bonus

This beta build does **not** yet grant a subscription benefit in Lua. Do not sell the subscription until its benefits are implemented.

---

## F. Private Servers — optional

Configure private servers on the experience in Creator Dashboard if you want players to run private café sessions with friends.

Good fit for:
- birthday groups
- roleplay servers
- co-op café sessions
- creator filming servers

---

## G. Paid Access — NOT recommended for public Beta v1

Paid access reduces the number of people who can try the game. For this café, a free public beta with optional purchases is a stronger default.

---

## H. Immersive Ads — later

Roblox supports immersive ad formats. Add these only after the game has enough active players and after the world layout is stable. Do not let ad units interrupt preparation/table-service gameplay.

---

## I. Creator payout / DevEx

Robux earned from eligible creator activity can count as Earned Robux. DevEx eligibility and thresholds are controlled by Roblox; check current Creator Hub requirements before planning cash-out.

---

## J. Before turning purchases on

1. Publish the experience.
2. Create all 4 passes.
3. Create all 7 developer products.
4. Paste all 11 IDs into `src/shared/Meta.lua`.
5. Run `rojo serve`.
6. Reconnect Studio.
7. Test every purchase prompt.
8. Test Developer Products in Roblox's purchase-testing flow.
9. Rejoin after buying each Game Pass and verify permanent ownership.
10. Confirm `ProcessReceipt` grants every developer product.
11. Confirm player data saves after receiving a purchase.
12. Enable Managed Pricing only after verifying your in-game UI does not show stale/hard-coded Robux prices.
