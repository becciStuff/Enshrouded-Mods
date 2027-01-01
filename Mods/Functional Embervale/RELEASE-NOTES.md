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
- Representative manual storage, enlargement and magical upgrade tests passed on v0.2.0. Individual manual coverage was not recorded for every family or upgrade path.
- Workbench ordering, headings, description and custom mod icon verified in-game.
- Persistent yellow new-recipe diamonds resolved after restarting Enshrouded.
- Developed and tested against Kiln 0.2.0-dev.33.45.

### Known limitations and future work

- Functional and Magical furniture share the same visual models.
- Barrels, crates and other decorative interactions are outside this preview.
- Two Boreal Wood sideboard catalogue entries remain under investigation.
- Compatibility with other Kiln versions and other mods has not been comprehensively tested.

### Troubleshooting

If yellow new-recipe diamonds persist after viewing recipes, completely close and restart Enshrouded.

**Back up your world before testing.** Feedback and reproducible bug reports are welcome.
