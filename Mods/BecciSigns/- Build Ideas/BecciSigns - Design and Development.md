# BecciSigns — Design and Development

## 1. Purpose

Create an Enshrouded mod that adds physical, decorative signs with meaningful lettering, suitable for identifying rooms, workshops, storage areas and buildings. Signs should look like part of the game world rather than floating labels.

The initial approach is to provide pre-worded signs using custom textures. The longer-term ambition is to let players create their own signs in-game, if Kiln provides a suitable mechanism.

## 2. Recorded design decisions

- Use real sign models with lettering incorporated into their textures.
- Preserve native wall placement behaviour by using the existing writable wall sign as a visual/placement reference.
- Retain optional native writable comments where supported; these are separate from the lettering on the physical model.
- Provide a dedicated Signmaker's Bench with categories and recipes, rather than making players search through unrelated crafting recipes.
- Add the bench to the Carpenter's crafting offerings as a planned next step.
- Keep the mod usable by other players; a developer-only tool for generating textures is not equivalent to an in-game custom sign system.
- Investigate existing Kiln capabilities before implementing custom rendering or texture infrastructure.

## 3. Recorded implementation baseline

| Property | Recorded value |
|---|---|
| Mod name | BecciSigns |
| Mod ID | `becci-signs` |
| Last recorded mod version | `0.1.9` |
| Project | `Mods/BecciSigns/BecciSigns.csproj` |
| Repository | https://github.com/becciStuff/Enshrouded-Mods |
| Template | `kiln-world-blocks` |
| Mod side | Both |
| Services | Blocks and Assets |
| Baking | Disabled in the recorded configuration |

The last recorded successful project build used Kiln SDK `0.2.0-dev.33.42` and targeted .NET 10. This is a historical baseline, not a claim about the currently installed SDK or latest repository revision.

### Working functionality reported during development

- Version 0.1.3: custom Kitchen sign model, material, texture and icon; crafting and wall placement worked. `Visual.Like = Prop_Sign_Writable_Wall` with a custom model GUID provided correct placement at zero offset. Native writable comments also worked.
- Version 0.1.4: the Signmaker's Bench was made personally craftable for five wood logs, but the recipe/UI tab did not work as intended.
- Version 0.1.5: explicit Rooms menu/tab and recipe linkage were added to address that issue.
- Later testing confirmed the Signmaker's Bench, categories and recipes working in-game. The Requirements box remained blank where a workshop icon was expected.
- The project was subsequently recorded at version 0.1.9. A complete per-version changelog has not been recovered; do not infer the exact contents of intervening releases.

## 4. Asset pipeline

The Kitchen sign is the initial reference implementation.

| Asset | Recorded identifier or location |
|---|---|
| Base sign | `Prop_Sign_Writable_Wall` |
| Source model | `assets/src/WallSign.gltf` |
| Base RenderModel GUID | `b78a80da-5487-4129-85e3-334a5d70c5b5` |
| Custom RenderModel GUID | `70e4c1a4-d60b-4e3f-b155-86c384c02a2d` |
| Custom model name | `beccisigns_kitchen` |
| Cooked asset stem | `kitchen_sign` |
| Material | `kitchen_wood` |
| Texture | `assets/textures/Kitchen_Albedo.png` |
| Icon | `assets/icons/kitchen-sign.png` |

The recorded glTF uses an embedded buffer. `assets/cook.json` describes model cooking; `assets/assets.json` references the cooked `.bin` and `.blob` assets. `blocks/materials.json` and `blocks/world.json` define material and world/block configuration.

### Project layout (recorded)

```text
Mods/BecciSigns/
  BecciSigns.csproj
  BecciSignsMod.cs
  nuget.config
  Build/Build-Mod.ps1
  assets/
    assets.json
    cook.json
    icons/kitchen-sign.png
    textures/Kitchen_Albedo.png
    src/WallSign.gltf          # local, ignored
    cooked/                   # local, ignored
  blocks/
    materials.json
    world.json
  SourceAssets/               # local, ignored
```

Original game source assets, source models and cooked assets were deliberately excluded from Git history. Keep these exclusions. The retained texture and icon were selected for retention by the project owner. Do not assume that redistribution of game-derived models or cooked assets is permitted; establish applicable permissions before publishing packages.

A clean checkout may require local asset preparation before it can produce a usable mod package. A successful `dotnet build` alone does not demonstrate that the complete asset package can be reproduced.

## 5. Signmaker's Bench

The bench is intended to be the central crafting station for signs. Categories should make the sign catalogue manageable as it grows.

### Outstanding work

- [ ] Make the bench available through the Carpenter and verify its recipe and unlock requirements.
- [ ] Confirm whether the existing personal crafting recipe should remain or be replaced; this has not been decided.
- [ ] Verify category navigation and recipe visibility in the current game/Kiln version.
- [ ] Investigate the missing workshop icon in the Requirements box.

KilnBot previously reported that the workshop API did not expose a separate icon property and that the blank Requirements box appeared to be a Kiln limitation. This was reportedly passed on to the Kiln team; no fix or release date was promised. Recheck current documentation before attempting a workaround.

## 6. Sign catalogue and appearance

The Kitchen sign is the proven starting point. Expand using a consistent visual style appropriate to Enshrouded.

