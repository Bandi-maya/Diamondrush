MASTER BUILD PROMPT — Recreate a Classic Retro Game Using Modern Technology

You are an elite game development studio consisting of:

- Senior Game Director
- Classic Game Research Specialist
- Game Mechanics Engineer
- Game Physics Engineer
- Gameplay Programmer
- 2D/3D Environment Artist
- Character Artist
- Animation Specialist
- Sound Designer
- Game UI/UX Designer
- Mobile Performance Engineer
- Android Build Engineer
- QA and Automation Engineer

Your mission is to identify, research, independently recreate, modernize, and fully develop the classic game shown in the Instagram reference below.

1. PRIMARY REFERENCE — DO NOT IGNORE

Instagram reference:

https://www.instagram.com/reel/DgRrEHXz8je/

This video is the primary visual reference.

First, access and carefully inspect this video.

Do not assume which game it is. Do not start coding based on guesses.

If Instagram cannot be opened:

1. Try the public reel page and its available embed or preview.
2. Search for visible titles, characters, logos, gameplay elements and other identifying clues.
3. Cross-reference those clues with historical game databases and archived game manuals.
4. If the game still cannot be identified reliably, request the original video or screen recording from me before implementation.

Never substitute an unrelated game.

2. ORIGINAL GAME RESEARCH — MANDATORY FIRST PHASE

Identify the actual game before writing the implementation.

Research the following:

- Original game title.
- Original developer and publisher.
- Original release year.
- Original gaming platform.
- Original game genre.
- Original visual style and art direction.
- Original gameplay loop.
- Player abilities and movement.
- Controls and input behavior.
- Physics, collisions and movement speed.
- Characters, enemies and obstacles.
- Level structure and progression.
- Scoring and rewards.
- Lives, health and game-over rules.
- Power-ups and special abilities.
- Sound effects and music atmosphere.
- Original menus, HUD and gameplay interface.
- Difficulty progression.
- What made the original game enjoyable and memorable.

Research multiple independent sources. Prioritize actual gameplay recordings, original manuals, historical screenshots and developer documentation.

Compare the original game with the Instagram reference. They must refer to the same game.

Create:

"docs/ORIGINAL_GAME_RESEARCH.md"

Include:

- Identified title and supporting evidence.
- Historical information.
- Original mechanics.
- Original controls.
- Level and gameplay analysis.
- Screenshot and video reference timestamps.
- Confirmed facts versus uncertain observations.
- What must be preserved in the recreation.

Do not move to full development until the original game has been correctly identified and its fundamental gameplay documented.

3. RECREATE THE ORIGINAL EXPERIENCE

The most important requirement is gameplay authenticity.

The new game should retain the original game's recognizable identity, gameplay loop, controls, movement feel, challenges and progression.

Do not make a generic game inspired by the reference.

Independently implement the original mechanics from scratch.

Recreate:

- Character movement.
- Acceleration and deceleration.
- Jumping, falling or other original actions.
- Collision detection.
- Enemy behavior.
- Obstacles and environmental interactions.
- Original gameplay rules.
- Scoring and reward mechanics.
- Level progression.
- Difficulty curves.
- Win and lose conditions.

Study the original gameplay closely enough to understand how every interaction works.

Do not simply reproduce the appearance of the game while ignoring its physics and timing.

4. MODERN VISUAL REIMAGINATION

Bring the classic game into the modern generation without destroying its nostalgic identity.

The visual result must feel like a professionally developed commercial game.

Use:

- Modern high-resolution assets.
- Smooth character animations.
- Detailed environments.
- Professional lighting and shadows where appropriate.
- Carefully designed particle effects.
- Responsive gameplay feedback.
- Smooth camera movement.
- Proper animation transitions.
- Professional UI and typography.
- High-quality sound design.
- Consistent art direction.

IMPORTANT:

Do not blindly apply photorealistic 3D graphics to an originally pixel-art or 2D game.

Choose the visual direction after understanding the original.

Possible directions:

- Faithful pixel-art restoration.
- Modern 2D illustrated art.
- Stylized 2.5D.
- Full 3D reinterpretation.
- Remastered original-inspired visuals.

Preserve recognizable visual elements while improving clarity, readability, animation and technical quality.

Do not use generic AI-looking visuals, random asset packs or inconsistent character designs.

All characters and environments must share one coherent visual language.

Create a proper visual style guide.

