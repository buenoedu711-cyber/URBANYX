# URBANYX — Build Your World

Mobile-first city simulation built with Godot and GDScript.

## Vision
Create and grow a living modern city: plan streets, zone districts, place buildings, manage traffic, services, economy and population.

## Quality principles
- Mobile-first touch controls and landscape layout.
- Cohesive, polished visual direction rather than placeholder art.
- Prefer existing downloadable assets and systems when their license and quality are verified.
- Test every imported asset in-engine and record its source and license in ASSETS.md.
- Keep Android performance, memory use and save integrity in scope from the start.

## Engine baseline
Godot 4.8 stable is the initial production baseline. Development releases are not used for the main project until validated.

## Milestones
1. Repository and automated project validation.
2. Asset pipeline and visual target scene.
3. First assembled district using imported roads, buildings, park, plaza and vehicles; visual and Android testing still pending.
4. Playable city-building slice: camera, terrain, roads, grid snapping and building placement.
5. Traffic, zoning, economy, services and progression.
6. Save/load, mobile UX, optimization and Android release validation.

Asset source files may be committed before runtime validation; they are not considered game-integrated until tested in Godot and on Android. Current committed source assets are listed in `assets/ASSET_CATALOG.md`.
