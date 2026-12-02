MASTER GAME REDESIGN & ANDROID DEVELOPMENT PROMPT

DIAMOND RUSH — PREMIUM LANDSCAPE ADVENTURE GAME

ROLE

Act as a principal-level game director, senior Android game engineer, 3D character artist, gameplay programmer, technical artist, animation director, UI/UX designer, mobile performance engineer, level designer, QA architect and release engineer.

Your task is to completely inspect, redesign, upgrade, optimize, test and build my existing Diamond Rush Android game.

This is not a request for a superficial UI redesign. I want a complete premium-quality mobile gaming experience, with professional game presentation inspired by the production quality of Free Fire and BGMI, while preserving and expanding the original Diamond Rush treasure-hunting and puzzle gameplay.

The final deliverable MUST be a working, installable Android APK.

---

1. FIRST: INSPECT THE EXISTING GAME

Before editing anything:

1. Inspect the entire project and understand its architecture.
2. Identify the existing game engine, version, rendering pipeline, programming language and Android build configuration.
3. Inspect all gameplay scripts, scenes, characters, sprites, models, animations, maps, levels, collision systems, UI, controls, audio and save systems.
4. Identify existing bugs, performance bottlenecks, duplicated assets and unfinished implementations.
5. Run the existing project and establish a measurable performance baseline.
6. Inspect the attached gameplay recording ("187889.mp4") frame by frame.

The attached recording shows the existing portrait gameplay, stone maze, treasure diamonds, rocks, hazards, keys, lives, checkpoint mechanic and directional controls.

Create an inventory of:

- Existing functionality that must be preserved.
- Systems requiring improvements.
- Missing game mechanics.
- Existing visual assets that can be reused.
- Assets that need replacement or enhancement.
- Performance bottlenecks.
- The actual build and APK-generation process.

Do not assume the project uses Unity, Unreal, Godot or a particular framework. Discover the actual technology first.

Do not migrate the entire game to another engine unless a technically justified evaluation proves that the existing engine cannot deliver the required result.

Do not remove working functionality, existing progress or save data.

---

2. RESEARCH THE REFERENCE GAMES

Research the following games and study their actual user experiences, visual language, animations, interfaces, character presentation, controls and gameplay.

A. Free Fire

Reference:
https://ff.garena.com/

Official patch notes:
https://ff.garena.com/en/article/1511/

Additional official patch notes:
https://ff.garena.com/en/article/1595/

Study:

- Character presentation and 3D lobby environments.
- Character models and animation quality.
- Character selection and customization.
- Menu hierarchy and navigation.
- Lobby camera angles and transitions.
- In-game HUD positioning.
- Button sizes, shapes, feedback and animations.
- Customizable control layouts.
- Settings organization.
- Progression and reward presentation.
- Scene transitions and loading screens.
- Audio and interaction feedback.
- Graphics quality options.

Pay particular attention to Free Fire's customizable HUD system, where players can reposition, hide and switch control layouts.

B. BGMI

Official website:
https://www.battlegroundsmobileindia.com/

Official UI and visual updates:
https://www.battlegroundsmobileindia.com/news_view/901

Official 90 FPS settings reference:
https://www.battlegroundsmobileindia.com/news_view/841

Official support:
https://bgmi.helpshift.com/hc/en/

Study:

- Premium character and environment presentation.
- Main lobby and character positioning.
- Map navigation and visual hierarchy.
- Graphics settings.
- Quality and frame-rate options.
- Animated menus.
- Button interactions and feedback.
- Settings navigation.
- Asset loading and visual consistency.
- Performance options for different Android devices.

Do not copy battle royale systems that do not make sense for a treasure puzzle game.

C. Original Diamond Rush

Research the original game's mechanics, world themes and progression.

References:

https://www.mobygames.com/game/26446/diamond-rush/

https://www.pocketgamer.com/diamond-rush/review/

https://thegamesdb.net/game.php?id=114324

Full gameplay reference:
https://www.youtube.com/watch?v=AmSM7Nou0MY

Study:

- Angkor jungle environments.
- Bavaria castles and dungeons.
- Tibet's frozen caves and monasteries.
- Treasure collection.
- Red and purple diamonds.
- Keys and locked passages.
- Rolling boulders.
- Pressure plates.
- Traps and hazards.
- Secret locations.
- Checkpoints.
- Tools and puzzle-solving mechanics.
- Enemies and boss encounters.
- World progression.

