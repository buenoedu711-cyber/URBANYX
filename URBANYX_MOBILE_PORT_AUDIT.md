# URBANYX — Loopolis import and Android port audit

## Verified import
- Upstream Loopolis source is preserved under `vendor/loopolis/` on branch `loopolis-full-migration`.
- Upstream MIT license is present.
- The imported tree contains 210 files and approximately 45,937 added lines in the import commit.
- The full .NET solution restored and built successfully in GitHub Actions.
- The complete NUnit test command completed successfully.
- The default headless simulation smoke test completed successfully.
- The Godot C# project compiled successfully.
- Validation run: https://github.com/buenoedu711-cyber/URBANYX/actions/runs/52656752416

## Architecture retained
- `src/Loopolis.Core`: simulation and city systems, independent of Godot.
- `src/Loopolis.Runner`: headless simulation runner and server/IPC mode.
- `godot/`: Godot 4.4.1 .NET presentation layer.
- Core targets .NET 10; Godot project uses Godot.NET.Sdk 4.4.1.
- Original scenario catalog, save/persistence, economy, zoning, roads, power, traffic, services, policies, petitions, events, milestones, building growth/degradation, and UI scripts are included.

## Current gaps for URBANYX
- The imported project is a desktop-first 1440x900 Godot project, not yet an Android-ready release.
- No Android export preset was found in the imported Godot project tree.
- Existing input/UI needs a touch-first review and testing on real Android screen dimensions.
- The current standalone bootstrap creates a procedural map, a border highway and three starter road tiles. It does not yet implement URBANYX's required empty-land opening.
- The current building catalog/scenarios do not yet implement a mandatory first City Hall / Prefeitura progression gate.
- Existing scenarios must remain available; URBANYX's custom progression should be added without deleting Loopolis systems or scenarios.

## URBANYX product requirements
1. Android-first, landscape orientation, touch controls and readable mobile HUD.
2. Start with an undeveloped plot: no prebuilt city or scattered buildings.
3. Start with limited cash/resources.
4. Make the Prefeitura the first mandatory administrative building; subsequent services/buildings and expansions unlock through XP/levels and the city economy.
5. Preserve and integrate the imported Loopolis simulation, not replace it with a simplified prototype.
6. Keep the original upstream snapshot intact as a reference; make URBANYX adaptations in a clearly tracked layer/fork.
7. Do not generate APKs unless explicitly requested.

## Port sequence
1. Keep this import-validation checkpoint green.
2. Audit all Godot input, camera, menus, HUD, save paths, and scene dependencies for touch/mobile behavior.
3. Add a URBANYX new-city scenario and progression model using the existing Core systems; implement City Hall as the required first building without removing the original catalog.
4. Adapt menus, toolbar, top bar, map camera, minimap, panels, and dialogs for landscape touch layouts.
5. Configure Android export/signing requirements and test install/runtime behavior on Android.
6. Run the complete Core test suite and Godot build after each meaningful change; only then prepare an APK when requested.

## Safety of repository changes
The import and validation are on `loopolis-full-migration` and PR #6. Do not merge to `main` until the URBANYX adaptations and Android validation are reviewed.
