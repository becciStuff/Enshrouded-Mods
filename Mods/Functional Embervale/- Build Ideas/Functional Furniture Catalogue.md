# Functional Embervale Catalogue

## Purpose and scope

A living backlog for the Enshrouded Functional Embervale mod: give existing decorative furniture meaningful interactions, utilities and benefits. Storage is the first development priority and will be tracked separately in `Storage Catalogue.md`. This catalogue does not authorise implementation or expand the current MVP.

**Status:** Preliminary discovery catalogue. Furniture families below are candidates, not an exhaustive or asset-verified inventory. Proposed mechanics have not been verified against Kiln's capabilities. Existing vanilla functionality must be checked before changes are made.

**WARNING**: A lot of these are very much just general thought dumps, and AI generated, so most of them are probably not relevent to the game play. Therefore, a lot of these will be changed, and improved once completed the Storage Implementation aspect of the Mod.

## How to interpret the proposals

Every proposal describes a potential player-facing interaction and the reason it might improve the game. These are design hypotheses, not confirmed Kiln capabilities or approved implementation tasks. Where an equivalent vanilla feature already exists, retain it and only pursue a demonstrable improvement. Exact effects, costs, durations and unlock requirements remain undecided.

## 1. Kitchen and dining


### Kitchen counters

**Proposed in-game mechanic:** Combine three already-cooked foods into a packed meal. Using it consumes one portion of each and applies their normal food effects only if the player has enough available food slots. No extra food slot or stronger effect is granted.

**Gameplay value:** Makes a furnished kitchen useful and reduces repetitive preparation; does not replace the cook.

**Balance and verification:** Avoid duplicating existing crafting stations. Existing vanilla behaviour and Kiln feasibility must be checked.

**Note**: I wonder if there is a way to work with **Embervale Provisions**, and instead of making the meals there, we could have it being made on the Kitchen Counter. Which could then be added to Embervale Provisions?


### Ovens (Decorative Ovens)

**Proposed in-game mechanic:** Select an existing baked-food recipe, deposit ingredients for ten portions and collect each completed portion as it finishes. If the existing oven already does this, reject the proposal.

**Gameplay value:** Creates a reason to build a bakery and gives cooking a physical workflow.

**Balance and verification:** Check existing oven functionality. Existing vanilla behaviour and Kiln feasibility must be checked.

**Note:** This is the ovens that do not have capability attached - known as Decorative Ovens


### Fireplaces and hearths

**Proposed in-game mechanic:** After returning from a freezing area, sit beside a lit hearth to accelerate recovery of the cold-exposure meter, if such recovery can be modified. No protection after leaving the hearth.

**Gameplay value:** Makes shelters useful during cold-region expeditions without granting permanent cold immunity.

**Balance and verification:** Preserve existing comfort effects. Existing vanilla behaviour and Kiln feasibility must be checked.


### Dining tables

**Proposed in-game mechanic:** Deposit six cooked meals in the table. A returning player selects one and eats it directly; the stock drops to five and normal food-slot rules apply. No extra buff is necessary.

**Gameplay value:** Encourages cooperative meal preparation and gives dining rooms a purpose beyond comfort.

**Balance and verification:** Multiplayer access and buff balance. Existing vanilla behaviour and Kiln feasibility must be checked.


### Plates, bowls and tableware

**Proposed in-game mechanic:** Place one cooked meal on a plate. Another player selects Eat or Take; either action removes the meal from the plate. An empty plate cannot feed anyone.

**Gameplay value:** Allows players to serve each other and makes food displays meaningful rather than generating free food.

**Balance and verification:** Visual state changes may require additional support. Existing vanilla behaviour and Kiln feasibility must be checked.


### Bar counters

**Proposed in-game mechanic:** Stock ten drinks. A visitor chooses a drink and consumes it directly, receiving its ordinary effect and reducing stock by one.

**Gameplay value:** Supports taverns and convenient communal refreshments without replacing food crafting.

**Balance and verification:** Avoid duplicating storage work. Existing vanilla behaviour and Kiln feasibility must be checked.