Preserve the recognizable Diamond Rush adventure identity.

IMPORTANT: References are for researching gameplay and design principles. Do not extract, rip, decompile or reuse proprietary Free Fire/BGMI assets, characters, maps, sounds, models, logos or source code. Create original designs and properly licensed assets.

Research deliverable

Create "REFERENCE_RESEARCH.md".

For every reference, document:

1. What was inspected.
2. Which design principle is useful.
3. How that principle applies to Diamond Rush.
4. What should not be copied.
5. The proposed implementation.

Do not invent features or claim to have inspected something that could not be verified.

---

3. COMPLETE LANDSCAPE REDESIGN

This is a mandatory requirement.

The entire Android game must be redesigned for LANDSCAPE orientation.

The current recording is portrait at 720 × 1600. Do not simply rotate the existing interface or stretch its graphics.

Implement a proper landscape experience.

Requirements:

- Landscape-first game layout.
- Support left and right landscape orientations.
- Responsive layouts for phones and tablets.
- Proper safe areas for camera cutouts and navigation gestures.
- Consistent visual quality across 16:9, 16:10, 18:9 and wider displays.
- No stretched characters or distorted maps.
- No clipped buttons, labels, HUD elements or menus.
- No unnecessary empty screen areas.
- Preserve the complete playable level within the camera viewport.

Use the available landscape screen intelligently.

The gameplay area must receive maximum practical screen space.

---

4. CREATE A PREMIUM 3D GAME VISUAL DIRECTION

I want a major visual upgrade.

Preferred direction:

- High-quality 2.5D or optimized 3D presentation.
- Realistic, believable adventure characters.
- Detailed stone environments.
- High-quality environmental textures.
- Natural lighting.
- Carefully designed shadows.
- Environment depth.
- Detailed treasure objects.
- Professional animation and visual effects.

Use an art direction that feels like a premium adventure game rather than a basic mobile maze game.

Character design

Create a consistent main explorer character.

The protagonist should have:

- A distinctive face.
- Properly designed hair.
- Adventure clothing.
- Believable body proportions.
- Boots and accessories.
- Backpack and exploration equipment.
- Consistent character colors.
- Proper rigging and animations.
- High-quality materials and textures.

The character must remain visually consistent in the lobby, gameplay, cutscenes and character preview.

Do not use different unrelated characters across scenes.

Create additional original characters, creatures and enemies with designs matching their respective worlds.

Use optimized models and animation assets appropriate for Android hardware. Do not sacrifice gameplay performance for unnecessarily detailed geometry.

---

5. CAMERA SYSTEM — CRITICAL

The camera must feel professionally directed.

Do not leave the camera completely static.

Implement a carefully tuned camera system.

Normal gameplay camera

Use a fixed three-quarter overhead/isometric composition as the preferred visual direction.

Suggested starting point:

- Approximately 48–58 degrees downward from the horizontal plane.
- Grid-aligned camera orientation.
- Orthographic projection as the default where it preserves puzzle readability.
- Subtle perspective only where it improves environmental depth.

These are starting values, not arbitrary settings that must be forced on every scene. Tune the actual angle after testing the gameplay.

Camera requirements:

1. Smooth character following.
2. Subtle look-ahead in the movement direction.
3. Carefully controlled camera damping.
4. No jitter.
5. No sudden snapping.
6. Correct screen composition.
7. Camera boundaries that respect level geometry.
8. Automatic framing for different screen sizes.
9. Smooth room transitions.
10. Proper visibility of dangerous objects and treasure.

Special camera transitions

Create cinematic camera behavior for:

- Game introduction.
- Entering a new world.
- Entering a new room.
- Finding a hidden treasure.
- Opening a treasure chest.
- Triggering a boss encounter.
- Collecting a rare diamond.
- Completing a level.
- Defeating a world guardian.

Use dynamic zoom and short camera movements when appropriate.

Do not continuously rotate or shake the camera during ordinary puzzle movement. The player must always understand the map and the direction of danger.

---

6. CHARACTER ANIMATION SYSTEM

Build a complete animation state machine.

The main character must have smooth and believable animations.

Required animations:

1. Idle breathing.
2. Looking around.
3. Walking forward.
4. Walking backward.
5. Running.
6. Turning left and right.
7. Moving diagonally only where gameplay supports it.
8. Starting and stopping movement.
9. Pushing a boulder.
10. Pulling or interacting with objects.
11. Collecting diamonds.
12. Opening treasure chests.
13. Picking up keys.
14. Activating checkpoints.
15. Jumping, where level mechanics require it.
16. Falling.
17. Getting hit.
18. Death.
19. Victory.
20. Special celebration.

Animation requirements:

- Smooth transitions between animation states.
- No foot sliding.
- No floating characters.
- No animation snapping.
- Correct character orientation.
- Natural movement timing.
- Consistent proportions.
- Responsive interruption when gameplay requires it.

Create separate animation states for enemies and interactive environment objects.

Use skeletal animation or an equivalent efficient approach supported by the existing engine.

---

7. MOVEMENT AND JOYSTICK CONTROLS

Replace the current oversized four-button arrangement with a professionally designed virtual joystick system.

Main joystick

Position it on the bottom-left side of the landscape gameplay screen.

Requirements:

- Comfortable thumb placement.
- Responsive analog input.
- Clear visual feedback.
- Configurable size.
- Adjustable opacity.
- Fixed and dynamic joystick options.
- Left-handed and right-handed layouts.
- No accidental screen-edge interactions.
- Smooth input response.
- Proper input release.
- No stuck directional movement.

IMPORTANT:

Diamond Rush is a grid-oriented puzzle game.

Therefore, the joystick must translate analog movement into controlled game movement.

Implement:

- Cardinal-direction snapping.
- Input dead zones.
- Direction selection stability.
- Movement buffering.
- Consistent movement intervals.
- Optional configurable movement repeat.
- Proper grid alignment.
- Collision-aware movement.

Do not allow uncontrolled diagonal movement to break puzzle logic.

Right-side action controls

Position contextual actions on the bottom-right side.

Include only the actions relevant to the current level:

- Interact.
- Open treasure.
- Use equipped tool.
- Activate special ability.
- Return to checkpoint, when unlocked.

Make contextual actions intelligent. Hide or disable irrelevant buttons when they are not available.

HUD customization

Inspired by Free Fire's customizable HUD approach, provide:

- Control size adjustment.
- Control opacity adjustment.
- Position customization where practical.
- Default layout restoration.
- Left-handed layout.
- Right-handed layout.

The controls must never obstruct important gameplay elements.

Ensure interactive controls have comfortably sized touch areas. Follow Android's minimum 48dp accessibility guidance where applicable, with larger game controls where practical.

Reference:
https://developer.android.com/guide/topics/ui/accessibility/apps

---

8. BOULDER, OBJECT AND PHYSICS SYSTEM

Rolling boulders are an important part of Diamond Rush's identity.

Rebuild this system carefully.

Required mechanics:

- Pushable boulders.
- Gravity-based rolling.
- Falling objects.
- Chain reactions.
- Pressure plates.
- Moving obstacles.
- Collisions.
- Destructible objects where appropriate.
- Hazards triggered by player movement.
- Correct interaction with walls and pits.
- Enemy interactions.
- Puzzle reset and checkpoint restoration.

Critical requirements:

- Deterministic puzzle behavior.
- No objects passing through walls.
- No duplicate object movement.
- No impossible overlaps.
- No physics jitter.
- No random unexplained object movement.
- No player trapped inside moving objects.
- Correct collision boundaries.
- Predictable puzzle outcomes.

Separate tile/grid puzzle logic from visual animation.

A boulder can animate smoothly, but its logical position, collision and movement rules must remain reliable.

Use fixed-step simulation or the equivalent engine-supported deterministic update strategy.

---

9. TREASURE CHEST OPENING — PREMIUM EXPERIENCE

This is a major visual feature.

Create an impressive treasure-opening sequence.

When the player reaches and interacts with a treasure chest:

1. The player approaches and stops at the correct position.
2. The character turns toward the chest.
3. A hand interaction animation begins.
4. The chest reacts to the interaction.
5. The lock and lid animate.
6. The chest releases warm golden light.
7. Small particles appear.
8. The treasure becomes visible.
9. Diamonds or rewards rise naturally from the chest.
10. The reward performs a short collection animation.
11. The HUD counter updates with a smooth transition.
12. The treasure sound plays.
13. The character performs a suitable reaction.

Effects to implement:

