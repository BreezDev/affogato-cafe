# Affogato Café Codes

The in-game **Codes** button is fully connected in Beta v1.0.3.

## Add/edit codes
Open:

`src/shared/Codes.lua`

Example:

```lua
NEWUPDATE = {
    enabled = true,
    cash = 750,
    xp = 100,
    tipJar = 50,
    ingredients = {
        CoffeeBeans = 5,
        Milk = 5,
    },
    sticker = "Update Day",
    earningsBoostSeconds = 15 * 60,
},
```

Codes are case-insensitive and one-time per player.

To disable:
```lua
enabled = false,
```

Optional expiry:
```lua
expiresAt = 1798761600,
```

Redeemed codes save in the normal player DataStore.