## 2. Bathroom and personal care


### Baths

**Proposed in-game mechanic:** Spend water to fill a bath and sit for a proposed 30 seconds to restore a portion of missing health outside combat. Do not remove Shroud exposure or replace emergency healing. Reject if ordinary base recovery makes this pointless.

**Gameplay value:** Creates a useful return-to-base recovery ritual; must not bypass serious hazards or healing costs.

**Balance and verification:** Animation and status-effect support. Existing vanilla behaviour and Kiln feasibility must be checked.


### Sinks and washbasins

**Proposed in-game mechanic:** Use a small amount of water to wash; initially cosmetic only. Do not invent a dirt or disease system just to justify a sink. Defer unless a useful existing effect can be identified.

**Gameplay value:** Provides a quick practical or roleplaying use for bathrooms without duplicating powerful consumables.

**Balance and verification:** Avoid trivialising environmental hazards. Existing vanilla behaviour and Kiln feasibility must be checked.


### Mirrors

**Proposed in-game mechanic:** Interact to open character appearance options, change hairstyle or colour and confirm without altering equipment or stats. If vanilla already offers equally convenient access, no mod is needed.

**Gameplay value:** Lets players adjust their appearance at home instead of needing a separate journey or menu workaround.

**Balance and verification:** Requires access to existing appearance systems. Existing vanilla behaviour and Kiln feasibility must be checked.


### Dressing tables and salon furniture

**Proposed in-game mechanic:** Save two cosmetic appearance presets and select one at the dressing table. Equipment and combat statistics remain unchanged. Share the mirror interface.

**Gameplay value:** Makes a dressing room useful for character expression; share implementation with mirrors if appropriate.

**Balance and verification:** Check existing customisation interfaces. Existing vanilla behaviour and Kiln feasibility must be checked.


## 3. Libraries and studies


### Bookshelves

**Proposed in-game mechanic:** Select a deposited or previously discovered lore entry from a title list and read its text. A teammate can revisit shared entries without travelling back to the original location.

**Gameplay value:** Makes a library an accessible archive instead of forcing players to hunt through previously visited locations.

**Balance and verification:** Storage handled separately. Existing vanilla behaviour and Kiln feasibility must be checked.


### Books and scrolls

**Proposed in-game mechanic:** Assign a discovered lore entry to a placed book. Interacting opens that specific text rather than a generic archive. Do not automatically unlock quest progress.

**Gameplay value:** Turns book collections into tangible records of exploration and world history.

**Balance and verification:** Preserve existing readable objects. Existing vanilla behaviour and Kiln feasibility must be checked.


### Writing desks

**Proposed in-game mechanic:** Proposed example: after discovering two relevant lore clues, combine copies at a desk to unlock an optional decorative recipe. No specific vanilla recipe or clue pair has yet been identified; defer until one is designed.

**Gameplay value:** Adds a research activity between exploration and crafting rather than awarding experience simply for owning a desk.

**Balance and verification:** Requires a meaningful progression design. Existing vanilla behaviour and Kiln feasibility must be checked.


### Lecterns

**Proposed in-game mechanic:** Choose one discovered lore entry or player-written message to display. Visitors interact to read it, for example instructions for a player-built dungeon puzzle.

**Gameplay value:** Supports museums, quest clues and shared storytelling in cooperative bases.

**Balance and verification:** Check interaction and text support. Existing vanilla behaviour and Kiln feasibility must be checked.


### Writing equipment

**Proposed in-game mechanic:** Use a quill as part of the desk interface to create a readable note that can be assigned to a lectern. No separate crafting step or consumable is needed unless it adds value.

**Gameplay value:** Makes study decoration meaningful without cluttering the player with redundant prompts.

**Balance and verification:** May be better as part of a desk interaction. Existing vanilla behaviour and Kiln feasibility must be checked.


## 4. Bedroom and living furniture


### Beds

**Proposed in-game mechanic:** Choose Rest rather than Sleep to recover missing health over a proposed 30 seconds without advancing world time. Preserve normal sleep; reject if existing recovery already covers this use.

