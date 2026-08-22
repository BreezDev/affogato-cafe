# Curated visual asset options

The patch itself is self-contained and does **not** runtime-load public models.
That is intentional: Creator Store models can include scripts, and a production
game should not silently execute third-party code.

The current generated art pass is designed to work immediately after Rojo sync.
If you want to replace procedural geometry with authored meshes later, these are
the strongest options I found:

## Food
### Polygon Food Pack
Creator Store asset: 84438691886171
- 241 models
- 21 Bread & Bakery
- 33 Cakes & Sweets
- 9 Drinks & Cups
- 19 Serving & Packaging
- Best single candidate for replacing tray/display food.

## Nature / landscaping
### Low-Poly Nature Pack - Trees, Foliage, Rocks
Creator Store asset: 105436332734688
- 24 models
- Trees, bushes, flowers, rocks, pond/ground detail
- Listing says no scripts
- Good fit for the cute town aesthetic.

### Low Poly Simulator Pack
Creator Store asset: 120589416551083
- 97 MeshParts
- Stylized trees, props, coins/crystals, environment pieces
- Useful for secondary decorative landmarks.

### Low Poly Asset Pack
Creator Store asset: 7436760067
- Free
- Trees, bushes, mushrooms, hills, fountains and shop pieces
- Older pack, but useful as a free fallback.

## Important import rule
Do not runtime-load these asset IDs from gameplay code. Import them in Studio,
inspect the model, delete/disable any scripts, and move only clean visual
MeshParts/Models into:

ServerStorage/
  AffogatoAssets/
    Food/
    Nature/
    Furniture/
    Town/
    Equipment/

Then clone from that trusted folder in WorldService or a dedicated visual asset
service.

The current patch does not depend on any of these assets.