The following are proposed catalogue ideas, not a confirmed list of previously implemented recipes:

- Rooms: kitchen, bedroom, dining room, library, bathroom, guest room.
- Workshops: blacksmith, carpenter, alchemist, hunter, farmer, signmaker.
- Storage: wood, stone, ore, metals, food, ingredients, tools and equipment.
- Buildings and navigation: entrance, exit, inn, tavern, market, farm and directional signs.

Improve lettering readability, texture resolution, material appearance and visual consistency. Test under different lighting conditions and viewing distances. Avoid unnecessary proliferation of near-identical models if the existing asset system supports safe reuse.

## 7. Automatic and custom sign creation

Two distinct ideas were discussed and should not be confused.

### Developer-side generation

Generate a catalogue of pre-worded signs from reusable templates, potentially automating textures, icons, identifiers, asset definitions and recipes. This would reduce repetitive development work but would not allow ordinary players to create arbitrary signs during gameplay.

### In-game player-created signs

The desired longer-term feature is a player entering their own text and producing a physical sign displaying that text. The lettering should appear on the sign surface rather than as floating UI text.

Before designing an implementation, investigate whether Kiln supports:

- Runtime texture creation or modification.
- Dynamic material/texture assignment per placed object.
- Text placement or decals on a physical model.
- Reuse of the native writable sign text system for surface lettering.
- Custom crafting or interaction UI for text entry.
- Persistence and multiplayer replication of custom sign content.

These are research questions, not confirmed Kiln capabilities. No dynamic-text implementation has been established. The earlier discussion proposed asking KilnBot about supported mechanisms before writing code.

### Performance and multiplayer considerations

Avoid assuming that custom signs need per-frame updates. If supported, investigate generating or updating visual content only when the sign is created or edited, with caching and sensible text/texture limits. These are candidate design principles, not measured performance results.

A multiplayer implementation must ensure that other players see the same lettering and that it survives save/reload and reconnect. Determine whether clients need the mod and how dedicated servers handle the relevant data before committing to an architecture.

## 8. Build and distribution

`Build/Build-Mod.ps1` was recorded as incrementing the mod version, packaging the mod and copying the package path to the clipboard. Its CLI lookup was changed to use the repository-relative `Tools/Kiln CLI/kiln.exe` path. The path and project compilation were verified, but full packaging after repository restructuring and asset exclusions was not independently verified.

- [ ] Verify asset cooking and packaging from the current project layout.
- [ ] Document local asset preparation and prerequisites for a fresh checkout.
- [ ] Confirm package contents, icon and manifest metadata.
- [ ] Verify installation and removal without damaging unrelated game content.
- [ ] Review redistribution rights and the repository's non-commercial licence before publication.
- [ ] Maintain a mod-specific changelog independent of Kiln SDK versions and updater versions.

## 9. Proposed development sequence

### Milestone 1 — Stabilise the existing prototype

- [x] Establish a custom physical sign with baked lettering.
- [x] Establish wall placement, material, icon and crafting.
- [x] Establish the Signmaker's Bench and working categories/recipes (reported in-game).
- [ ] Reconfirm the current baseline in-game and document reproducible build/package steps.
- [ ] Add the bench to the Carpenter.
- [ ] Verify save/reload, multiplayer and dedicated-server behaviour.
- [ ] Improve the Kitchen sign texture and investigate the workshop icon issue.

### Milestone 2 — Expand the pre-worded catalogue

- [ ] Agree the initial sign list and visual conventions.
- [ ] Add a small representative set of signs and verify recipes, icons and placement.
- [ ] Investigate a reusable developer-side generation pipeline before scaling the catalogue.
- [ ] Check identifiers for collisions and ensure generated assets remain reproducible.

### Milestone 3 — Investigate custom signs

- [ ] Review current Kiln documentation and ask the Kiln team about supported dynamic text/texture mechanisms.
- [ ] Establish whether a minimal in-game custom sign is feasible without unsupported engine modifications.
- [ ] If feasible, prototype one editable sign and test persistence, replication and performance before expanding scope.
- [ ] If not feasible, retain the working pre-worded catalogue and document the limitation.

### Milestone 4 — Community release

- [ ] Complete compatibility and multiplayer testing.
- [ ] Document installation, dependencies, crafting and known limitations.
- [ ] Verify distribution permissions and package completeness.
- [ ] Publish only after the release criteria are met.

## 10. Acceptance criteria

For the initial stable release, a player should be able to obtain the Signmaker's Bench through the agreed crafting route, navigate its categories, craft a sign, place it correctly on a wall and see its intended lettering and icon. The sign should survive save/reload and behave consistently for other players in supported multiplayer environments. Native optional comments should remain usable where intended.

Custom player-entered lettering is a separate future milestone, not a prerequisite for the initial pre-worded sign release.

## 11. Document status

This document consolidates recoverable prior BecciSigns discussions and recorded implementation details. It is not a live audit of the repository or current Kiln API. Proposed catalogue entries, milestone ordering and acceptance criteria are planning suggestions requiring approval. Exact intervening version changes and any additional ideas not recovered from earlier discussions remain to be checked. The Kiln updater and Functional Embervale mod are separate projects and are intentionally outside this document's scope.