**Gameplay value:** Gives returning adventurers a recovery option without requiring everyone in multiplayer to sleep simultaneously.

**Balance and verification:** Preserve vanilla sleeping and comfort mechanics. Existing vanilla behaviour and Kiln feasibility must be checked.


### Chairs and armchairs

**Proposed in-game mechanic:** Sit to recover depleted stamina faster while stationary. Stand up to end the effect. Since ordinary stamina recovery may already be quick, test whether this has any practical value before pursuing it.

**Gameplay value:** Makes rest areas useful during base activities; avoid duplicating the rested buff.

**Balance and verification:** Check existing sitting interactions. Existing vanilla behaviour and Kiln feasibility must be checked.


### Benches and stools

**Proposed in-game mechanic:** Two players sit at a bench and independently receive the same proposed seated recovery as chairs. No bonus for additional seats or nearby players.

**Gameplay value:** Supports communal gathering spaces without inventing a separate buff for each furniture variant.

**Balance and verification:** Avoid stacking excessive buffs. Existing vanilla behaviour and Kiln feasibility must be checked.


### Sofas and loungers

**Proposed in-game mechanic:** Use the same seated recovery mechanic as chairs, with an appropriate pose. No stronger bonus merely because the furniture is more elaborate.

**Gameplay value:** Makes living rooms usable while keeping behaviour consistent across furniture families.

**Balance and verification:** Animation and seating positions. Existing vanilla behaviour and Kiln feasibility must be checked.


## 5. Gardening


### Plant pots

**Proposed in-game mechanic:** Insert one eligible seedling, wait its normal growth time and harvest the resulting herb. The pot becomes empty and needs another seedling. No free crops.

**Gameplay value:** Enables compact kitchen gardens and productive interiors without replacing large farms.

**Balance and verification:** Growth persistence and harvesting. Existing vanilla behaviour and Kiln feasibility must be checked.


### Flower boxes

**Proposed in-game mechanic:** Provide two proposed planting positions for eligible flowers or herbs; each uses a seedling and its normal growth timer. Harvest each independently.

**Gameplay value:** Makes window boxes productive while retaining their decorative appearance.

**Balance and verification:** Distinguish decorative and productive variants. Existing vanilla behaviour and Kiln feasibility must be checked.


### Planters

**Proposed in-game mechanic:** Plant several eligible seedlings in defined positions on a raised decorative planter, then harvest normally. Do not increase yield or bypass soil requirements without a separate design decision.

**Gameplay value:** Allows tidy, designed gardens and courtyards rather than forcing every crop into open terrain.

**Balance and verification:** Preserve farming progression. Existing vanilla behaviour and Kiln feasibility must be checked.


### Gardening equipment

**Proposed in-game mechanic:** Potentially queue existing seedling recipes in batches from a garden work area. If the seedbed already offers this workflow, leave these props decorative; no extra processing stage.

**Gameplay value:** Creates a gardening workspace and potentially reduces repetitive farm preparation.

**Balance and verification:** Check overlap with existing farming stations. Existing vanilla behaviour and Kiln feasibility must be checked.


## 6. Workshops


### Bellows

**Proposed in-game mechanic:** Operate bellows to give a nearby active forge a proposed 10% processing-speed increase for 60 seconds. One bonus per forge, no stacking; only worthwhile if a timed forge process exists and is accessible.

**Gameplay value:** Makes a smithy layout matter and rewards active workshop use rather than placing dozens of decorations.

**Balance and verification:** Proximity and stacking rules. Existing vanilla behaviour and Kiln feasibility must be checked.


### Decorative anvils and tools

**Proposed in-game mechanic:** Interact to repair the currently equipped weapon using the same repair rules as an existing repair station. Useful only if this offers a distinct location or convenience; otherwise reject.

**Gameplay value:** Makes workshop props useful without replacing the blacksmith or progression gates.

**Balance and verification:** Check existing crafting functionality. Existing vanilla behaviour and Kiln feasibility must be checked.


