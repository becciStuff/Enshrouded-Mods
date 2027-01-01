# Functional Embervale

<img src="mod-icon.png" alt="Functional Embervale logo" width="128">

**Give decoration a purpose.**

Functional Embervale adds functional and magical storage versions of existing Enshrouded furniture, using the original models without replacing or modifying the original decorative items.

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

Each family has Functional and Magical storage variants with 24, 32, 40 and 56 slots.

## Getting started

1. Install Kiln and the Functional Embervale mod package using the [Kiln documentation](https://frostdev.io/kiln/). This preview was developed and tested against Kiln 0.2.0-dev.33.45; compatibility with other versions has not been established.
2. Craft the Furniture Workbench through the Carpenter.
3. Unlock the original decorative furniture recipe through normal game progression.
4. At the new workbench, select the furniture category and craft its Functional version. The Magical section provides recipes for enchanting the corresponding functional item.
5. Place the furniture and use it as storage. Enchant or enlarge placed storage using the native upgrade interactions.

Magical storage makes materials available for crafting and supports area deposit. Both variants retain the original furniture appearance.

## Crafting costs and configuration

By default, crafting functional furniture requires the original decorative item plus the materials for an equivalent vanilla storage chest. The server configuration option `RequireOriginalFurniture` can be disabled to remove the decorative-item requirement. Construction and upgrade costs are derived from equivalent vanilla storage recipes.

## Testing and limitations

This is a community preview, not a final production release. **Back up your world before trying it.** All 40 furniture models were placed successfully during development testing. The final v0.2.0 build passed all four automated runtime tests (4 passed, 0 failed, 0 skipped). Representative manual storage, enlargement and magical upgrade tests also passed. Not every variant or upgrade path has been individually exercised by hand.

The workbench layout, description and custom mod icon have been verified in-game.

Magical furniture currently uses the same model as ordinary furniture. The workbench appearance and additional decorative functionality are candidates for future development. Barrels and crates are not included in this preview; two Boreal Wood sideboard catalogue entries without matching vanilla recipes remain under investigation.

## Troubleshooting

If yellow new-recipe diamonds persist after viewing recipes, completely close and restart Enshrouded. This resolved the notification behaviour during v0.2.0 testing.

For users of pre-release development builds: the mod identifier and generated recipe references changed when Functional Furniture was renamed to Functional Embervale. Do not assume existing mod-added furniture is compatible with the new build. Back up your world before migrating.

Please report issues with your game and Kiln versions, the furniture name, steps to reproduce and relevant logs.

See [release notes](RELEASE-NOTES.md) for the preview scope.
