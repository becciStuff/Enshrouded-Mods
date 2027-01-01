# Release notes

## v0.2.0 — community preview

First community preview of Functional Embervale.

**Name Change**
Change of name from *Functional Furniture* to *Functional Embervale*

### Features

- 40 decorative furniture families: 12 cabinets, 10 cupboards, 5 sideboards, 12 shelves and 1 closet.
- Functional and Magical storage variants with 24, 32, 40 and 56 slots.
- Native storage enlargement and enchanting interactions.
- Magical storage supports crafting stock and area deposit.
- Dedicated Functional Furniture Workbench, available through the Carpenter.
- Workbench recipes grouped by furniture category, with separate Functional and Magical headings and consistent collection ordering.
- Original decorative items remain available.
- Crafting costs follow equivalent vanilla chest recipes; optional original-furniture requirement through server configuration.
- Recipe unlock requirements inherited from the original decorative furniture recipes.

### Development verification

- All 40 furniture models placed successfully.
- Four automated runtime tests passed on development build 0.1.49: registration, native upgrade recipes and prices, workbench prices and unlocks, and placed storage templates.
- Representative manual functionality testing completed; individual manual coverage was not recorded for every family.
- Revised workbench ordering and headings verified in-game without build warnings.
- Developed against Kiln SDK 0.2.0-dev.33.45.

Final v0.2.0 package verification is a separate release step.

### Known limitations and future work

- Functional and Magical furniture share the same visual models.
- Barrels, crates and other decorative interactions are outside this preview.
- Two Boreal Wood sideboard catalogue entries remain under investigation.
- Compatibility with other Kiln versions and other mods has not been comprehensively tested.

Back up your world before testing. Feedback and reproducible bug reports are welcome.