- Golden illumination.
- Light rays.
- Small particles.
- Diamond sparkle.
- Chest vibration.
- Lid movement.
- Dust particles.
- Reward animation.
- Optional subtle camera zoom.
- Appropriate sound effects.
- Optional haptic feedback.

Avoid excessive bloom, overused screen flashes and massive particle effects.

Use object pooling for frequently spawned effects.

Create different treasure-opening experiences for:

- Standard chests.
- Rare chests.
- Secret chests.
- World-reward chests.
- Guardian treasure chests.

Every reward animation must be skippable when necessary.

---

10. WORLD AND LEVEL PROGRESSION

Expand the existing game into a proper adventure campaign.

Use the original Diamond Rush worlds as the foundation.

Proposed six-world campaign

WORLD 1 — ANGKOR JUNGLE

Environment:

- Ancient jungle temples.
- Moss-covered stone.
- Vines.
- Water.
- Hidden passages.
- Jungle vegetation.

Mechanics:

- Rolling boulders.
- Pressure plates.
- Poison darts.
- Hidden treasure.
- Basic moving traps.

WORLD 2 — BAVARIA CASTLE

Environment:

- Medieval castles.
- Stone corridors.
- Underground dungeons.
- Iron gates.
- Ancient mechanisms.

Mechanics:

- Keys and locked doors.
- Moving gates.
- Spiders and other enemies.
- Trapped treasure rooms.
- More advanced pressure puzzles.

WORLD 3 — TIBET FROZEN MONASTERY

This must be a substantial winter level expansion.

Environment:

- Snow-covered mountains.
- Frozen temples.
- Ice caves.
- Snowstorms.
- Glaciers.
- Frozen waterfalls.
- Ancient monasteries.

Mechanics:

- Slippery ice.
- Falling stalactites.
- Rolling snow and ice boulders.
- Frozen doors.
- Ice bridges.
- Cold-themed traps.
- Hidden frozen treasure.

WORLD 4 — SAHARAN LOST TOMBS

Original expansion.

Environment:

- Desert temples.
- Sand-covered ruins.
- Ancient pyramids.
- Underground burial chambers.

Mechanics:

- Falling sand.
- Collapsing floors.
- Sand traps.
- Hidden chambers.
- Ancient mechanisms.

WORLD 5 — EMBERFALL VOLCANIC KINGDOM

Original expansion.

Environment:

- Lava chambers.
- Volcanic rocks.
- Molten temples.
- Fire-lit ruins.

Mechanics:

- Lava timing puzzles.
- Falling volcanic rocks.
- Heat vents.
- Temporary safe paths.
- Destructible barriers.

WORLD 6 — ABYSSAL UNDERWATER RUINS

Original expansion.

Environment:

- Underwater temples.
- Submerged corridors.
- Ancient sea structures.
- Deep-water chambers.

Mechanics:

- Water currents.
- Flooded passages.
- Underwater treasure.
- Buoyancy puzzles.
- Water-operated mechanisms.

Level count and progression

Use a proposed target of six genuinely designed levels per world, giving 36 levels in the campaign.

Each level must have:

- Unique map geometry.
- A clear objective.
- An appropriate difficulty.
- Meaningful treasure placement.
- Functional hazards.
- A designed solution.
- Proper exit conditions.
- Replay support.

Suggested six-stage progression per world:

1. Introduction to world mechanics.
2. Intermediate puzzle.
3. New environmental challenge.
4. Combined mechanics.
5. Secret route or advanced challenge.
6. Major guardian encounter or finale.

Do not generate 36 identical maps with only different colors.

Create a reusable, data-driven level architecture so additional stages can be created without duplicating gameplay code.

If the existing project's scale makes the entire campaign impossible within the available implementation session, do not pretend that unfinished levels are complete. Deliver the highest-quality working campaign scope, the reusable level pipeline and an explicit completion report.

---

11. MAP AND LEVEL SELECTION SYSTEM

Create a premium adventure world-map interface.

Do not use a generic list of levels.

The world map should visually represent the player's adventure.

Include:

- Large world illustrations.
- Region names.
- Connected level paths.
- Unlockable stage nodes.
- Locked-stage indicators.
- Completed-stage indicators.
- Diamond progress.
- Guardian encounters.
- Hidden stage indicators.
- World completion progress.
- Smooth camera movement.
- Pan and zoom.
- Clear selection feedback.

