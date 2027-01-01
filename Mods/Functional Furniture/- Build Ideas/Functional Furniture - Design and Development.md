# Functional Furniture — Design and Development

**Game:** Enshrouded  
**Modding framework:** Kiln  
**Status:** Development version 0.1.25; reference cabinet progression and first two automatically generated furniture families reported working in single-player. Wider expansion, existing capacity migration, unlock inheritance and multiplayer remain outstanding.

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

Adjust the installation path on other machines. Verified with 0.1.1 and Kiln 33.45: the output includes item and recipe GUIDs and IDs, and the placed entity GUID under `definition.refs.equipment.placedEntity`. This is useful for investigating native enchantment references. The identities remained unchanged through the observed 0.1.3 registration, and direct GUID references in `tweakPlaced` worked in-game. The 0.1.5 modular refactor also preserved all twelve recorded cabinet and enchantment identities; see Section 6B. Stability across subsequent builds remains unverified.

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

## 6B. Modular JSON architecture — version 0.1.5 (verified)

Before expanding the 35-piece storage catalogue, split the original monolithic world.json into named blocks across files. This is a structural refactor only; no new gameplay, custom JSON loader, generator or C# implementation is required.

```text
Mods/Functional Furniture/
  blocks/
    workstations.json
    menus.json
    carved-wooden.json
```

| File | Responsibility |
|---|---|
| workstations.json | Physical Furniture Workbench, carpenter kind, own workshop and Carpenter crafting recipe; references furniture-menu by name. |
| menus.json | Named furniture-menu, workbench menu inheritance, Functional and Magical tabs and explicit recipe menu keys. |
| carved-wooden.json | Functional and magical large carved cabinet definitions, their embedded conversion recipes and standalone native enchanting recipe. |

The original world.json is removed. Future collection files (e.g. crude-wooden.json and polished-wooden.json) can follow the storage implementation checklist; exact grouping of future furniture remains open. A future magical-visuals.json may hold shared looks and VFX; it is not implemented.

### Named references and limitations

