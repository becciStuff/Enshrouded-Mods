# Functional Furniture — Design and Development

**Game:** Enshrouded  
**Modding framework:** Kiln  
**Status:** Working 0.1.4 Furniture Workbench, decorative conversion and native enchanting; configuration, progression and multiplayer checks outstanding

## 1. Purpose

Make decorative furniture genuinely useful rather than purely ornamental. Cabinets, cupboards, chests of drawers, wardrobes and shelves should provide storage appropriate to their appearance and purpose. The mod should fit normal gameplay and progression rather than act as a cheat or simply replace every chest with unlimited storage.

## 2. Agreed design direction

- Create independent, craftable functional variants of existing furniture.
- Reuse existing furniture models wherever possible, avoiding unnecessary custom modelling and textures.
- Leave the original decorative items and already placed furniture unchanged.
- Give functional variants their own identities, recipes and storage capacities.
- Start with one working cabinet before expanding the range.
- Ordinary storage should be the starting point; magical storage should be an earned upgrade.

This approach preserves decorative choices and reduces the risk of interfering with existing builds or other mods.

## 3. First prototype — Large Carved Wooden Cabinet

| Property | Verified configuration (0.1.1) |
|---|---|
| Furniture | Large Carved Wooden Cabinet |
| Existing item identifier | `Prop_Decoration_T1_Cabinet_Carved_Wooden_Large` |
| Catalog item ID | `0x0cec0696` |
| Catalog GUID | `821ff404-a3f1-40b0-9003-e2dc1a536cee` |
| Catalog kind | `BuildTools` |
| Furniture template (candidate) | `Base_Furniture_Decorative_Cabinets` |
| Template ID | `0x2f445cdd` |
| Template GUID | `34387a21-8baf-4c7a-8d8a-4a9220b74ed9` |
| Functional block | Independent `ContainerBlock` |
| Capacity | 48 inventory slots |
| Storage type | Standard, non-magical |
| Proposed visual inheritance | `Visual.Like = Prop_Decoration_T1_Cabinet_Carved_Wooden_Large` |
| Minimum Kiln release for non-chest visual inheritance | `0.2.0-dev.33.41` (mod API `0.2.81`) |
| Crafting stock | `false` |
| Lid movement | Disabled (`Lid.Moves = false`) |
| Inventory window title | Large Carved Wooden Cabinet |
| Crafting | Carpenter (`0xbddd74e6`); 10 Wood Logs, 4 Nails and 10 String; sheltered bed required |
| Functional name | Large Carved Wooden Cabinet (Functional) |
| Rarity | Rare (blue) |

Catalog item and candidate template identifiers and item kind were verified on 31 December 2026 using Kiln 0.2.0-dev.33.45 and the current local client catalog. The template is in the Prop family and exposes model and static collider components. The catalog does not establish a direct item-to-template relationship. The container configuration built, passed lint (0 errors, 0 warnings; licence info only), packaged and worked in-game on Kiln 0.2.0-dev.33.45. Baseline commit: `8baf97c`.

### Prototype acceptance criteria

- [x] Functional cabinet is separately craftable and placeable.
- [x] Correct cabinet model renders in-game.
- [x] Collision and interaction area suit the cabinet rather than the underlying chest.
- [x] Inventory opens and provides 48 usable slots.
- [x] Items can be deposited and retrieved, and survive saving and reloading.
- [x] Cabinet does not perform an inappropriate chest lid animation.
- [x] Original decorative cabinet remains available and unchanged.
- [x] Standard cabinet does not supply crafting stations as magical storage.
- [ ] Behaviour is verified in multiplayer, including shared access and inventory persistence.
- [x] Placement, dismantling and handling of stored contents are tested to prevent item loss.

Single-player results reported by Becci on 31 December 2026: Carpenter recipe and costs, placement, collision, interaction, 48 slots, deposit/retrieval, save/reload, safe pickup/dismantling, original furniture unchanged and no crafting stock all passed. Screenshots also show decorative objects on shelves, custom naming and pickup blocked while storage contains items. Multiplayer is deferred until Gemma is available.