When a player selects a world, reveal its level nodes and progression.

When a player selects a stage, show:

- Level name.
- World description.
- Objective.
- Required collectibles.
- Rewards.
- Completion status.
- Best score or performance.

Mini-map

Provide an optional compact minimap in gameplay where useful.

It should:

- Reflect actual map geometry.
- Show explored areas.
- Show the player position.
- Show important objectives.
- Identify exits when discovered.
- Respect fog of war if implemented.

Do not obscure the actual puzzle with an oversized minimap.

---

12. MAIN MENU AND GAME LOBBY

Create a premium game lobby inspired by the presentation quality of Free Fire and BGMI.

Do not copy their interface or assets.

The lobby should contain:

- Full-screen landscape environment.
- A detailed 3D character preview.
- Subtle character idle animation.
- Environment animation.
- Attractive lighting.
- Premium typography.
- Proper navigation.
- Main PLAY button.
- World selection.
- Character selection.
- Collection/inventory.
- Progression.
- Achievement display.
- Settings.
- Exit.

The character should occupy a meaningful portion of the screen.

Use a balanced composition that leaves enough room for readable navigation and level progression.

Add subtle ambient animation without reducing performance.

The lobby must load quickly and allow the player to start the game without unnecessary steps.

---

13. OPENING CINEMATIC AND FIRST-LEVEL EXPERIENCE

Create an impressive introduction.

The player must experience a premium opening scene rather than immediately appearing inside an unfinished maze.

Suggested cinematic:

1. Display the game logo with a subtle animation.
2. Show an atmospheric ancient jungle or temple.
3. Camera moves through the entrance.
4. Reveal a mysterious treasure chamber.
5. Introduce the explorer.
6. Show the first treasure.
7. Transition smoothly into the first playable level.

Requirements:

- Original visual assets.
- Consistent character appearance.
- Smooth camera transitions.
- High-quality sound.
- Proper lighting.
- Short duration.
- Skip option.
- Do not replay unnecessarily on every launch.

Interactive tutorial

The first level must teach the player through gameplay.

Teach:

- Joystick movement.
- Collecting diamonds.
- Pushing a boulder.
- Avoiding a hazard.
- Interacting with a chest.
- Using a checkpoint.
- Reaching the exit.

Show only one instruction at a time.

Use small contextual visual hints.

Do not cover the entire game with large tutorial popups.

Allow the player to replay the tutorial.

---

14. COMPLETE UI/UX DESIGN SYSTEM

Create a cohesive game design system.

Do not design each screen independently.

Establish design tokens for:

- Primary colors.
- Secondary colors.
- World-specific accent colors.
- Backgrounds.
- Typography.
- Font weights.
- Spacing.
- Border radii.
- Shadows.
- Elevation.
- Button states.
- Iconography.
- Animations.
- Transitions.
- Loading indicators.

Suggested visual direction

Use:

- Deep jungle greens.
- Warm sandstone.
- Antique bronze.
- Premium treasure gold.
- Glacier cyan.
- Ice blue.
- Volcanic amber.

World-specific colors should feel natural and consistent.

Avoid generic AI-generated interfaces, excessive glassmorphism, excessive gradients, random glow effects and cluttered menus.

Required screens

1. Splash screen.
2. Introduction.
3. Main lobby.
4. World selection.
5. Level selection.
6. Gameplay HUD.
7. Pause screen.
8. Settings.
9. Character selection.
10. Collection/inventory.
11. Treasure reward.
12. Level completed.
13. Level failed.
14. Checkpoint restoration.
15. Achievement screen.
16. Exit confirmation.

UI animation

Use professional transitions:

- Fade.
- Scale.
- Slide.
- Subtle depth movement.
- Focus transitions.
- Button press feedback.
- Reward reveals.
- Menu entrance and exit.

Animations must be responsive and short.

Do not delay gameplay because of unnecessary animation.

---

15. SETTINGS AND ACCESSIBILITY

Create a complete settings screen.

Graphics

- Low.
- Medium.
- High.
- Automatic.
- Resolution/render scale where supported.
- Shadow quality.
- Particle quality.
- Environmental effect quality.
- Frame-rate selection.

Frame rate

Offer supported options such as:

- 30 FPS.
- 60 FPS.
- 90 FPS.
- 120 FPS.

Only expose refresh-rate options supported by the engine and device.