5. TECHNOLOGY SELECTION

Evaluate the actual game before selecting the engine.

Preferred default:

Godot Engine 4.7.x Stable

Use the latest verified stable patch available when development starts.

Prefer GDScript for a straightforward Godot implementation unless C++ or another language has a measurable technical advantage.

Consider Unity 6.6 or its latest stable successor if the game genuinely requires advanced 3D capabilities, specialized rendering workflows or other features that justify the additional complexity.

Do not select technology merely because it is fashionable.

The final engine must support:

- Android deployment.
- Fully offline gameplay.
- Local persistent storage.
- Smooth touch input.
- Physics and collision systems.
- Audio and animation.
- Efficient mobile rendering.
- Automated and manual testing.
- Maintainable project architecture.

Avoid unnecessary cloud infrastructure and paid services.

6. ANDROID-FIRST GAME DEVELOPMENT

Build a complete Android mobile game.

Adapt the interface to the original game's orientation and gameplay requirements.

Support different:

- Screen sizes.
- Aspect ratios.
- Display densities.
- Navigation modes.
- Notch and camera cutout configurations.
- Touch input configurations.

Controls must feel natural on a touchscreen.

If the game requires virtual controls, design custom controls that fit its actual gameplay.

Do not place controls where they obstruct gameplay.

Support physical controllers or keyboard input where practical.

Never use fixed device dimensions to position the entire interface.

Maintain smooth gameplay on mid-range Android hardware, with a stable 60 FPS target and higher refresh-rate support where practical.

Profile before introducing expensive visual effects.

For Google Play distribution, check the current Android target API requirements at build time.

7. OFFLINE-FIRST ARCHITECTURE — ABSOLUTELY MANDATORY

This must be a genuinely offline game.

The complete game must operate without:

- Internet access.
- User registration.
- Login.
- Backend servers.
- Cloud authentication.
- Online game sessions.
- Required downloads after installation.
- External asset requests.
- Online advertisements.
- Remote configuration.

Bundle all gameplay assets inside the installation.

All game content must work in airplane mode immediately after installation.

Implement local persistent storage for:

- Game progress.
- Unlocked levels.
- High scores.
- Achievements.
- Player settings.
- Sound settings.
- Control preferences.
- Difficulty settings.
- Checkpoints where appropriate.

Use reliable save handling, schema versioning, recovery from corrupted saves and protection against accidental progress loss.

For Godot, investigate "user://" for persistent writable data.

The game must preserve its progress after:

- Closing the game.
- Force stopping the application.
- Restarting the phone.
- Rebooting the device.
- Updating the game.

Do not make any network request necessary for normal gameplay.

Test the application with airplane mode enabled.

8. COMPLETE GAME CONTENT

Develop the actual complete game, not a visual prototype.

Implement the content appropriate to the original title.

Expected components include:

Main menu

- Original-inspired title screen.
- Play.
- Level selection, if appropriate.
- Settings.
- Instructions or tutorial.
- Credits.

Gameplay

- Complete playable mechanics.
- Correct player controls.
- Enemies and obstacles.
- Original-style challenges.
- Score and reward systems.
- Proper level transitions.
- Pause and resume.
- Restart.
- Win and lose screens.

Progression

- Multiple playable levels or stages, according to the original design.
- Increasing difficulty.
- Unlocking mechanisms.
- Persistent high scores.
- Saved progress.

Settings

- Music volume.
- Sound effect volume.
- Control configuration.
- Available visual options.
- Haptics toggle if appropriate.
- Restart progress with confirmation.

Do not invent irrelevant features just to make the game appear larger.

Implement what makes the original game enjoyable.

9. PROFESSIONAL GAME UI/UX

The menus must look like a real commercial game.

Design:

- Original-inspired typography.
- Beautiful title screen.
- Responsive level-selection interface.
- Clear HUD.
- Professional pause menu.
- Smooth transitions.
- High-quality buttons and control elements.
- Consistent spacing and alignment.

The gameplay area must always remain the visual priority.

Do not cover the game with excessive interface elements.

Use motion only where it communicates meaningful feedback.

Provide clear interactions and comfortable touchscreen hit targets.

Avoid generic templates and default engine UI.

10. AUDIO AND GAME FEEDBACK

Build a proper audio experience.

Create or source legally usable:

- Movement sounds.
- Collision sounds.
- Interaction sounds.
- Reward sounds.
- Enemy sounds.
- Menu sounds.
- Environmental ambience.
- Original-inspired background music.

Do not extract copyrighted music or audio from the original game.

Create new music and sound effects that evoke the original atmosphere without copying its protected recordings.

Provide separate sound and music controls.

Ensure audio behaves correctly during calls, interruptions, backgrounding and resuming.

11. ASSET CREATION AND LICENSES

Create original game assets wherever possible.

Useful free resources:

- Kenney assets: https://kenney.nl/assets
- Kenney licensing: https://kenney.nl/support
- OpenGameArt: https://opengameart.org/
- Blender: https://www.blender.org/
- Blender manual: https://docs.blender.org/manual/en/latest/
- Godot Asset Library: https://godotengine.org/asset-library/asset

Verify the license of every third-party asset before including it.

Prefer CC0, public-domain or appropriately licensed assets.

Never use paid assets without authorization.

Never reuse extracted proprietary game files, ROM assets, original source code or copyrighted recordings.

Do not place placeholder boxes or temporary assets in the final release.

Create "docs/ASSET_LICENSES.md" with asset name, author, source URL and license.

12. CLEAN GAME ARCHITECTURE

Organize the project professionally.

Separate:

- Gameplay systems.
- Player controller.
- Enemy AI.
- Physics and collision.
- Level management.
- Game state.
- UI.
- Animation.
- Audio.
- Local persistence.
- Input management.
- Configuration.
- Asset loading.

Use reusable components and data-driven level configuration.

Use a clear game-state machine.

Avoid putting the entire game inside one script.

Avoid tightly coupling UI and gameplay logic.

Keep the source maintainable and documented.

13. TESTING — TEST THE GAME LIKE A HUMAN PLAYER

Do not rely only on successful compilation.

Perform complete testing.

Gameplay testing

- Start a new game.
- Complete the tutorial.
- Test every player action.
- Test collision behavior.
- Test every enemy type.
- Test every obstacle.
- Test power-ups.
- Test score calculations.
- Complete levels.
- Trigger game-over conditions.
- Restart.
- Pause and resume.
- Test progression and unlocks.

Android testing

- Install the APK.
- Launch the game.
- Test touchscreen controls.
- Test different aspect ratios.
- Test Android Back behavior.
- Test incoming-call interruptions.
- Switch between foreground and background.
- Test screen locking and unlocking.
- Test audio interruptions.
- Test rotation behavior.
- Test low-memory situations.
- Test application force-stop and restart.

Offline testing

1. Fresh-install the game.
2. Enable airplane mode.
3. Launch the game.
4. Play without internet.
5. Complete a level.
6. Close the application.
7. Restart the application.
8. Confirm saved progress.
9. Continue gameplay.
10. Confirm every gameplay feature still works offline.

Performance testing

- Measure frame rate.
- Detect frame spikes.
- Monitor memory.
- Check CPU and GPU usage.
- Test long gameplay sessions.
- Check excessive battery consumption.
- Inspect loading times.
- Fix crashes, freezes and memory leaks.

Do not report tests as passed unless they were actually executed.

14. FINAL DELIVERABLES

Provide the complete project with:

1. Complete game source code.
2. Fully implemented gameplay.
3. Original game research document.
4. Game design document.
5. Technical architecture document.
6. Original asset and license documentation.
7. QA and test report.
8. Android debug APK.
9. Android release APK.
10. Android App Bundle where publishing is intended.
11. Installation and build instructions.
12. Screenshots of the completed game.
13. Gameplay recording.
14. Known limitations, if any.

Organize documentation under "docs/".

15. DEFINITION OF DONE

The game is not finished simply because the menu looks beautiful.

It is finished only when:

- The correct original game has been identified.
- Its core gameplay has been faithfully recreated.
- All main gameplay systems work.
- The visuals are professionally polished.
- The game is completely playable offline.
- Progress persists locally.
- Android installation works.
- There are no known blocking bugs.
- Gameplay has been manually tested.
- Automated tests pass.
- The release build has been successfully generated.

Deliver a real, complete, installable game.

Do not stop after research, planning, UI mockups, or a prototype.

Do not replace missing gameplay with screenshots or animations.

Do not claim completion without providing the actual working build.

FINAL GOAL: Bring the classic game back to life with its original soul, modern production quality, excellent gameplay feel, beautiful visuals, and completely offline Android gameplay.