### Agreed 0.1.1 refinements (verified)

- Name: Large Carved Wooden Cabinet (Functional).
- Rarity: Rare (blue).
- Recipe: retain 10 Wood Logs and 4 Nails; add 10 String.
- Require the Carpenter to have a sheltered bed. Verified in-game; the recipe displays Carpenter / Sheltered Bed.
- Rebuild, lint, package and retest the changed properties: passed.

Version 0.1.1 commit: `3cb915f`. All seven reported refinement tests passed: name, recipe, Rare quality in crafting menu and crafted item, sheltered bed requirement, existing cabinet contents preserved, and 48 non-magical slots. Lint: zero errors and warnings, one licence information notice. Build and package succeeded. The screenshots confirm blue rarity and the recipe requirements; the long name appears clipped in the tooltip.

Reusable verified JSON properties (Kiln 0.2.0-dev.33.45):

```json
"tweak": { "rarity": "Rare", "generateRarity": false }
```

Within the Carpenter recipe, `"sheltered": true` produces the Sheltered Bed requirement. String identifier: `Material_T1_String` (`0x18feb214`). Preserve the existing block identity when updating.

Future enhancement: investigate configurable crafting costs; keep fixed for the PoC.

## 4. Technical investigation and blockers

Current Kiln documentation supports independent containers borrowing the appearance and collision of non-chest furniture through `Visual.Like`. This is the preferred prototype approach. The JSON form is `"visual": { "like": "Prop_Decoration_T1_Cabinet_Carved_Wooden_Large" }` (no `item:` prefix). The specific cabinet donor worked in the 0.1.0 in-game test.

