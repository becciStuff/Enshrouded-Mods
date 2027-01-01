# Release notes

## v0.2.0 — Community Alpha Preview

First community preview of Functional Embervale.

### Name change

Renamed from *Functional Furniture* to *Functional Embervale*. The mod identifier and generated recipe references have changed. Existing mod-added furniture from earlier development builds should not be assumed compatible.

### Features

- 40 decorative furniture families: 12 cabinets, 10 cupboards, 5 sideboards, 12 shelves and 1 closet.
- Functional and Magical storage variants with 24, 32, 40 and 56 slots.
- Native storage enlargement and enchanting interactions.
- Magical storage supports crafting stock and area deposit.
- Dedicated Furniture Workbench, available through the Carpenter, with an in-game description.
- Workbench recipes grouped by furniture category, with separate Functional and Magical headings and consistent collection ordering.
- Original decorative items remain unchanged and available.
- Crafting costs follow equivalent vanilla chest recipes; optional original-furniture requirement through server configuration.
- Recipe unlock requirements inherited from the original decorative furniture recipes.
- Custom Functional Embervale mod icon.

### Release verification

- All 40 furniture models placed successfully during development testing.
- Final v0.2.0 automated runtime tests: **4 passed, 0 failed, 0 skipped**.
  - Furniture variant registration.
  - Native upgrade recipe outputs and prices.
  - Workbench prices and unlocks.
  - Placed storage template definitions.
- Representative manual storage, enlargement and magical upgrade tests passed on v0.2.0. Individual manual coverage was tested for every family or upgrade path.
- Workbench ordering, headings, description and custom mod icon verified in-game.
- Developed and tested against Kiln 0.2.0-dev.33.45.
- Tested against Kiln 0.2.0-dev.33.47.

### Known limitations and future work

- Functional and Magical furniture share the same visual models.
- Barrels, crates and other decorative interactions are outside this preview.
- Two Boreal Wood sideboard catalogue entries remain under investigation.
- Compatibility with other Kiln versions below Kiln 0.2.0-dev.33.45 has not been tested
- Tried with the following mods, but others might have issues (report if have issues)
  - Auto Doors
  - Chest Storage Sizes
  - Coordinates & Auto Markers
  - Crafting Atlas (items do not appear because not offical - but doesn't break)
  - Cross-Base Storage
  - Enteral Arcana Arrows
  - Grimoire - Spells and Arrows Slots
  - HD Map and Minimap
  - Kindred Flame
  - Magic Stations
  - Material Replacer
  - More Spells
  - Move Full Chests (This doesn't work for these items, will look at seeing if can be included but later)
  - Prop Organizer (appears to work for some of the items but not all of them - look at it later)
  - Quick Stack Range
  - Radiance - Player Light Source
  - Reward Overhaul
  - Station Auto Deposit
  - Streamlined Logistics
  - The Worst Map Mod
  - Town Portals

### Troubleshooting

**AGAIN - Back up your world before testing!** Feedback and reproducible bug reports are welcome.
