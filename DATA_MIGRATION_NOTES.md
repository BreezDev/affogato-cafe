# Data Migration Notes

## Compatibility
- Production DataStore remains `AffogatoCafe_Phase1_v1` (and its existing backup suffix). No keys were renamed.
- Loading continues to start from defaults and copy validated saved values, so old profiles receive new fields without destructive migration.

## New fields/defaults
- `lastDailyClaimDay: number` defaults to `0`. It records the UTC day of the last server-authoritative daily claim.
- `settings.autoTakeOrders: string` defaults to `Hosts + Servers`; supported values are `Off`, `Hosts Only`, and `Hosts + Servers`.
- `settings.autoServe: boolean` defaults to `true`.
- `settings.autoClean: boolean` defaults to `true`.
- `settings.autoUnpackDelivery: boolean` defaults to `false`.

`ProfileService.Load` only accepts saved setting values whose types match current defaults. Existing `music`, `sound`, and `reducedMotion` booleans are preserved.

## Behavioral migration
Older saves may have received a daily reward automatically on their previous login. The new `lastDailyClaimDay` begins unset, so each migrated player can claim once after this update. This is intentional and avoids withholding a reward during rollout. Challenge claim flags, streak, inventory, staff, furniture placements, equipment, monetization, code redemption, and feature data are untouched.

## Runtime-only data
Staff task, target, and presentation state live in `StaffService` and model attributes. They are never written into profile data.