Sources checked 31 December 2026: [World Blocks API](https://frostdev.io/kiln/api/modding/world-blocks.html) and [Kiln 33.41 release notes](https://frostdev.io/kiln/announcements/dev-33-41).

### Rendering

The 33.41 release notes document removal of incompatible starter animations when replacing container models. The earlier rendering blocker is therefore addressed by a documented mechanism; cabinet rendering passed the 0.1.0 in-game test. The preferred `Visual.Like` route also documents a non-moving lid for non-chest donors.

### Collision

`Visual.Model` alone retains the starter collision. Since 33.41, `Visual.Like` supports non-chest donors; the current World Blocks reference documents inheritance of their collision. This provides a route around the original small-chest collision blocker. Physical collision, placement and interaction hitbox passed the reported 0.1.0 in-game tests.

### Other open technical questions

- Can furniture-specific interaction points and bounds be defined?
- Can storage be restricted to particular item categories? Deferred until stable Kiln 1.0 and migration testing; see Section 5.
- Can an existing placed container be upgraded without losing its inventory? Verified for the cabinet in 0.1.3 single-player testing; multiplayer remains open.
- Can magical crafting access and quick-stack behaviour be configured independently?
- Can stored contents drive visible model changes, and how would these changes synchronise in multiplayer?
- Are custom models necessary for later visual-content features?

Earlier discussions mentioned custom names, quick-stack and possible comfort bonuses. These remain candidates for investigation, not confirmed requirements or verified API capabilities.

## 5. Future furniture range

The following is an exploratory list. Only the large cabinet's 48-slot capacity was selected for the initial prototype. Other capacities are illustrative and should be balanced against vanilla storage and progression.

| Furniture | Intended use | Suggested slots |
|---|---|---:|
| Small cupboard | General storage | 16 |
| Large carved cabinet | General storage | 48 |
| Chest of drawers | Clothing and armour | TBD |
| Bookshelf / bookcase | Books and scrolls | 24 |
| Wardrobe | Clothing and armour | 48 |
| Potion rack / alchemist's cabinet | Potions and alchemy ingredients | 16 |
| Kitchen cupboard | Food and cooking ingredients | 32 |
| Bedside cabinet | Small personal inventory | TBD |
| Decorative shelves | Display and specialised storage | TBD |

Storage capacity should reflect furniture size and progression. The intended uses above do not currently imply enforced item restrictions.

### Specialised storage restrictions — incomplete / deferred

Desired feature: restrict placed furniture to appropriate item categories or specific item IDs (for example, bookcases accepting books and scrolls, and potion cabinets accepting potions).

Investigation on 31 December 2026 using the installed Kiln 33.45 SDK confirmed that `StorageFilter` supports categories, item IDs and catalogue-based predicates, with native inventory transaction filtering for player storage. No supported way to attach this filter to placed furniture containers has been established. Catalogue inspection did not identify an applicable inventory filter field.

KilnBot confirmed that container blocks support `accepts` in JSON from Kiln 1.0 (reported beta 1.0.2-beta.1). Examples: `{ "where": { "equipSlot": "ring" } }`, `"game:consumable_potion_*"`, and `{ "where": { "equipSlot": "spell" } }`. Lists are supported; books require explicit item IDs. KilnBot reports filtering covers dragging, swaps, move all, quick-stack and area deposits; without the mod, containers accept anything. This is not yet tested by us. Becci decided to remain on 33.x until 1.0 is stable; no beta dependency. Back up worlds and verify migration and handling of existing nonmatching contents before enabling restrictions. When resumed, verify manual transfers, quick-stack and area deposit where applicable, including safe rejection of unsuitable items.

This feature is not a blocker for expanding general-purpose functional furniture. No filtering workaround has been approved or implemented.

## 6. Magical furniture and enchanting

The preferred longer-term design is to allow ordinary functional furniture to be upgraded or enchanted into magical storage, rather than make every cabinet magical by default.

The magical version is an upgrade of the functional cabinet, not a replacement for the original decorative furniture. Magical variants should ideally behave like the game's magical chests, allowing crafting stations to use stored materials. Appropriate materials, progression requirements and recipes should make this an earned improvement.

The installed 33.45 SDK documents `UpgradeStorage` through `PropBlock.TweakPlaced`, replacing a chest with the upgrade target. This mechanism is implemented and verified for the cabinet in 0.1.3 single-player testing.

### Version 0.1.2 — independently craftable magical cabinet (verified)

Implementation commit: `82675e4`. Kiln 33.45 lint passed (0 errors, 0 warnings, licence info only), build and packaging succeeded. All ten single-player tests passed: both variants at Carpenter, Epic rarity, correct recipe, sheltered bed, crafting and placement, 48 slots, crafting stock access, area deposit, save/reload persistence, and existing functional cabinet contents preserved.

Agreed magical configuration: same cabinet model, 48 slots, Epic (purple), `craftingStock: true`, `areaDeposit: true`, no lid movement, Carpenter with sheltered bed. Recipe: one functional cabinet, 10 Shroud Particles (`Material_T3_Fog_Essence02_ShroudFragment`), one Alchemical Base (`Material_T3_Alchemical_Base`). Native in-place enchanting is the next investigation; the independent crafting recipe is already verified. The intended enchantment recipe uses the same magical materials without consuming a separate cabinet item. Multiplayer and inventory preservation during enchanting remain unverified.

Registered identities from the 0.1.2 runtime:

| Identity | Functional | Magical |
|---|---|---|
| Item ID | `0xfcf7ab5c` | `0x58b68c20` |
| Item GUID | `b397bd34-6af0-5b77-8e91-6f7c1d405790` | `7bcaf3a1-2ffe-5c39-8225-0742956ec6cb` |
| Placed entity GUID | `0807be1f-9a6e-5445-beb9-25b881844e17` | `9a0dda00-bd5e-5946-8a5f-ae5115898437` |
| Crafting recipe ID | `0x02811481` | `0x29340c66` |
| Crafting recipe GUID | `91b7290b-df58-54e5-abbd-fdd96782e348` | `b83d3ca2-fa39-5fb0-b463-63d3e56b2aa1` |

The functional identities match the 0.1.1 runtime. The magical crafting recipe resolves the custom functional item correctly. Stability beyond these builds is not established. The separate native enchantment recipe was subsequently registered in 0.1.3; see below.

### Version 0.1.3 — native in-place enchanting (verified)

Implementation commit: `01152d6`. Kiln 33.45 lint passed with zero errors and warnings (licence info only); build and packaging succeeded. No additional C# was required.

The standalone recipe `large-carved-cabinet-enchant` registers on client and server at workshop `0xfd28ca06`, with ID `0x7f0e4ac9` and GUID `399dfdce-283f-51ef-bbe9-e2e83acbd6ed`. It requires 10 Shroud Particles and one Alchemical Base, outputs the magical cabinet, and has no separate cabinet input. All four earlier item/recipe identities remained unchanged in the 0.1.3 registration output.

Verified ordinary cabinet configuration:

```json
"tweakPlaced": {
  "UpgradeStorage.enchantConfig.recipeReference": "399dfdce-283f-51ef-bbe9-e2e83acbd6ed",
  "UpgradeStorage.enchantConfig.upgradedEntityTemplate": "9a0dda00-bd5e-5946-8a5f-ae5115898437",
  "UpgradeStorage.increaseSizeConfig.recipeReference": "00000000-0000-0000-0000-000000000000",
  "UpgradeStorage.increaseSizeConfig.upgradedEntityTemplate": "00000000-0000-0000-0000-000000000000"
}
```

The initial enchant-only configuration inherited the donor chest's enlargement upgrade: clicking Enlarge transformed the cabinet into a Medium Chest. Clearing both enlargement references with all-zero GUIDs resolved this bug. The magical cabinet has no `tweakPlaced` upgrade configuration.

All six final single-player checks reported passed by Becci:

- [x] Functional cabinet no longer displays Enlarge.
- [x] Functional cabinet still displays Enchant.
- [x] Enchanting retains cabinet appearance.
- [x] Stored items survive enchantment.
- [x] Magical cabinet displays neither Enlarge nor Enchant.
- [x] Magical storage remains accessible for crafting.

Remaining checks: save/reload after in-place enchanting, exact material consumption, custom name preservation and multiplayer. The independent magical crafting route remains available. GUID references and empty GUID clearing are verified for this configuration on 33.45; compatibility with earlier versions and other furniture donors is not established.

### Inspect generated mod identities (verified)

After loading the mod in the game, run the following read-only PowerShell command to retrieve only Functional Furniture's registered content definitions:

```powershell
(Get-Content "G:\SteamLibrary\steamapps\common\Enshrouded\kiln\state\content-definitions.json" -Raw | ConvertFrom-Json).definitions | Where-Object { $_.mod -eq 'becci-functional-furniture' } | ConvertTo-Json -Depth 20
```

Adjust the installation path on other machines. Verified with 0.1.1 and Kiln 33.45: the output includes item and recipe GUIDs and IDs, and the placed entity GUID under `definition.refs.equipment.placedEntity`. This is useful for investigating native enchantment references. The identities remained unchanged through the observed 0.1.3 registration, and direct GUID references in `tweakPlaced` worked in-game. Stability across future builds remains unverified.

Open decisions:

- Verify save/reload, exact material consumption and custom name preservation after native enchanting.
- Verify multiplayer enchanting and shared inventory preservation.
- Review progression and unlock conditions for future furniture upgrades; the initial native recipe is registered with always unlock.
- Whether future magical variants change appearance or capacity; the initial magical cabinet retains both.
- Exact scope of crafting access and quick-stack behaviour.

Cross-base shared storage is not an established requirement of this mod and is not assumed to follow from magical storage.

### Magical appearance — deferred enhancement

- [ ] Investigate distinctive magical materials, textures, subtle enchanted markings (such as softly glowing runes) or restrained magical effects on enchanted cabinets and other magical furniture.
- Prefer reusing vanilla magical chest effects or materials where supported; preserve the original furniture model and decorative character. Avoid extravagant dragon-like styling and excessive particle effects. Verify performance, persistence and multiplayer appearance before wider use.

No visual implementation or supported mechanism has yet been established.

## 6A. Furniture Workbench and conversion — version 0.1.4 (verified)

The pushed 0.1.4 project retains Kiln SDK 0.2.0-dev.33.45. The workbench uses the BecciSigns-style carpenter station with `ownWorkshop: true`, workbench menu inheritance and Functional and Magical tabs. The Carpenter crafts it for five Wood Logs (provisional cost), with a sheltered bed requirement. Vanilla decorative recipes remain unchanged.

| Recipe | Station | Inputs |
|---|---|---|
| Furniture Workbench | Carpenter | 5 Wood Logs |
| Functional cabinet | Furniture Workbench | 1 original Large Carved Wooden Cabinet, 5 Wood Logs, 2 Nails, 10 String |
| Magical cabinet | Furniture Workbench | 1 functional cabinet, 10 Shroud Particles, 1 Alchemical Base |
| In-place enchanting | Existing native upgrade workshop | 10 Shroud Particles, 1 Alchemical Base |

Both conversion recipes explicitly specify `seconds: 1` and matching `menuKey` values. Runtime testing initially failed because custom workshops cannot inherit vanilla recipe crafting times; the missing recipes also produced a menu lookup error. Lint had not detected this. Adding explicit crafting times resolved the reported runtime errors. The inherited `sheltered: true` setting incorrectly displayed a Sheltered Bed requirement for the workbench itself; the pushed JSON removes it from both conversion recipes while retaining it for the Carpenter's workbench recipe. Existing container block keys and enchantment GUID references remain unchanged in source; runtime identity reinspection is not yet recorded.

Lint passed with zero errors and warnings (licence information only); Release packaging built successfully. Becci reported all ten single-player acceptance tests passed:

- [x] No Functional Furniture runtime errors.
- [x] Furniture Workbench appears at Carpenter.
- [x] Original decorative cabinet remains craftable at Carpenter.
- [x] Workbench can be crafted, placed and opened.
- [x] Functional and Magical categories appear correctly.
- [x] Functional recipe requires the original cabinet and additional materials.
- [x] Functional cabinet can be crafted.
- [x] Magical cabinet can be crafted at the workbench.
- [x] Native in-place enchanting still works.
- [x] Previously placed cabinets retain stored items.

### Workbench appearance — deferred enhancement

- [ ] Investigate a distinctive new Furniture Workbench model, preferably reusing a suitable existing game model before considering custom modelling. Retain the working Decorative Bench appearance until a replacement is proven. Verify collision, placement, interaction and icon.

## 7. Furniture that visibly reflects its contents

A longer-term idea is for furniture to look occupied according to what it contains. An empty bookshelf might have empty shelves, then gradually show books and scrolls as items are added. Potion racks could display bottles, and kitchen cupboards could show appropriate kitchen items.

This would make furniture useful both mechanically and visually. It is not part of the first cabinet prototype.

Investigate whether Kiln can react to inventory changes and control visible meshes, model variants or attachments. Determine how visual states persist and synchronise, and whether frequent changes affect performance. Custom models or additional assets may be considered if existing assets are insufficient.

No inventory-driven visual implementation has been demonstrated. The number of visual states, item-to-visual mapping and update mechanism remain undecided.

## 8. Proposed development sequence

### Phase 1 — Resolve technical feasibility

- [x] Recheck current Kiln documentation and the earlier rendering issue; non-chest `Visual.Like` is documented from 33.41.
- [x] Verify catalog identifiers and container/model configuration at the catalog and design level; build and runtime validation passed for 0.1.0.
- [x] Identify documented cabinet collision inheritance via `Visual.Like`.
- [x] Verify physical collision, placement bounds and interaction hitbox in-game.

### Phase 2 — Minimum working cabinet

- [x] Create the independent 48-slot non-magical cabinet and recipe. (0.1.0 baseline and 0.1.1 refinements verified.)
- [ ] Test against the prototype acceptance criteria in Section 3. (Single-player and 0.1.1 refinements passed; multiplayer deferred.)
- [x] Document the required Kiln version and any remaining limitations. (33.45 tested; 33.41 documented minimum for non-chest visual inheritance only; full 0.1.1 compatibility on earlier versions untested. Multiplayer deferred.)

### Phase 3 — Expand furniture range

Agreed prerequisite: establish the furniture construction process using the existing cabinet before expanding the catalogue.

- [x] Create a dedicated Furniture Workbench using the existing Decorative Bench model and proven BecciSigns workshop approach. Carpenter recipe, crafting, placement, interaction and menu verified in 0.1.4; alternative model deferred (Section 6A).
- [x] Move functional and magical crafting recipes to the Furniture Workbench; organise menu categories and preserve native in-place enchanting and existing storage. Verified in 0.1.4; source identity keys unchanged.
- [x] Implement decorative-to-functional conversion requiring the original decorative item plus additional materials by default (verified in 0.1.4).
- [ ] Investigate and implement configurable costs and an option to omit the decorative ingredient; keep magical crafting and enchanting material costs consistent. Configuration mechanism and final balance remain undecided.
- [ ] Investigate whether Kiln can inherit or reproduce the original decorative furniture recipe's unlock conditions for its functional and magical conversion recipes. Avoid showing conversion recipes before the original furniture is unlocked, where supported. Verify that disabling the decorative ingredient through configuration does not bypass vanilla progression; preserve equivalent unlock requirements independently of ingredient costs. Leave vanilla recipes unchanged.
- [x] Verify the construction process and existing storage behaviour in single-player (all ten 0.1.4 tests passed; multiplayer remains outstanding).

- [ ] Select the next furniture types after the cabinet works reliably.
- [ ] Balance recipes, capacities and progression.
- [ ] Investigate specialised storage without committing to restrictions prematurely. (Deferred until stable Kiln 1.0 and migration testing; see Section 5. Does not block furniture expansion.)

### Phase 4 — Magical upgrades

- [x] Investigate safe enchanting or upgrade mechanics. (Native in-place enchanting and inherited enlargement fix verified in 0.1.3.)
- [ ] Verify crafting access and inventory preservation. (Single-player enchanting passed; further upgrade checks and multiplayer outstanding.)
- [ ] Balance upgrade materials and unlock requirements.
- [ ] Investigate subtle magical materials, markings or visual effects for enchanted furniture (deferred; see Section 6).

### Phase 5 — Visual contents (exploratory)

- [ ] Establish whether inventory-driven visual states are supported.
- [ ] Prototype one bookshelf or potion rack.
- [ ] Verify persistence, multiplayer synchronisation and performance before expanding.

## 9. Scope and current status

The immediate objective is one reliable functional cabinet, not the complete furniture range. The historical rendering and collision blockers now have documented API mechanisms. The 0.1.0 through 0.1.4 implementations passed their reported single-player tests. The Furniture Workbench and decorative conversion are verified; configurable costs and unlock conditions remain outstanding. Native enchanting works; further upgrade checks and multiplayer remain outstanding.

This document consolidates earlier Functional Furniture discussions and the recovered design notes. It excludes Kiln updater development and unrelated mods. The development phases and additional acceptance checks are proposed planning aids; they do not represent completed work or approved expansion of the initial prototype. The relevant Kiln documentation and 33.41 release notes were rechecked on 31 December 2026; single-player in-game validation was completed on the same date. The minimum documented feature version is 33.41; the actual PoC was built and tested with 33.45, not 33.41.