### Alchemy equipment

**Proposed in-game mechanic:** Example optional recipe: combine two existing healing potions into a single two-dose container, each use consuming one dose and retaining normal effects. No free healing or cooldown bypass. Recipe and feasibility undecided.

**Gameplay value:** Gives alchemy rooms a purpose and adds optional recipes without bypassing the alchemist.

**Balance and verification:** Preserve alchemy progression. Existing vanilla behaviour and Kiln feasibility must be checked.


### Work surfaces

**Proposed in-game mechanic:** Select a desired building or crafting recipe and show missing ingredients against available inventory. Do not introduce mandatory intermediate components. Reject if existing crafting UI already provides equivalent information.

**Gameplay value:** Makes workrooms functional; reject the idea if it merely adds another mandatory crafting step.

**Balance and verification:** Avoid unnecessary new crafting stations. Existing vanilla behaviour and Kiln feasibility must be checked.


### Tool racks

**Proposed in-game mechanic:** Choose a stored pickaxe or axe and exchange it with the matching tool in your inventory, preserving durability. Useful when switching from mining to woodcutting.

**Gameplay value:** Reduces inventory management in workshops and makes tools accessible where they are used.

**Balance and verification:** Storage aspects tracked separately. Existing vanilla behaviour and Kiln feasibility must be checked.


## 7. Equipment displays


### Armour stands and mannequins

There is already functionality for this - not going to change it.

### Weapon mounts and racks

There is already functionality for this - not going to change it.


### Display cabinets

**Proposed in-game mechanic:** Place a collectable into a display position; visitors can inspect its name and description without taking it. Owners can remove it again. No stat bonus.

**Gameplay value:** Supports museums and shared collection goals; no automatic combat bonus needed.

**Balance and verification:** Storage aspects tracked separately. Existing vanilla behaviour and Kiln feasibility must be checked.


## 8. Religious and magical furniture


### Shrines

**Proposed in-game mechanic:** Example: spend an existing mana potion as an offering to receive a proposed 10-minute mana-regeneration blessing. The effect cannot stack; compare its value with simply drinking the potion before approval.

**Gameplay value:** Adds optional expedition preparation and gives temples a purpose without permanent stat inflation.

**Balance and verification:** Balance duration, cost and cooldown. Existing vanilla behaviour and Kiln feasibility must be checked.


### Statues

**Proposed in-game mechanic:** Assign a discovered lore entry to a statue and allow visitors to read it. For example, a monument in a reconstructed village could explain its history. Ordinary statues need no buff.

**Gameplay value:** Makes monuments part of storytelling; ordinary statues can remain decorative.

**Balance and verification:** Not every statue needs a gameplay effect. Existing vanilla behaviour and Kiln feasibility must be checked.


### Ritual altars and furniture

**Proposed in-game mechanic:** Select a storage furniture item and consume the agreed enchantment ingredients to convert it into a magic-storage variant, if supported. Preserve its contents and normal progression requirements.

**Gameplay value:** Creates a physical magical workshop and meaningful resource expenditure without replacing the Flame Altar.

**Balance and verification:** Preserve existing progression and Flame Altar mechanics. Existing vanilla behaviour and Kiln feasibility must be checked.


### Magical ornaments

**Proposed in-game mechanic:** Activate an ornament to provide temporary light around it for a proposed five minutes, then switch off. If ordinary lamps already do this better, reject the mechanic.

**Gameplay value:** Makes magical rooms interactive while keeping effects predictable and balanced.

**Balance and verification:** Avoid passive buff stacking. Existing vanilla behaviour and Kiln feasibility must be checked.


## 9. Other utilities and future ideas


### Clocks

**Proposed in-game mechanic:** Inspect a clock to read the current world time and, if available, time until nightfall. No change to time or sleeping rules.

**Gameplay value:** Helps players plan daylight expeditions and coordinate activities without guessing from the sky.

**Balance and verification:** Requires access to game time. Existing vanilla behaviour and Kiln feasibility must be checked.