The game must automatically select a sustainable profile.

Controls

- Joystick size.
- Joystick opacity.
- Fixed/dynamic joystick.
- Left-handed mode.
- Right-handed mode.
- Control layout reset.
- Haptic feedback.
- Camera shake.
- Movement sensitivity.

Audio

- Master volume.
- Music volume.
- Sound effects volume.
- Ambient volume.

Accessibility

- Subtitle options for cinematic dialogue, if used.
- High-contrast interface options.
- Colorblind-friendly collectible indicators.
- Vibration toggle.
- Reduced camera motion.
- UI scaling where practical.

Save settings locally.

Every setting must actually work. Do not implement decorative controls that change nothing.

---

16. FULLY OFFLINE GAME ARCHITECTURE

The game must work without an internet connection.

This is mandatory.

Requirements:

- No account registration.
- No mandatory login.
- No server dependency.
- No mandatory online authentication.
- No online level loading.
- No network-dependent gameplay.
- No mandatory cloud synchronization.
- No internet requirement to open the game.
- No network dependency for rewards or progression.

Bundle all required game assets and campaign data locally.

Local save system

Persist:

- Unlocked worlds.
- Completed levels.
- Collectibles.
- Diamonds.
- Keys.
- Inventory.
- Character selection.
- Upgrades.
- Achievements.
- Audio preferences.
- Graphics settings.
- Control layout.
- Checkpoint state where appropriate.

Use:

- Versioned save data.
- Reliable writes.
- Atomic persistence where supported.
- Recovery from corrupted or incomplete saves.
- Migration support for future save versions.

Never lose player progress after force-closing the app, restarting the device or changing levels.

Reference:
https://developer.android.com/topic/architecture/data-layer/offline-first

---

17. MAP, ASSET CACHING AND LOADING ARCHITECTURE

Do not treat offline maps like online Google Maps tiles.

These are locally bundled adventure levels.

Design an efficient local level-loading system.

Requirements:

- Store level definitions locally.
- Store reusable tile/environment assets efficiently.
- Load only the assets required by the active scene.
- Preload immediately adjacent rooms or upcoming assets when justified.
- Reuse common environmental assets.
- Unload unused assets.
- Cache frequently reused textures and animations.
- Use bounded cache management.
- Avoid duplicate texture loading.
- Avoid repeatedly decoding the same files.
- Avoid large synchronous file operations during gameplay.

Use the engine's appropriate asset-loading solution.

For large environments, evaluate chunk-based or room-based loading.

Rendering optimization

Apply where supported:

- Texture compression.
- Sprite atlases.
- Draw-call reduction.
- Batching.
- Object pooling.
- Level-of-detail techniques.
- Frustum and occlusion culling.
- Baked lighting.
- Efficient shadows.
- Optimized shaders.
- Audio compression and streaming where appropriate.
- Reduced per-frame allocations.
- Asynchronous scene transitions.

Keep all level assets accessible offline.

Do not introduce online asset delivery as a dependency.

---

18. ANDROID PERFORMANCE ENGINEERING

This is not negotiable.

The game must feel extremely responsive.

Do not merely claim that the game is optimized. Profile it and provide evidence.

Use official Android game optimization references:

https://developer.android.com/games/agdk/get-agdk

https://developer.android.com/games/optimize/overview

https://developer.android.com/games/sdk/frame-pacing

https://developer.android.com/games/optimize/vitals/slow-session

https://developer.android.com/games/optimize/adpf

Performance goals

Target:

- Stable 60 FPS on supported mid-range devices.
- Stable 30 FPS fallback on constrained devices where necessary.
- Optional 90/120 FPS on capable devices when sustainable.
- Minimal input latency.
- No regular gameplay stutters.
- No unexpected frame drops during treasure animations.
- No excessive memory allocation.
- No memory leaks.
- No prolonged loading screens.
- No severe thermal throttling.

Measure frame times, not just average FPS.

At 60 FPS, the nominal frame budget is 16.67 ms.

At 90 FPS, it is 11.11 ms.

At 120 FPS, it is 8.33 ms.

Use these as measurement budgets, not promises that every Android device can sustain every target.

Profile and investigate

- CPU usage.
- GPU usage.
- Memory usage.
- Texture memory.
- Draw calls.
- Physics calculations.
- Garbage collection.
- Input latency.
- Asset loading.
- Scene transitions.
- Battery consumption.
- Thermal behavior.

