# Functional Furniture — Design and Development

**Game:** Enshrouded  
**Modding framework:** Kiln  
**Status:** Design and technical investigation; prototype not yet verified in-game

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

| Property | Proposed prototype |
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
| Crafting | Own recipe and item identity; recipe and unlock requirements undecided |

Catalog item and candidate template identifiers and item kind were verified on 31 December 2026 using Kiln 0.2.0-dev.33.45 and the current local client catalog. The template is in the Prop family and exposes model and static collider components. The catalog does not establish a direct item-to-template relationship. The proposed container configuration is ready for prototype implementation, but donor resolution, build validation and actual behaviour remain untested.

### Prototype acceptance criteria

- [ ] Functional cabinet is separately craftable and placeable.
- [ ] Correct cabinet model renders in-game.
- [ ] Collision and interaction area suit the cabinet rather than the underlying chest.
- [ ] Inventory opens and provides 48 usable slots.
- [ ] Items can be deposited and retrieved, and survive saving and reloading.
- [ ] Cabinet does not perform an inappropriate chest lid animation.
- [ ] Original decorative cabinet remains available and unchanged.
- [ ] Standard cabinet does not supply crafting stations as magical storage.
- [ ] Behaviour is verified in multiplayer, including shared access and inventory persistence.
- [ ] Placement, dismantling and handling of stored contents are tested to prevent item loss.

The persistence, multiplayer and dismantling checks are proposed acceptance tests, not previously demonstrated capabilities.

## 4. Technical investigation and blockers

Current Kiln documentation supports independent containers borrowing the appearance and collision of non-chest furniture through `Visual.Like`. This is the preferred prototype approach. The JSON form is `"visual": { "like": "Prop_Decoration_T1_Cabinet_Carved_Wooden_Large" }` (no `item:` prefix). The specific cabinet identifier and actual behaviour still require validation.

Sources checked 31 December 2026: [World Blocks API](https://frostdev.io/kiln/api/modding/world-blocks.html) and [Kiln 33.41 release notes](https://frostdev.io/kiln/announcements/dev-33-41).

### Rendering

The 33.41 release notes document removal of incompatible starter animations when replacing container models. The earlier rendering blocker is therefore addressed by a documented mechanism; actual cabinet rendering remains untested. The preferred `Visual.Like` route also documents a non-moving lid for non-chest donors.

### Collision

`Visual.Model` alone retains the starter collision. Since 33.41, `Visual.Like` supports non-chest donors; the current World Blocks reference documents inheritance of their collision. This provides a route around the original small-chest collision blocker. Physical collision, placement bounds and inventory interaction hitbox must still be tested separately in-game. The documentation does not establish that the interaction hitbox follows this particular cabinet.

### Other open technical questions

- Can furniture-specific interaction points and bounds be defined?
- Can storage be restricted to particular item categories?
- Can an existing placed container be upgraded without losing its inventory?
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

Storage capacity should reflect furniture size and progression. The intended uses above do not necessarily imply enforced item restrictions; whether such restrictions are possible or desirable remains undecided.

## 6. Magical furniture and enchanting

The preferred longer-term design is to allow ordinary functional furniture to be upgraded or enchanted into magical storage, rather than make every cabinet magical by default.

Magical variants should ideally behave like the game's magical chests, allowing crafting stations to use stored materials. Appropriate materials, progression requirements and recipes should make this an earned improvement.

Open decisions:

- Whether enchanting upgrades a placed cabinet or crafts a separate magical variant.
- How existing contents are preserved during an upgrade.
- Which crafting station or NPC provides the upgrade.
- Required materials and unlock conditions.
- Whether magical variants change appearance or capacity.
- Exact scope of crafting access and quick-stack behaviour.

Cross-base shared storage is not an established requirement of this mod and is not assumed to follow from magical storage.

## 7. Furniture that visibly reflects its contents

A longer-term idea is for furniture to look occupied according to what it contains. An empty bookshelf might have empty shelves, then gradually show books and scrolls as items are added. Potion racks could display bottles, and kitchen cupboards could show appropriate kitchen items.

This would make furniture useful both mechanically and visually. It is not part of the first cabinet prototype.

Investigate whether Kiln can react to inventory changes and control visible meshes, model variants or attachments. Determine how visual states persist and synchronise, and whether frequent changes affect performance. Custom models or additional assets may be considered if existing assets are insufficient.

No inventory-driven visual implementation has been demonstrated. The number of visual states, item-to-visual mapping and update mechanism remain undecided.

## 8. Proposed development sequence

### Phase 1 — Resolve technical feasibility

- [x] Recheck current Kiln documentation and the earlier rendering issue; non-chest `Visual.Like` is documented from 33.41.
- [x] Verify catalog identifiers and container/model configuration at the catalog and design level; build and runtime validation remain outstanding.
- [x] Identify documented cabinet collision inheritance via `Visual.Like`.
- [ ] Verify physical collision, placement bounds and interaction hitbox in-game. (Requires the Phase 2 prototype; keep open until tested.)

### Phase 2 — Minimum working cabinet

- [ ] Create the independent 48-slot non-magical cabinet and recipe.
- [ ] Test against the prototype acceptance criteria in Section 3.
- [ ] Document the required Kiln version and any remaining limitations.

### Phase 3 — Expand furniture range

- [ ] Select the next furniture types after the cabinet works reliably.
- [ ] Balance recipes, capacities and progression.
- [ ] Investigate specialised storage without committing to restrictions prematurely.

### Phase 4 — Magical upgrades

- [ ] Investigate safe enchanting or upgrade mechanics.
- [ ] Verify crafting access and inventory preservation.
- [ ] Balance upgrade materials and unlock requirements.

### Phase 5 — Visual contents (exploratory)

- [ ] Establish whether inventory-driven visual states are supported.
- [ ] Prototype one bookshelf or potion rack.
- [ ] Verify persistence, multiplayer synchronisation and performance before expanding.

## 9. Scope and current status

The immediate objective is one reliable functional cabinet, not the complete furniture range. The historical rendering and collision blockers now have documented API mechanisms. Implementation and in-game validation remain outstanding; the interaction hitbox is specifically unverified.

This document consolidates earlier Functional Furniture discussions and the recovered design notes. It excludes Kiln updater development and unrelated mods. The development phases and additional acceptance checks are proposed planning aids; they do not represent completed work or approved expansion of the initial prototype. The relevant Kiln documentation and 33.41 release notes were rechecked on 31 December 2026; no in-game validation has yet been performed.