### Musical instruments

**Proposed in-game mechanic:** Use existing performance mechanics. Only if there is a genuine gap, test a proposed short group stamina-recovery benefit for nearby listeners that ends after the performance. No stacking or combat buff by default.

**Gameplay value:** Encourages social gatherings and tavern use; music itself may be sufficient value.

**Balance and verification:** Check existing instrument mechanics. Existing vanilla behaviour and Kiln feasibility must be checked.


### Paintings

**Proposed in-game mechanic:** Assign a readable clue to a painting; visitors inspect it to discover a hint to a player-built puzzle. A hidden compartment is a separate storage proposal.

**Gameplay value:** Supports environmental storytelling and optional secrets in player-built homes.

**Balance and verification:** Hidden storage belongs in storage backlog. Existing vanilla behaviour and Kiln feasibility must be checked.


### Banners

**Proposed in-game mechanic:** Choose a settlement name or symbol and display it when inspecting the banner. No passive combat or crafting bonus; defer if there is no useful identity interface.

**Gameplay value:** Helps distinguish shared bases and rooms without rewarding players for spamming banners.

**Balance and verification:** Define scope and prevent stacking. Existing vanilla behaviour and Kiln feasibility must be checked.


### Lights and lanterns

**Proposed in-game mechanic:** Link selected lights to a switch or controller. Toggle the room lights together and retain their state after reloading. Preserve individual controls where present.

**Gameplay value:** Lets players control atmosphere and visibility without dismantling decorations.

**Balance and verification:** Check existing light controls. Existing vanilla behaviour and Kiln feasibility must be checked.


### Wells, fountains and water utilities

**Proposed in-game mechanic:** Connect a fixture to a finite water supply or deposit water into it. A player draws one container of water, reducing the supply accordingly. Do not bypass vanilla water rules.

**Gameplay value:** Makes kitchens, gardens and settlements more convenient while respecting water progression.

**Balance and verification:** Check current water mechanics. Existing vanilla behaviour and Kiln feasibility must be checked.


### Cemetery decorations and memorials

**Proposed in-game mechanic:** Assign a short inscription to a gravestone; visitors interact to read it. Useful for memorials and reconstructed settlements, with no mechanical reward required.

**Gameplay value:** Supports personal storytelling and meaningful settlement landmarks without forcing a statistical reward.

**Balance and verification:** Primarily immersive functionality. Existing vanilla behaviour and Kiln feasibility must be checked.


### Trophies

**Proposed in-game mechanic:** Inspect a trophy to read its associated creature or achievement information. Do not grant new combat bonuses for placing duplicate trophies.

**Gameplay value:** Makes collections a record of accomplishments rather than a source of extra combat power.

**Balance and verification:** Avoid duplicating existing rewards. Existing vanilla behaviour and Kiln feasibility must be checked.


### Maps and globes

**Proposed in-game mechanic:** Place a shared waypoint on a map table, for example a mining location. A teammate opens the table and selects the marker to view it on their map, if supported. No automatic exploration reveal.

**Gameplay value:** Helps cooperative players coordinate expeditions and return to points of interest; potentially a separate mod.

**Balance and verification:** May warrant a separate mod. Existing vanilla behaviour and Kiln feasibility must be checked.


### Market stalls

**Proposed in-game mechanic:** Deposit five ore and request ten wood in exchange. Another player accepts; the items exchange atomically and stock decreases. In a two-player shared household this may offer little value, so defer unless wanted.

**Gameplay value:** Enables useful player-built markets and resource exchange, with safeguards against duplication.

**Balance and verification:** May warrant a separate mod. Existing vanilla behaviour and Kiln feasibility must be checked.


### Noticeboards

**Proposed in-game mechanic:** Post a task such as Gather 50 iron ore. A teammate reads it and marks it complete after gathering; initially no automatic inventory tracking or rewards.

**Gameplay value:** Helps cooperative players coordinate building, gathering and exploration even when not online together.