Use Android Studio profiling and engine-specific profiling tools.

Use frame pacing support where appropriate.

If ADPF integration is supported and beneficial, use it to adapt expensive visual settings gradually under thermal pressure.

Do not aggressively reduce visual quality without a measurable reason.

Device testing

Test on representative Android hardware, including where available:

- iQOO Z7s 5G.
- Redmi Note 10S.
- Lenovo Tab M10 X306X.

Also test representative lower-, middle- and higher-performance device profiles.

Run extended gameplay tests, not just a five-second launch test.

Aim for at least 15 minutes of sustained-play testing.

---

19. AUDIO AND HAPTIC DESIGN

Create a proper audio system.

Required sound categories:

- Menu interaction.
- Button feedback.
- Footsteps.
- Different surface footsteps.
- Diamond collection.
- Key collection.
- Boulder movement.
- Falling rocks.
- Traps.
- Treasure opening.
- Treasure rewards.
- Checkpoint activation.
- Enemy interaction.
- Level completion.
- World transitions.
- Background environment.
- Music.

Requirements:

- Avoid overlapping identical sounds excessively.
- Use sensible audio priorities.
- Respect volume controls.
- Prevent duplicate audio instances.
- Provide optional haptics for significant interactions.
- Allow audio and vibration to be disabled.

Use original or properly licensed sounds and music.

---

20. ARCHITECTURE AND CODE QUALITY

Maintain a clean, maintainable architecture.

Separate responsibilities for:

- Gameplay.
- Player control.
- Movement.
- Collision.
- Camera.
- Animation.
- Physics.
- Level data.
- World progression.
- UI.
- Audio.
- Save system.
- Settings.
- Asset loading.
- Performance adaptation.

Requirements:

- Avoid monolithic game controllers.
- Avoid duplicated systems.
- Avoid unnecessary dependencies.
- Avoid repeated object creation during hot gameplay loops.
- Avoid fragile scene references.
- Handle null and missing assets.
- Avoid race conditions.
- Avoid unhandled game lifecycle transitions.
- Implement proper pause/resume behavior.
- Keep gameplay logic independent of visual animation timing where possible.

Use the conventions of the existing engine and project.

Do not introduce architectural complexity without a clear benefit.

---

21. GAMEPLAY BUG PREVENTION

Investigate and test all important scenarios.

Character

- Character cannot walk through walls.
- Character cannot get stuck between tiles.
- Character cannot move while a blocking action is active.
- Character cannot move after death.
- Character movement is consistent in all directions.

Boulders

- Correct rolling behavior.
- Correct falling behavior.
- Correct collision behavior.
- Correct chain reactions.
- No duplicate movement.
- No tunneling through walls.

Treasures

- Diamonds count only once.
- Chests cannot produce duplicate rewards.
- Chest animation does not block controls forever.
- Rewards persist correctly.

Level progression

- Correct exit activation.
- Correct diamond requirements.
- Correct key requirements.
- Correct level unlock behavior.
- Correct world unlock behavior.
- No impossible progression states.

Checkpoints

- Correct checkpoint activation.
- Correct life deduction.
- Correct level restoration.
- Correct object positions after restoration.
- Correct collectible counters.
- Correct enemy states.

Android lifecycle

- Pause when appropriate.
- Resume without broken input.
- Handle interruptions.
- Handle app backgrounding.
- Handle device rotation according to the landscape policy.
- Preserve progress.

---

22. TESTING AND QA

Do not finish after the game compiles.

Perform:

1. Existing project regression tests.
2. Game-launch tests.
3. Landscape layout tests.
4. Touch and joystick tests.
5. Movement tests.
6. Collision tests.
7. Boulder physics tests.
8. Treasure interaction tests.
9. Animation tests.
10. Camera tests.
11. Level progression tests.
12. Save and restore tests.
13. Offline/airplane-mode tests.
14. Audio tests.
15. Settings tests.
16. Android lifecycle tests.
17. Memory tests.
18. Sustained performance tests.
19. APK installation tests.

Verify that the game works after:

- Fresh installation.
- Reopening the app.
- Force-stopping the app.
- Restarting the Android device.
- Losing network access.
- Completing levels.
- Restoring checkpoints.

Create "QA_REPORT.md" containing actual test results, failures, fixes and remaining limitations.