The exact release schema was retrieved from [Kiln v0.2.0-dev.33.45](https://raw.githubusercontent.com/Kiln-Team/kiln/v0.2.0-dev.33.45/schema/kiln-blocks.schema.json). It exposes standalone menus, looks, placements and comforts as reusable parts. Station menu accepts a named reference or inline menu; container visual uses visualRef, placement and comfort accept named references, and defaultLoot accepts a named loot table. Container recipes, lid settings, capacity, craftingStock and areaDeposit remain inline properties. No general container inheritance or include/extends mechanism is exposed by this schema; additional container properties are disallowed. Do not invent unsupported JSON properties or add a preprocessing system merely to remove duplication.

Minimal relationship example (fragments, not replacement files):

```json
{ "stations": { "furniture-workbench": { "name": "Furniture Workbench", "kind": "carpenter", "ownWorkshop": true, "menu": "furniture-menu" } } }
```

```json
{ "menus": { "furniture-menu": { "like": "workbench", "tabs": [{ "key": "functional", "name": "Functional", "sets": [{ "key": "functional-storage", "recipes": ["large-carved-cabinet"] }] }] } } }
```

The cabinet recipe references station furniture-workbench and menuKey large-carved-cabinet. The actual menu also retains the Magical tab and existing icon settings. Each actual file retains format: 1 and the schema declaration.

KilnBot guidance, 31 December 2026 (cross-file behaviour tested by us; other limits and error handling reported by KilnBot):

- Kiln reads JSON files directly in blocks/, not subfolders. Named block references work across files; they are not file imports.
- Keep block names unique across files and preserve existing names when moving definitions, because identities derive from names.
- Custom tabs require ownWorkshop: true; up to 15 tabs. The workshop lists its own recipes; a tabbed menu shows only the menuKey values explicitly listed.
- Register every new conversion recipe in the appropriate menu set and retain explicit crafting times (seconds: 1 in the existing conversions).
- Lint flags duplicate names. A JSON syntax error affects that file and dependent blocks, with the file identified in logs; failure isolation has not been tested by us.
- Shared looks and VFX may live in magical-visuals.json. The container schema also exposes light for persistent placed VFX, a candidate for future magical appearance investigation, not yet tested.

### Safe refactoring and expansion approach

Start with a clean Git working tree and known working commit (0.1.4 documentation baseline 58afebc). Split existing definitions programmatically rather than rewriting them, extract the inline menu into a named menu, replace the station menu with its reference, and remove the original file before linting to avoid duplicate definitions. Preserve all block names, recipe keys, GUID references, costs and storage settings. Increment the mod version, lint and package, back up the world before runtime testing, and compare registered identities with the earlier baseline. Git rollback restores source, not world data. Do not introduce gameplay changes during a structural refactor.

For future furniture, keep the physical station separate from menu organisation, define each furniture's variants and enchanting recipe in its collection file, add the conversion menu keys to menus.json, and verify identities and gameplay. Preserve vanilla decorative recipes and the agreed conversion/progression rules. Configurable costs and unlock inheritance remain separate outstanding tasks.

### 0.1.5 verification

Kiln 33.45 lint: zero errors, zero warnings, one existing licence information notice; packaging succeeded. Becci reported all nine single-player checks passed:

- [x] Game loads without Kiln errors.
- [x] Existing cabinets remain in place.
- [x] Existing cabinet contents are preserved.
- [x] Furniture Workbench opens correctly.
- [x] Functional and Magical tabs appear.
- [x] Functional cabinet can be crafted.
- [x] Magical cabinet can be crafted.
- [x] Native enchanting works and preserves contents.
- [x] Save and reload preserves furniture and contents.

Runtime content-definitions inspection confirmed all twelve previously recorded cabinet and enchanting identities match Section 6 exactly (both item IDs and GUIDs, both placed entity GUIDs, both crafting recipe IDs and GUIDs, and native enchant recipe ID and GUID). All seven item/recipe definitions registered on client and server. Workbench identities recorded for future comparison: item ID 0x9ada8bb4, item GUID 36e4e53e-2284-5467-af2e-96dd4fb5d1ce, placed entity GUID 447c33c3-59b7-5190-94e1-7e9c78c66994, recipe ID 0x92396337, recipe GUID 6776d1fd-c1f4-5279-a544-bcaed3551636. No earlier workbench identity comparison is claimed.

Multiplayer remains deferred. The save/reload regression passed, but exact enchanting material consumption and custom name preservation remain outstanding; do not mark those separately untested checks complete.

## 6C. Development deployment and hot-reload limitations (local 0.1.7–0.1.9 testing)

Tested with Kiln 0.2.0-dev.33.45. Direct development deployment and hot reload avoid the separate packaging/import cycle:

```powershell
& ".\Tools\Kiln CLI\kiln.exe" deploy ".\Mods\Functional Furniture" --server "G:\SteamLibrary\steamapps\common\Enshrouded" --reload
```

Reported single-player observations:

- C# reload, mod version updates, configurable recipe costs, new furniture registration and workshop menu updates worked.
- Changes to furniture definitions were not reflected in previously created furniture during hot reload. The scope of this limitation and behaviour after restart remain to be established.
- During 0.1.9 testing, adding native enchanting to the previously registered 16-slot Primitive Stone Shelf produced the error `templates becci-functional-furniture.primitive-stone-shelf.prop: no component UpgradeStorage`. Newly crafted shelves also lacked the Enchant button during that session.
- The shelf's enchanting recipe GUID (`65298239-2898-5f5e-831f-3f57816c063c`) and magical placed entity GUID (`4b2a9ab5-fdc3-5799-b6cc-b49c21533bf2`) were verified against runtime content definitions.
- After restarting the game, Becci reported that the Enchant button appeared. No change to the intended 16-slot capacity or enchanting references was required. KilnBot subsequently explained the cause (1 January 2027, 01:40): a placed object's template is built once per game start. Hot reload changes its values, but not its component composition. This explains why even newly crafted shelves used the existing template until restart.

| Change | Hot-reload support (KilnBot guidance) |
|---|---|
| New blocks | Applies on reload |
| Changed values on existing blocks | Applies on reload |
| Adding or removing an entire component (e.g. UpgradeStorage) on an already registered block | Requires game restart |
| Changing the starting look of an already registered block | Requires game restart |

KilnBot also reported that a clearer diagnostic message and documentation clarification are planned; no release or delivery date was promised. Our shelf test verifies the restart resolution, not every category in the table.

Use hot reload for routine development, but perform a full game restart before diagnosing structural template/component changes as unsupported. Craft and place fresh furniture when testing definition changes. Do not assume hot reload is sufficient for release acceptance or that existing placed furniture will migrate safely.

Remaining checks: actual shelf enchanting and material consumption, preservation of stored contents and appearance, 16-slot magical capacity, crafting stock and area deposit, absence of further upgrades, direct magical crafting, persistence and multiplayer. Existing furniture migration (especially capacity changes) remains unverified.

These observations describe local development testing, not a claim that versions 0.1.6–0.1.9 have been committed or released.

### Deployment automation — implemented, initial verification passed

Agreed 1 January 2027: increment the patch version in the mod's `.csproj` once before every development deployment, including small fixes. Verify the Game folder entry in Kiln's Mods list, not the older overridden package.

- [x] Review BecciSigns `build-mod.ps1` for reusable functionality.
- [x] Create reusable Kiln deployment mechanism in `Tools/Deploy-Mod.ps1`, tested with Windows PowerShell 5.1.
- [x] Automatically increment the patch version before each deployment.
- [x] Integrate with VS Code Tasks (`.vscode/tasks.json`).
- [x] Allow selection of the mod to deploy (static picker: Functional Furniture and BecciSigns; only Functional Furniture tested).
- [x] Report build output, deployment result and version; explicitly display the hot reload request.
- [ ] Verify standalone command-line invocation (implemented but not independently tested).
- [x] Verify version increments, deployment and hot reload in Functional Furniture.
- [ ] Verify failure handling and deployment of another mod.

Use Terminal > Run Task > Kiln: Deploy Mod, or Ctrl+Shift+B. Select the mod and confirm the game directory. The script calls Kiln deploy with --reload; no separate pack/import required. Two successful deployments incremented 0.1.11 to 0.1.12 and then 0.1.13, taking 4.1 and 3.4 seconds respectively. The Game folder entry displayed 0.1.13 in the running game. Source files verified on the pushed branch through commit 287fe75. Existing BecciSigns packaging script remains unchanged. The script retains the incremented version on deployment failure to avoid reusing a potentially partially deployed version; failure behaviour is untested. The Tools directory is ignored, so the script was explicitly force-staged; CLI binaries remain ignored. The task's default game path is Becci's local installation, editable at the prompt.

### Automatic recipe discovery — 0.1.11–0.1.13 progress

The pushed implementation through commit 287fe75 removes per-furniture C# mappings. It reads registered definitions owned by this mod, identifies Furniture Workbench conversion recipes whose output item's base matches an original decorative ingredient in the registered definition, and resolves the original recipe by output item, excluding custom recipe IDs. Missing or ambiguous original recipes and unsupported output quantities are skipped with warnings. Costs are applied only to discovered functional recipes, using the original recipe's live inputs, the configured percentage rounded up, and the optional decorative ingredient. The original relationship is derived from registered definitions rather than modified live inputs.

Initial hot-reload logs identified both the Large Carved Wooden Cabinet (original recipe 0x0f11b46a, functional 0x02811481) and Primitive Stone Shelf (original 0xc6102684, functional 0x66be8eb5), and reported both configured. Build succeeded. Subsequent 0.1.13 tests passed full restart at original-required/100%, live change to original-not-required/150%, and restart retaining those settings; both existing recipes showed expected rounded quantities and magical recipes were reported unchanged. In 0.1.14 the third furniture type, Carved Wooden Cabinet, was added through JSON and menu changes only and reported working. Missing/ambiguous recipe handling is implemented but not runtime-tested.

## 6D. Third furniture type and enchanting automation — 0.1.14–0.1.15

Carved Wooden Cabinet: 24 slots, original item `Prop_Decoration_T1_Cabinet_Carved_Wooden`, original recipe materials 3 Wood Logs and 1 Nail. Functional and magical variants and menu entries were added without C# changes. Deployment 0.1.14 succeeded and the new furniture was reported working.

Runtime registration confirmed all five definitions on client and server. Native enchant recipe GUID `c636282e-d5e5-55ca-80af-bd9f1855f190`; magical placed entity GUID `75880753-3880-5f6f-af9e-9c9bf665abfe`. Version 0.1.15 adds these references and clears both enlargement references. All seven single-player checks reported passed: Enchant present, Enlarge absent, appearance preserved, stored items preserved, 24 magical slots retained, crafting access, and no further Enchant or Enlarge buttons.

Next priority agreed with Becci: eliminate manual GUID extraction and two-stage deployment for each new furniture type. Investigate supported named references and deterministic identity generation in the exact Kiln 33.45 documentation/source before choosing an implementation. Target one JSON definition/menu update and one deployment, without per-item C# mappings. Preserve existing identities and upgrade behaviour; verify a new item and regress existing items. Supported mechanisms have now been identified; implementation and runtime verification remain outstanding. Structural changes to already registered templates still require a restart.

### Enchanting reference automation — investigation findings (1 January 2027)

KilnBot guidance (09:37), in response to our question about Kiln 0.2.0-dev.33.45:

- The magical placed entity reference accepts the full game template name, e.g. `becci-functional-furniture.carved-cabinet-magical.prop`, not the bare block name.
- The enchant recipe reference still requires a GUID; recipe names are not resolved by this field.
- The installed 33.45 SDK XML documents `BlockIds.Derive` and UUIDv5 identities based on mod, kind and name. KilnBot supplied the exact derivation inputs and namespace:

```csharp
BlockIds.Derive("becci-functional-furniture", "recipe", "recipes/carved-cabinet-enchant");
BlockIds.Derive("becci-functional-furniture", "template", "carved-cabinet-magical.prop");
```

UUIDv5 namespace: `6f6d2a44-53c1-5c52-9d51-0a3c6e1f2b77`; UTF-8 name text: `mod:kind:name`. A container with `was` derives from its old name; a recipe with explicit `identity` retains that identity. Do not rename or change existing identities.

Existing runtime reference values to verify against the derivation:

| Furniture block | Enchant recipe GUID | Magical placed template GUID |
|---|---|---|
| carved-cabinet | c636282e-d5e5-55ca-80af-bd9f1855f190 | 75880753-3880-5f6f-af9e-9c9bf665abfe |
| large-carved-cabinet | 399dfdce-283f-51ef-bbe9-e2e83acbd6ed | 9a0dda00-bd5e-5946-8a5f-ae5115898437 |
| primitive-stone-shelf | 65298239-2898-5f5e-831f-3f57816c063c | 4b2a9ab5-fdc3-5799-b6cc-b49c21533bf2 |

Proposed implementation: use native named template references and calculate recipe GUIDs before deployment, without new runtime C# or external dependencies. Review existing deployment and packaging paths before selecting the generation mechanism; release packages must work independently of the local VS Code task. Preserve zero enlargement references. Verify all six derived GUIDs against the recorded values, then test one new furniture type with one deployment, including native enchanting, stored contents, appearance, capacity, crafting access and regression of existing furniture. Agreed integration: the shared Tools/Deploy-Mod.ps1 invokes an optional Build/Prepare-Mod.ps1 in the selected mod before incrementing its version. Preparation failure stops deployment. Functional Furniture owns its reference generation; other mods without a hook are unchanged. Generated JSON is committed so direct Kiln packaging requires no helper. Existing correct GUID references are preserved; missing references are generated, conflicts rejected. Explicit identity/was cases not yet supported by the helper must fail safely rather than guess. All six baseline UUIDv5 values were validated by the preparation script against existing references in Windows PowerShell 5.1.

**Implementation and acceptance (0.1.16):**

- `ce05bfc`: furniture preparation script; `bb3831e`: optional shared deployment hook.
- Standalone preparation validated all three existing furniture types without rewriting files.
- Removed the small carved cabinet's `tweakPlaced` section; deployment regenerated all four references, including the named magical template, before incrementing the version from 0.1.15 to 0.1.16. Build and deployment succeeded in 5.6 seconds.
- Generated JSON inspected: original enchant recipe GUID, named magical template and both zero enlargement references confirmed.
- User confirmed all seven in-game checks: Enchant appears, Enlarge absent, appearance preserved, contents retained, 24 slots retained, magical crafting access works, and magical cabinet has neither upgrade button.
- `45768fe`: two-space JSON formatting with serialized-data round-trip validation; user confirmed successful formatting in PowerShell 5.1. `61ed2fe`: tested project version and generated JSON committed and pushed.
- **0.1.17 single-deployment acceptance passed:** Crude Wooden Cabinet (`Prop_Decoration_T0_Cabinet_Roughwood`, `0x24e63adb`), 16 slots, added via `f801a1a` and `ea6022e` with no manual enchanting references. Preparation validated all four types and generated recipe GUID `4e8600c9-5dd1-5356-b799-dcd18bf5ea71`. One hot-reload deployment succeeded in 5.2 seconds. User reported all 14 checks passed: both menu entries, original cabinet + 5 logs + 10 string, appearance/placement/collision, 16 slots, ordinary crafting exclusion, Enchant present, Enlarge absent, consumption of 3 shroud particles + 1 alchemical base, preserved appearance and contents, magical capacity and crafting access, no magical upgrade buttons, existing three types functional. Capacity and magical costs remain provisional. Generated JSON and version awaiting local commit. Conflict and missing-pair failure paths remain untested. Direct packaging uses committed generated JSON; it does not invoke the deployment preparation hook.

### Storage balancing — agreed design direction (1 January 2027; not implemented)

Use vanilla chest construction and enchanting recipes as the pricing baseline for functional furniture of equivalent capacity. This supersedes the previous proposed original-furniture-material pricing and reinforcement-material approach for future implementation; historical test results above remain valid.

- By default, craft the original decorative furniture first, then convert it at the Furniture Workbench using the full ordinary vanilla chest construction materials for the assigned capacity. The original furniture supplies the appearance; the chest materials pay for storage functionality.
- Retain `RequireOriginalFurniture`, proposed default ON under this revised approach. OFF omits only the decorative ingredient, not the equivalent chest materials.
- Remove `ConversionCostPercentage` and do not introduce upgrade cost percentages (agreed 1 January 2027). Copy exact equivalent vanilla ingredient quantities and categories; retain only the optional original decorative item (quantity one).
- Magical crafting consumes one functional furniture item plus the equivalent vanilla enchanting materials. Native in-place enchanting uses the same magical materials without a separate furniture input.
- All furniture should start at 24 slots, with native enlargement through equivalent vanilla capacity tiers. Ordinary and magical enlargement preserve appearance and contents; enchanting preserves capacity. Clear enlargement references only at the terminal implemented tier. This supersedes the earlier fixed-capacity decision.
- Match standard vanilla capacity tiers and their respective ordinary and magical enlargement recipes. Do not interpolate enchanting prices or silently select a different tier.
- Investigate automatic derivation of ordinary and magical prices from the equivalent vanilla recipes using supported Kiln 0.2.0-dev.33.45 functionality. Preserve original decorative recipe discovery where needed for identity and unlock requirements. Do not modify vanilla recipes.

Reference recipes extracted from the local client catalogue generated 22 December 2026:

| Slots | Ordinary chest construction | Additional enchanting materials |
|---:|---|---|
| 24 | 6 wood-category materials, 3 String | 6 Shroud Spores |
| 32 | 8 Nails, 10 Wood Planks, 2 Metal Sheets | 1 Shroud Core, 2 Goo |
| 40 | 12 Nails, 8 Wood Planks, 3 Bronze Bars | 10 Shroud Particles, 1 Alchemical Base |
| 56 | 16 Nails, 20 Wood Planks, 2 Iron Bars | 1 Shroud Nexus, 3 Shroud Oil |

The 24-slot construction recipe uses catalogue category `0xee5ae93f`; preserve its category semantics rather than assuming a single wood item. Ordinary recipe names: `Prop_Storage_24_T1`, `Prop_Storage_32_T2`, `Prop_Storage_40_T3`, `Prop_Storage_56_T4`. Native enchanting recipe names: `Prop_Storage_Enchant_to_24_T1`, `Prop_Storage_Enchant_to_32_T2`, `Prop_Storage_Enchant_to_40_T3`, `Prop_Storage_Enchant_to_56_T4`. The 72-slot magical enlargement recipe is not a standalone enchanting reference and is outside this balancing scope.

All four existing furniture types are intended to start at 24 slots in the revised design; existing capacities have not yet been migrated. Before reducing any capacity, establish safe handling of existing inventories. Initial construction pricing and automatic price derivation remain outstanding.

### Native enlargement prototype — 0.1.18 (1 January 2027)

- `ff7319e`: optional ordinary enlargement reference generation and target validation in Prepare-Mod.ps1.
- `90f2dcf`: Carved Wooden Cabinet 24-to-32-slot prototype, with separate ordinary and magical 32-slot identities. Other furniture unchanged.
- Deployment succeeded in 6.4 seconds; five ordinary container pairs validated.
- Ordinary enlargement uses 2 Nails, 2 Wood Planks and 1 Metal Sheet, matching catalogue recipe `Prop_Storage_Upgrade_to_32_T2` (GUID 7763c855-7788-4562-92fb-16f609558cef).
- User confirmed appearance, inventory, capacity, correct pickup identity and replacement persistence; subsequent enchanting works with 1 Shroud Core and 2 Goo.
- Initially Enchant was absent even after restart. Acquiring the required materials made it appear; after removing them the screenshot showed 0/1 Shroud Core, 0/2 Goo and disabled Enchant action. Material discovery is the likely visibility condition, not independently proven. Check discovery before diagnosing upgrade references. No workaround required.
- Magical enlargement next: vanilla `Prop_Storage_Upgrade_to_32_T2_Magic` (GUID 6f59e879-7891-4992-8b96-3c9d70c66f08) requires 8 Nails, 10 Wood Planks, 2 Metal Sheets, 2 Goo and 1 Shroud Core. Both enlargement recipes use workshop 0xfd28ca06. Test magical status, contents, appearance, capacity and pickup persistence. Further tiers and wider rollout deferred.
- Multiplayer and migration remain untested.

### Magical enlargement acceptance — 0.1.19 (1 January 2027)

Implementation commits: `62924fa` (preparation automation) and `64d7cc2` (magical enlargement recipe). User reported all twelve single-player acceptance checks passed:

- [x] 24-slot magical cabinet displays Enlarge.
- [x] Enchant remains unavailable on magical cabinet.
- [x] Enlargement requires 8 Nails, 10 Wood Planks, 2 Metal Sheets, 2 Goo and 1 Shroud Core.
- [x] Original appearance is preserved.
- [x] Stored items are preserved.
- [x] Enlarged magical cabinet has 32 usable slots.
- [x] Materials remain available for crafting.
- [x] Quick Stack functionality still works.
- [x] Pickup returns the correct 32-slot magical item.
- [x] Replacement retains capacity and magical functionality.
- [x] 32-slot magical cabinet has neither upgrade button.
- [x] Existing ordinary enlargement and enchanting still work.

Both native upgrade routes are now verified for the small carved cabinet. Generated JSON and project version await local commit. Wider rollout, further tiers, revised starting capacities, chest-equivalent construction and enchant pricing, automatic pricing derivation and multiplayer remain outstanding. Do not reduce existing capacities without migration safety checks.

### Pricing configuration simplification (1 January 2027)

Agreed: remove the conversion percentage setting; no upgrade percentage settings. Retain `RequireOriginalFurniture` (default true). First isolate the removal from chest-equivalent pricing: current functional recipes copy exact original decorative recipe ingredient stacks, with the optional original item. Chest-equivalent pricing remains the next implementation task. Version 0.1.20 acceptance: all six checks passed (1 January 2027):

- [x] Configuration loads successfully.
- [x] Percentage setting is no longer displayed.
- [x] RequireOriginalFurniture remains available.
- [x] Switch ON: original furniture plus normal material costs.
- [x] Switch OFF: normal material costs only.
- [x] Changing the switch updates recipes without restarting.

The tested project version awaits local commit. Chest-equivalent pricing is not yet implemented.

### Chest-equivalent construction pricing prototype — 0.1.21 (1 January 2027)

Implementation commit: `402a7ef`. The small Carved Wooden Cabinet reads live ingredient stacks from `Prop_Storage_24_T1`, retaining the optional decorative item. All seven user acceptance checks passed:

- [x] Small cabinet requires 6 Wood and 3 String.
- [x] Wood accepts the same ingredient category as the vanilla Small Chest.
- [x] Switch ON requires the original decorative cabinet.
- [x] Switch OFF removes the decorative cabinet requirement.
- [x] Cabinet crafts successfully with the new ingredients.
- [x] Other furniture construction costs remain unchanged.
- [x] Existing enchanting and enlargement remain functional.

The explicit small-cabinet selection is temporary. Reusable capacity-based selection, automatic enchanting and enlargement pricing, and safe migration of existing capacities remain outstanding. The tested project version awaits local commit.

### Automatic enchanting pricing prototype — 0.1.22 (1 January 2027)

Implementation commit: `90b6241`. Native and Furniture Workbench enchanting copy live ingredient stacks from the equivalent vanilla enchant recipes. All eight user acceptance checks passed:

- [x] 24-slot native Enchant requires 6 Shroud Spores.
- [x] Furniture Workbench requires functional cabinet and 6 Shroud Spores.
- [x] Native enchanting succeeds at the new cost.
- [x] Workbench enchanting succeeds at the new cost.
- [x] 32-slot enchanting still requires 1 Shroud Core and 2 Goo.
- [x] Changing the decorative-item switch does not affect enchanting costs.
- [x] Ordinary and magical enlargement costs remain unchanged.
- [x] Other furniture enchanting costs remain unchanged.

The cabinet-specific selection and explicit 32-slot enchant recipe ID are temporary. Automatic enlargement pricing and reusable capacity-based recipe selection remain outstanding. The tested project version awaits local commit.

### Automatic enlargement pricing prototype — 0.1.23 (1 January 2027)

Implementation commit: `a227c14`. The cabinet upgrade pricing method now also copies the live ingredient stacks from `Prop_Storage_Upgrade_to_32_T2` and `Prop_Storage_Upgrade_to_32_T2_Magic`. All four user acceptance checks passed:

- [x] Ordinary enlargement displays correct costs.
- [x] Ordinary enlargement succeeds.
- [x] Magical enlargement displays correct costs.
- [x] Magical enlargement succeeds.

Runtime copying independently confirmed by user-provided kiln.log lines 4890–4894 (12:31:35.768): all five cabinet upgrade recipes logged successful copying from the correct vanilla references, including both 32-slot enlargement routes. The gameplay checks and logs together verify dynamic upgrade pricing for the prototype. No additional diagnostic code is required.

Next: consolidate the pricing mechanisms into reusable capacity-based selection, preserving the optional decorative-item requirement and existing furniture capacities until migration is agreed. The tested project version awaits local commit.

## 7. Furniture that visibly reflects its contents

A longer-term idea is for furniture to look occupied according to what it contains. An empty bookshelf might have empty shelves, then gradually show books and scrolls as items are added. Potion racks could display bottles, and kitchen cupboards could show appropriate kitchen items.

This would make furniture useful both mechanically and visually. It is not part of the first cabinet prototype.

Investigate whether Kiln can react to inventory changes and control visible meshes, model variants or attachments. Determine how visual states persist and synchronise, and whether frequent changes affect performance. Custom models or additional assets may be considered if existing assets are insufficient.

No inventory-driven visual implementation has been demonstrated. The number of visual states, item-to-visual mapping and update mechanism remain undecided.

### 0.1.24 — Complete reference cabinet progression

- Centralised vanilla recipe references in `StoragePricing.json`; runtime pricing reads capacity and upgrade routes from embedded block definitions. Existing decorative ingredient switch retained.
- Added 40- and 56-slot ordinary and magical variants and corresponding native enlargement and enchant recipes. Catalogue references and larger enlargement fallback ingredients verified. 56 slots is the agreed terminal tier; 72 deferred.
- Single-player acceptance: user reported the complete standard upgrade path and complete magical upgrade path worked perfectly. PASS for both enlargement chains. Runtime log lines 6705 and 6724–6734 confirm four pricing tiers, 14 containers and all 11 reference cabinet upgrade recipes copying the correct vanilla recipe inputs (one workbench magical conversion, four native enchantments, three ordinary enlargements and three magical enlargements). Individual higher-tier enchant gameplay, unlock inheritance and multiplayer have not been separately confirmed.
- Rollback baseline: `99a3cc7` (0.1.23). Implementation through `09151f2`.
- Agreed next direction: generate further furniture definitions from the reference cabinet once remaining reference requirements are settled; retain shared pricing rather than per-furniture C# mappings. Avoid repeated intermediate gameplay tests.

### 0.1.25 — Furniture family generation

- Generator `Build/New-FurnitureFamily.ps1` creates eight variants and ten native upgrade recipes from the tested reference family, with two direct workbench recipes. Optional menu registration adds both base-tier entries.
- PowerShell 5.1 dry run verified all eight capacities and magical flags, both workbench recipes and all ten upgrade destinations.
- Small and Large Polished Wooden Cabinets generated from verified catalogue identifiers. Both menu registrations succeeded, preparation generated and validated upgrade references, and deployment 0.1.25 built successfully. User reported the new furniture working in-game. Detailed individual upgrade routes were not separately reported.
- Tested baseline committed and pushed at `0dd1e31`. Shared JSON formatter extracted and reused by preparation and generator (through `6bc6715`); formatter integration awaits local execution.
- Unlock inheritance deferred: no safe complete vanilla knowledge requirement copying mechanism established for the current Kiln version. Existing furniture capacity migration and multiplayer remain outstanding.

### Furniture file organisation

Agreed: one JSON file per furniture family, containing its ordinary and magical variants and native upgrade recipes. Use style-first filenames (e.g. `polished-wooden-small-cabinet.json`). Keep block and recipe keys unchanged when moving files; shared pricing, menus and workstations remain separate. Existing capacities are unchanged by this structural refactor. Runtime regression verification remains outstanding.

### 0.1.26–0.1.27 — Furniture organisation and vanilla unlock inheritance

- Structural refactor `f10601d`: one file per family, style-first filenames, unchanged block keys and capacities. 0.1.26 preparation and deployment passed, including generated Palm Wood Cabinet references and validation of existing enchanting references. Full existing-inventory regression not separately reported.
- Small Palm Wood Cabinet provided the locked-furniture test: at 0.1.26 the Carpenter recipe was unavailable but both Furniture Workbench entries appeared.
- Implementation `4a49b9f`: copy the original decorative recipe's five knowledge requirement fields through the Kiln 33.45 Content registry, independently of chest pricing, to both workbench recipes. No vanilla recipe edits or native upgrade unlock changes.
- 0.1.27 user acceptance: both Palm Wood entries hidden before vanilla unlock and reported working after acquiring Palm Wood. Unlock inheritance demonstrated in single-player.
- Build succeeded with two KILN121 warnings; capability guard committed in `358f641`, awaiting local build verification.
- Remaining progression check: with the next still-locked furniture family, disable RequireOriginalFurniture before acquiring unlock materials and verify both entries remain hidden. Palm Wood is now unlocked, so do not repeat that test with Palm Wood.
- Tested deployment version awaits local commit. Wider expansion may proceed using the existing generator; capacity migration and multiplayer remain outstanding.

### 0.1.28–0.1.29 — Palm Wood expansion and testing

- 0.1.28 capability guard build clean; baseline `f8e91be`.
- 0.1.29 added large Palm Wood cabinet and both Palm Wood cupboards with the existing generator. Preparation and deployment passed in four seconds without warnings; user reported the furniture working. Baseline `2ee055e`.
- Agreed testing scope: use Kiln.Testing from SDK 33.45, one reusable read-only suite, automatically discover furniture from embedded definitions. Initial checks: registration, capacity and magical properties, live pricing, upgrade destinations and knowledge requirements. No custom runner, tests of test infrastructure, CI expansion or separate testing plan. Resume catalogue expansion once useful checks work. Keep manual checks for behaviour not exposed by supported APIs.
- First implementation: verify every expected container resolves in the live item registry. Local build and runtime execution pending.

### Automated verification — 0.1.38 (1 January 2027)

Live Kiln 0.2.0-dev.33.45 report: **4 passed, 0 failed, 0 skipped**, 177.31 ms. Verified baseline: `b4eba68`.

- Registration of every furniture variant.
- Native upgrade recipe outputs, tier transitions and supported vanilla pricing.
- Workbench pricing and inherited knowledge requirements (legacy magical pricing remains outside the vanilla comparison).
- Live template capacity, crafting-stock component presence and area-deposit setting.

Tests discover embedded furniture families automatically. No additional test infrastructure is required for catalogue expansion. Live upgrade recipe/destination template reference readback remains unverified by automation; retain manual upgrade checks. Actual inventory preservation, multiplayer acceptance and the locked-furniture test with `RequireOriginalFurniture` disabled remain manual acceptance work. Resume catalogue expansion with Ancient Wood, testing the configuration switch before discovering the original furniture.

### 0.1.39–0.1.40 — Ancient Cupboard and progression acceptance

- Small Ancient Cupboard generated (eight variants, ten native recipes). 0.1.39 registration test ran before furniture initialisation; other three tests passed. Commit `5238c4f` adds the existing initialisation wait to registration.
- 0.1.40 live report: four passed, zero failed, zero skipped (209.64 ms).
- User confirmed original and both conversion recipes hidden after restarting the game, remained hidden with RequireOriginalFurniture disabled, and the subsequent unlock acceptance worked. Phase 3 unlock inheritance complete.
- Newly added furniture recipes were visible before restarting. Client refresh cause is unverified; retain restart as a practical development limitation. No gameplay code change required at this stage.

### 0.1.41 — Ancient furniture range complete

- Added Large Ancient Cupboard and Small/Large Ancient Sideboards (24 variants, 30 native upgrade recipes, six workbench entries). Preparation and deployment succeeded without warnings in 5.9 seconds.
- Live automated report: four passed, zero failed, zero skipped (327.32 ms). User reported gameplay working and recipes unlocked with existing Ancient progression; individual upgrade routes not separately reported.
- Continue with the four Boreal Wood furniture families using the existing generator.

### 0.1.42–0.1.45 — Boreal expansion and original furniture standardisation

- Added four Boreal Wood families; 0.1.42 live automated report: four passed, zero failed, zero skipped (515.92 ms).
- Standardised the original Large Carved Wooden Cabinet, Crude Wooden Cabinet and Primitive Stone Shelf to the same eight variants and 24/32/40/56-slot progression as newer families. Removed legacy pricing exceptions; existing base identities retained.
- Initial 0.1.45 capacity test failed. Deployed folder contained obsolete JSON files from earlier renames, including a duplicate 48-slot large cabinet definition. Removed five confirmed obsolete deployed files and restarted.
- Fresh 0.1.45 live report: four passed, zero failed, zero skipped (2338.47 ms). User confirmed all three original families now have 24 slots. Individual upgrade interactions and existing inventory migration remain unverified. Baseline ee423ff.
- Kiln 33.45 CLI documentation and SDK Kiln.Mod.targets confirm folder deployment does not prune obsolete block JSON. Native package deployment replaces the package, supports reload, and is shadowed by an existing development folder.
- Shared deployment script now offers an opt-in Package switch and checks for the existing development folder (43a6e35). Package migration and runtime verification completed in 0.1.46–0.1.47; see below.

### 0.1.46–0.1.47 — Package deployment and Crypt expansion

- 0.1.46 native package migration succeeded after moving the old development folder outside mods. Four live tests passed (326.86 ms). Functional Furniture now defaults to package deployment; other mods remain opt-in (4334566). Existing VS Code task unchanged. Baseline ba002e6.
- 0.1.47 added all five Crypt families (40 variants, 50 native upgrade recipes, ten workbench entries). Preparation and automatic package replacement succeeded; build 4.7 seconds without reported warnings.
- Fresh live report: four passed, zero failed, zero skipped (2445.61 ms). User confirmed crafting and testing all five families in-game. Individual upgrade routes not separately reported. Baseline dea3bb9.
- Continue with Small Castle Sideboard, the remaining enclosed furniture family.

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
- [x] Establish modular JSON architecture before catalogue expansion (0.1.5; cross-file references, nine single-player checks and twelve existing identities verified; Section 6B).
- [x] Investigate and implement configurable costs and an option to omit the decorative ingredient; keep magical crafting and enchanting material costs consistent. Agreed percentage removal and decorative-item switch verified in 0.1.20; chest-equivalent pricing implemented and verified for the reference family in 0.1.21–0.1.24. Original furniture definitions standardised and starting capacities verified in 0.1.45; existing placed inventory migration remains unverified.
- [x] Remove per-furniture hard-coded functional recipe mappings from `FunctionalFurnitureMod.cs`. Automatic discovery verified with two existing types, startup, live configuration, hot reload and a third JSON-only furniture type (Sections 6C–6D). Missing/ambiguous recipe handling remains untested.
- [x] Automate native enchanting references before wider furniture expansion (Section 6D). Existing identities validated, preparation integrated, named references verified in 0.1.16, new furniture and existing regression passed in one deployment in 0.1.17.
- [x] Investigate whether Kiln can inherit or reproduce the original decorative furniture recipe's unlock conditions for its functional and magical conversion recipes. Avoid showing conversion recipes before the original furniture is unlocked, where supported. Verify that disabling the decorative ingredient through configuration does not bypass vanilla progression; preserve equivalent unlock requirements independently of ingredient costs. Leave vanilla recipes unchanged. (0.1.27 Palm Wood and 0.1.40 Small Ancient Cupboard verified; configuration-OFF progression passed. Newly added furniture required a game restart before correct recipe visibility.)
- [x] Verify the construction process and existing storage behaviour in single-player (all ten 0.1.4 tests passed; multiplayer remains outstanding).

- [x] Select the next furniture types after the cabinet works reliably. Small and Large Polished Wooden Cabinets generated and reported working in 0.1.25.
- [ ] Balance recipes, capacities and progression using the agreed chest-equivalent pricing direction in Section 6D; 24-slot starting capacity agreed; reference pricing implemented and verified; original family definitions standardised in 0.1.45; existing placed inventory migration and wider expansion remain outstanding.
- [ ] Investigate specialised storage without committing to restrictions prematurely. (Deferred until stable Kiln 1.0 and migration testing; see Section 5. Does not block furniture expansion.)

### Phase 4 — Magical upgrades

- [ ] Add Enormous (72-slot) magical storage to every supported standard furniture family. Ordinary storage remains capped at 56 slots; add only the 56-to-72 magical enlargement route, with no ordinary 72-slot variant or separate 72-slot enchantment. Verify the exact vanilla upgrade recipe and live ingredients before implementation. Extend the shared pricing map, reference family, generator and existing definitions in a single batch, preserving existing item identities. Run existing automated checks and manually verify enlargement, inventory preservation and magical crafting access.

- [x] Investigate safe enchanting or upgrade mechanics. (Native in-place enchanting and inherited enlargement fix verified in 0.1.3.)
- [ ] Verify crafting access and inventory preservation. (Single-player enchanting passed; further upgrade checks and multiplayer outstanding.)
- [ ] Balance upgrade materials against vanilla magical chest upgrade costs of equivalent capacity, consistently for workbench crafting and native enchanting. Investigate automatic derivation; agree a rule for capacities without an exact vanilla equivalent. Reference-family costs verified in 0.1.24; all defined capacities now use the shared pricing map and automated checks passed in 0.1.45; individual upgrade acceptance remains outstanding.
- [ ] Investigate subtle magical materials, markings or visual effects for enchanted furniture (deferred; see Section 6).

### Phase 5 — Visual contents (exploratory)

- [ ] Establish whether inventory-driven visual states are supported.
- [ ] Prototype one bookshelf or potion rack.
- [ ] Verify persistence, multiplayer synchronisation and performance before expanding.

## 9. Scope and current status

The reference cabinet supports ordinary and magical enlargement through 56 slots, with live chest-equivalent pricing verified in 0.1.24. Version 0.1.27 demonstrates original decorative recipe unlock inheritance for both Palm Wood workbench entries. The configuration-OFF unlock regression passed in 0.1.40. Continue wider furniture generation using the existing process. Existing capacity migration, individual higher-tier enchant acceptance, full file-reorganisation gameplay regression and multiplayer remain outstanding. Capability guard verified in 0.1.28; package deployment and replacement verified in 0.1.46–0.1.47.

This document consolidates earlier Functional Furniture discussions and the recovered design notes. It excludes Kiln updater development and unrelated mods. The development phases and additional acceptance checks are proposed planning aids; they do not represent completed work or approved expansion of the initial prototype. The relevant Kiln documentation and 33.41 release notes were rechecked on 31 December 2026; single-player in-game validation was completed on the same date. The minimum documented feature version is 33.41; the actual PoC was built and tested with 33.45, not 33.41.