**Balance and verification:** May warrant a separate mod; persistence required. Existing vanilla behaviour and Kiln feasibility must be checked.


### Secret doors and concealed panels

**Proposed in-game mechanic:** Link a concealed panel to a switch. Operating the switch opens or closes the panel, with state shared between players. Do not treat it as secure access control without verification.

**Gameplay value:** Enables hidden rooms, puzzle builds and practical private areas; not a guarantee of security.

**Balance and verification:** Check existing door functionality. Existing vanilla behaviour and Kiln feasibility must be checked.


### Animal-related decorations

**Proposed in-game mechanic:** Deposit existing animal feed in a trough. Eligible nearby animals consume it according to normal feeding rules, reducing stock. No free feed or faster breeding by default.

**Gameplay value:** Makes stables and pens functional and reduces repetitive animal care without generating free feed.

**Balance and verification:** Check existing husbandry mechanics. Existing vanilla behaviour and Kiln feasibility must be checked.


### Telescopes

**Proposed in-game mechanic:** Interact to enter a stationary magnified camera view and exit to normal control. Use it to inspect terrain from a lookout without revealing unexplored map areas or moving the character.

**Gameplay value:** Gives lookout towers a practical scouting purpose and supports exploration without automatic discovery.

**Balance and verification:** Camera and interaction support. Existing vanilla behaviour and Kiln feasibility must be checked.


## 10. Design principles

- Storage remains the first implementation priority. Other features stay in the backlog until explicitly selected.
- Prefer meaningful interactions over arbitrary statistical bonuses.
- Preserve existing vanilla functionality, comfort, recipes and progression.
- Reuse existing game mechanics and Kiln-supported capabilities where practical.
- Avoid requiring every decorative item to have a unique function; related variants can share behaviour.
- Check multiplayer synchronisation, persistence, permissions and compatibility for each implemented mechanic.
- Avoid unlimited stacking of furniture bonuses.
- Prototype one representative item before extending a mechanic to a whole furniture family.
- Do not assume that a proposed mechanic is technically possible until verified.

## 11. Individual item inventory — pending discovery

The sections above describe furniture families rather than confirmed individual assets. Expand them into an item-level inventory once the game catalogue has been inspected.

For each candidate record:

| Field | Description |
|---|---|
| In-game name | Exact display name |
| Internal asset name | Exact Kiln catalogue identifier |
| Asset ID / GUID | Verified identifiers |
| Template | Existing asset template, where applicable |
| Category | Furniture family |
| Existing functionality | Verified vanilla behaviour, including comfort |
| Proposed functionality | Player action, resulting behaviour and requirements |
| Gameplay value | Problem solved or new gameplay opportunity; explain why vanilla is insufficient |
| Technical feasibility | Unknown / supported / blocked, with evidence |
| Implementation status | Candidate / approved / prototype / implemented |
| In-game testing | Not tested / passed / failed |
| Source and game version | Evidence used to identify and verify the asset |

## 12. Catalogue discovery and maintenance

- [ ] Investigate how to enumerate or export furniture assets from Kiln.
- [ ] Identify craftable and placeable furniture, including DLC and unlockable variants.
- [ ] Cross-reference exact display names against public catalogues.
- [ ] Verify existing functionality before classifying an item as a candidate.
- [ ] Separate storage-only candidates into `Storage Catalogue.md`; cross-reference dual-purpose items.
- [ ] Populate the individual item inventory with verified identifiers.
- [ ] Record the game and Kiln versions used for discovery.
- [ ] Review feasibility only when a feature is selected for development.

### Potential reference sources

- Kiln game asset catalogue — preferred source for internal identifiers; full export not yet obtained.
- [Enshrouded Wiki — Decorations](https://enshrouded.wiki.gg/wiki/Decorations)
- [MyGames Wiki — Furniture catalogue](https://mygames.wiki/enshrouded/catalog/furniture)
- [Enshrouded Tools](https://www.enshrouded.tools/)

These public links are carried forward from the initial research discussion and have not been independently rechecked for this document. No claim of exhaustive coverage is made.