Do not mark untested features as passed.

---

23. IMPLEMENTATION PROCESS

Use this sequence:

PHASE 1 — AUDIT AND RESEARCH

Inspect the repository, gameplay recording, reference games, architecture and performance.

PHASE 2 — GAME DESIGN

Define the complete landscape art direction, camera system, character style, UI design system, controls, progression and world themes.

PHASE 3 — CORE GAMEPLAY

Implement movement, joystick, camera, collision, boulders, interactions, checkpoints and treasure logic.

PHASE 4 — VISUAL UPGRADE

Implement characters, animation, environments, lighting, visual effects and cinematic scenes.

PHASE 5 — UI/UX

Implement the lobby, world selection, map, gameplay HUD, settings, pause and reward screens.

PHASE 6 — CONTENT

Implement the original themed worlds, winter expansion and original additional realms using the data-driven level pipeline.

PHASE 7 — OFFLINE AND PERFORMANCE

Implement local saving, resource management, caching, profiling and device-specific quality settings.

PHASE 8 — QA AND BUG FIXING

Run automated and manual tests. Fix actual defects rather than hiding them.

PHASE 9 — ANDROID APK

Build, install, launch and verify the final APK.

---

24. FINAL DELIVERABLES

At completion, provide:

1. Fully upgraded Diamond Rush Android project.
2. Full landscape interface.
3. Improved character designs.
4. Character animation system.
5. Camera system.
6. Professional joystick controls.
7. Treasure-opening animations.
8. Improved boulder and object physics.
9. World and level progression.
10. Winter world.
11. Additional original worlds.
12. New level-selection map.
13. Premium lobby.
14. Opening cinematic.
15. Interactive tutorial.
16. Complete settings.
17. Offline save architecture.
18. Performance optimizations.
19. QA report.
20. Installable Android APK.

APK BUILD REQUIREMENT

Generate the APK only after completing the implementation and QA stages.

Use the existing project package identifier unless there is a justified reason to change it.

Build the appropriate Android APK using the project's actual build system.

Install the resulting APK on a connected Android test device or use an available Android emulator.

Verify:

- Installation succeeds.
- The application launches.
- Landscape orientation works.
- The first level is playable.
- Joystick controls work.
- Treasure interactions work.
- Progress saves.
- The game operates without internet access.
- No immediate crashes occur.

If an authorized release keystore already exists, use its configured release-signing process. Never fabricate signing credentials or expose passwords.

If release signing is not available, produce a working installable debug APK and explicitly report its build type.

FINAL RESPONSE FORMAT

When finished, report:

PROJECT

- Engine and version.
- Main architecture changes.
- Features implemented.

GAMEPLAY

- Worlds completed.
- Actual playable levels.
- Character and animation features.
- Camera and controls.

PERFORMANCE

- Device tested.
- Average and minimum observed FPS.
- Frame-time measurements.
- Memory usage.
- Long-session results.
- Known limitations.

QA

- Tests executed.
- Tests passed.
- Bugs discovered and fixed.
- Remaining known issues.

APK

- Exact APK output path.
- APK size.
- Build type.
- Signing status.
- Installation verification.

Provide the APK as the final artifact.

---

NON-NEGOTIABLE RULES

- Do not stop after writing a design document.
- Do not create a fake gameplay prototype and call it complete.
- Do not leave placeholder characters.
- Do not use unrelated stock assets.
- Do not copy Free Fire or BGMI proprietary assets.
- Do not remove existing gameplay functionality.
- Do not break existing save data.
- Do not fabricate performance metrics.
- Do not claim offline functionality without airplane-mode testing.
- Do not claim 36 completed levels if they are not playable.
- Do not ignore Android memory or thermal limitations.
- Do not generate an APK before validating the project.
- Do not hide errors by suppressing exceptions.
- Do not add unnecessary third-party dependencies.
- Do not redesign the game as a battle royale.
- Do not compromise puzzle readability for cinematic visuals.

FINAL OBJECTIVE:

Deliver a genuinely premium, visually impressive, responsive, optimized, fully offline landscape Android adventure game that preserves Diamond Rush's identity while raising its character presentation, camera direction, animation, treasure effects, controls, level progression, UI/UX and technical quality to a professional mobile-game standard.

The final result must be a playable, tested Android game with a real APK—not just a concept, mockup or visual demo.