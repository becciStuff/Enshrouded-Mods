# Functional Embervale

Give your decorative furniture a purpose! Functional Embervale adds usable storage versions of existing Enshrouded furniture without replacing the original decorative items.

> [!WARNING]
> **This is a Community Alpha Preview. Back up your world before using this mod.**

## v0.2.0 — community preview

40 furniture families are included:

| Category | Families |
| --- | ---: |
| Cabinets | 12 |
| Cupboards | 10 |
| Sideboards | 5 |
| Shelves | 12 |
| Closets | 1 |
| Total | 40 |

Each family has ordinary and magical storage variants with 24, 32, 40 and 56 slots.

## Getting started

1. Install Kiln and the Functional Embervale mod package using the [Kiln documentation](https://frostdev.io/kiln/). This preview was developed against Kiln SDK 0.2.0-dev.33.45; compatibility with other versions has not been established, but should work with later versions.
2. Craft the Functional Furniture Workbench through the Carpenter.
3. Unlock the original decorative furniture recipe through normal game progression.
4. At the new workbench, select the furniture category and craft its Functional version. The Magical section lets you enchant the corresponding functional item.
5. Place the furniture and use it as storage. Enchant or enlarge placed storage using the native upgrade interactions.

Magical storage makes materials available for crafting and supports area deposit. Both variants retain the original furniture appearance.

## Crafting costs and configuration

By default, converting furniture requires the original decorative item plus the materials for an equivalent vanilla storage chest. The server configuration option `RequireOriginalFurniture` can be disabled to remove the decorative-item requirement. Construction and upgrade costs are derived from equivalent vanilla storage recipes.

## Testing and limitations

This is a community preview, not a final production release. **Back up your world before trying it**. All 40 furniture models have been placed successfully in development testing. The four automated runtime tests passed on development build 0.1.49, and representative manual functionality testing was completed. Not every variant or upgrade path has been individually exercised by hand. The revised workbench layout was subsequently verified in-game.

Magical furniture currently uses the same model as ordinary furniture. The workbench appearance and additional decorative functionality are candidates for future development. Barrels and crates are not included in this preview; two Boreal Wood sideboard catalogue entries without matching vanilla recipes remain under investigation.

Please report issues with your game and Kiln versions, the furniture name, steps to reproduce and relevant logs.

See [release notes](RELEASE-NOTES.md) for the preview scope.
