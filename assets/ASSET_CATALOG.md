# URBANYX — Asset acquisition catalog

Last reviewed: 2026-12-29  
Engine target: Godot 4.8 stable  
Platform: Android, landscape  
Visual direction: polished colorful 3D city-builder, SimCity BuildIt-like presentation (inspiration only; original game identity)  
Budget: free only

## Status legend
- **SELECTED SOURCE** — source and license are promising; still needs file acquisition and in-engine validation.
- **CANDIDATE** — useful option, but visual fit, compatibility or completeness still needs review.
- **REJECTED FOR PRIMARY ART** — technically useful but not the desired final visual style.
- **NOT ACQUIRED** — no binary asset has been committed yet.

## 1. Primary 3D art source — Grab3D City Builder Pack

**Status: SELECTED SOURCE / NOT ACQUIRED**

Source: https://grab3d.com/packs/city-builder-pack/  
Individual kit: https://grab3d.com/kits/cozy-downtown-city/  
License: CC0 1.0, public domain; commercial use and modification permitted, no attribution required according to the source.  
Formats: GLB, FBX, BLEND, USDZ, OBJ. Godot 4 supports direct GLB import.  
Scope: 373 models across 11 kits; source lists 612 MB total for GLB. Individual model downloads are free without signup. The consolidated ZIP is paid, so it is excluded from this free-only project.

Priority kits:
- Cozy Downtown City Kit — 30 models, approx. 66 MB GLB; downtown buildings, city hall, park, transit stop.
- Cozy Buildings Kit — houses, shops, public buildings and landmarks.
- Urban Street Kit — modular road tiles, street furniture, signs and city props.
- Cozy Vehicles Kit — cars, trucks, buses, construction vehicles and bikes.
- Cozy Police & Emergency Services Kit — emergency/service buildings and vehicles.
- Cozy Subway & Metro Kit — public transport assets.
- Cozy Villagers Kit — 20 rigged characters with idle, walk, run, wave and jump animations.
- Cozy Retro Shops / Gas Station & Roadside — optional variety after visual review.

Why selected: cohesive stylized art direction, designed for city builders, GLB format, CC0, real-world scale, and a playable browser demo. The source reports a median of about 17,287 triangles per model and textures up to 6K. That is not an Android performance guarantee.

Mobile import policy:
- Prefer Light variants (typically 1K textures) for distant/repeated buildings.
- Keep Full variants only for focal/landmark buildings where justified.
- Inspect triangle counts, material count, texture memory, pivots, scale and collisions.
- Create/verify LODs and use MultiMesh/instancing where appropriate.
- Profile on a real Android device before declaring performance acceptable.
- Do not import all 373 models at once; curate a first playable district.

Initial model shortlist to acquire individually:
- Corner Shop — https://grab3d.com/models/buildings/corner-shop/
- Art Deco Skyscraper — https://grab3d.com/models/buildings/art-deco-skyscraper/
- City Hall — https://grab3d.com/models/buildings/city-hall/
- Bus Station — https://grab3d.com/models/buildings/bus-station/
- City Park / City Plaza — browse from the Cozy Downtown kit page.
- Then select representative houses, apartments, shops, road modules, vehicles, trees and villagers from their matching kits.

## 2. Supplementary city kit — Low Poly City Kit

**Status: REJECTED FOR PRIMARY ART; CANDIDATE FOR PROTOTYPING ONLY**

Source: https://github.com/kayquer/kit-cidade-lowpoly  
License: CC0 1.0.  
Format: GLB.  
Scope: 207 models, including Brazilian native trees, buildings, public services, vehicles, roads and terrain. Up to 1,500 triangles per model; no textures, flat-color look.

Reason: excellent mobile efficiency and broad city-simulation coverage, but the flat low-poly aesthetic is not the chosen URBANYX look. Do not mix it into the primary art set. Could be used only for invisible collision/technical placeholders or if an individual asset passes visual review.

## 3. UI and HUD

### Free Flat Game UI Kit (83 elements)
**Status: CANDIDATE / NOT ACQUIRED**

Source: https://reodesuxz.itch.io/free-flat-game-ui-kit-83-elements  
License: free for personal and commercial projects; no attribution required; redistribution of the raw pack is prohibited by the author.  
Contents: 83 PNG UI elements, buttons, panels, bars, controls and 20 icons; 9-slice ready.
Use: possible prototype base only. Visual treatment may need adaptation; do not redistribute raw source files in this public repository unless the author explicitly permits it. Keep source link and setup notes instead.

### Flat Casual UI Free (110 sprites)
**Status: CANDIDATE / NOT ACQUIRED**

Source: https://khurdbeen.itch.io/flat-casual-ui-free  
License: CC0 according to the source.  
Contents: 110 PNG sprites, 1x and 2x, buttons, panels, progress bars, toggles and icons.
Concern: the free set is primarily blue and may not match the URBANYX visual identity. Evaluate only selected elements; avoid using it as the complete HUD without a visual pass.

## 4. Nature, terrain and environment

**Status: CANDIDATE / NOT ACQUIRED**

Search next for one coherent stylized nature collection (trees, shrubs, grass, rocks, parks) that matches the Grab3D city art. Do not combine unrelated stylized packs without checking the demo side by side.

Potential technical fallback: Poly Haven and ambientCG for CC0 PBR materials and HDRIs. Use only materials that support the stylized city art direction; realistic scanned asphalt/grass may clash with the selected buildings.

## 5. Audio

**Status: NOT SELECTED**

Need free commercial-use sources with explicit licenses for:
- city ambience and birds/parks
- traffic, cars, buses and service vehicles
- construction, demolition and upgrade sounds
- UI taps, alerts and notifications
- optional original/CC0 ambient music

No audio pack is approved yet. Record individual source and license before import; avoid unclear or attribution-restricted packs unless requirements can be met.

## 6. Gameplay systems / Godot addons

**Status: NOT SELECTED / NEEDS GODOT 4.8 TESTS**

Systems to evaluate:
- modular road and intersection generation
- grid snapping, placement preview, rotation, validation and demolition
- zoning and building upgrade stages
- vehicle pathfinding and traffic simulation
- citizen navigation and needs
- save/load and mobile input
- LOD/occlusion/instancing and streaming

Only adopt open-source plugins with a compatible license, active source repository and verified Godot 4.8 import. No plugin is marked integrated yet.

## Acquisition gate

Before any binary is added:
1. Confirm exact download URL and file.
2. Verify license and redistribution terms.
3. Download and inspect archive contents.
4. Record original author, source, license and version in a per-pack SOURCE.md.
5. Check file sizes and remove unnecessary formats; prefer GLB for Godot.
6. Import into Godot 4.8 and inspect materials, scale, orientation and warnings.
7. Test mobile rendering and memory before promotion to approved assets.

**Current truth:** this catalog and folder structure are staged in GitHub. No third-party binary asset has been downloaded or integrated yet.
