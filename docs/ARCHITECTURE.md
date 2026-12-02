# Next Po! architecture

This describes the office prototype, including the first Story Mode changes. The [game design](GAME_DESIGN.md) records confirmed future behavior.

## Runtime and interaction

- [Project settings](../project.godot) declare Godot 4.7 and GL Compatibility, with fullscreen startup, a non-resizable window, a 1920×1080 logical viewport, and canvas item stretching. The main scene and both autoloads are registered by UID.
- [Intro](../scenes/intro/intro.gd) shows the IndieGo splash, then five narrated slides using one placeholder image. [Main Menu](../scenes/menus/main_menu.gd) links to Mode Select, Help, Credits, and Exit.
- [Mode Select](../scenes/menus/mode_select.gd) handles Story New Game, overwrite confirmation, Continue, and Arcade Play. Both modes load the office. [GameManager](../systems/game_manager.gd) holds the active mode in memory. Gameplay currently uses it for logging.
- [SaveManager](../systems/save_manager.gd) owns the single local JSON slot at `user://savegame.json` and the five-day limit. It writes a temporary file before replacing the active save. New Game starts day 1 with zero citations and 50 trust. The Story office calls `complete_day()` at the shift boundary. Continue reloads the last completed-day checkpoint. Arcade has no Story write path.
- [Office scene](../scenes/gameplay/main.tscn) contains a tall office background, Camera2D, window overlay, and one Citizen instance behind that overlay. The [office script](../scenes/gameplay/main.gd) uses mouse-wheel events to tween between the window and desk. The debug R key triggers the next citizen. The office guards transitions, waits for departure, swaps the appearance while hidden, then starts the next arrival.
- [CitizenGenerator](../systems/citizen_generator.gd) loads textures by directory and naming prefix into compatible body, hair, and clothes pools, plus a shared expression pool. The generated dictionary describes appearance only. The [Citizen scene](../scenes/characters/citizen.tscn) renders five sprite layers, and its script owns arrival from the right, departure to the left, bobbing, and an expression setter. The accessory layer is empty and no decision calls the expression setter.
- Story begins with an empty window. The speaker calls one citizen and stays disabled while the applicant is present. The office attaches a [Medical Assistance case](../systems/medical_assistance_case.gd) with generated applicant details, bill values, and a certificate defect pattern. The case lives in memory. In a debug build, R clears the packet and dismisses the applicant. Arcade uses its existing automatic first arrival and debug cycling.
- After the Story applicant arrives, the [document desk](../scenes/documents/document_desk.gd) displays four movable base-art papers. It owns selection and drag input. The [close-up scene](../scenes/documents/document_close_up.tscn) renders matching text, a portrait assembled from citizen layers, and any certificate defects. The office blocks view changes while a pointer interaction or close-up is active.
- [Desk reference tools](../scenes/documents/desk_reference_tools.tscn) sit behind the Story papers. The rulebook supports reading and selecting rejection reasons, both of which block camera changes. The tablet owns a one-shot timer that runs independently of the close-up. It reads the current case's record name and uses the same portrait layers as the ID. Dismissing or finishing an applicant stops the timer and clears the screen.
- The Application Form close-up opens the decision controls. Approve and rulebook confirmation share a hold button. The Medical Assistance case script maps defects and municipal record discrepancies to rule IDs and evaluates the submission. The office guards the submission, applies the stamp and reaction, animates the packet back to the window, and updates citations in memory. The speaker unlocks after departure and any citation popup.
- The Story office starts a one-shot five-minute shift timer on the first call. Expiry prevents a new call and opens the [end-of-day newspaper](../scenes/gameplay/day_newspaper.tscn) immediately if the window is empty, or after the active applicant and any citation popup are resolved. The newspaper shows the shift totals, an authored outcome when applicable, and the save and navigation controls.
- The [Day 1 guide](../scenes/gameplay/day_one_guide.gd) reacts to normal desk interactions. The first call on Day 1 uses a fixed appearance and a valid Medical Assistance packet. The office records the submission choice for that shift's newspaper. Subsequent encounters use the existing randomized case pool.

## Assets and sources

- `assets/characters/` contains six bodies, six clothing sprites, six hair sprites, and five expressions. All 23 are 2048×2048. The accessory folder is empty.
- `assets/backgrounds/` and `assets/branding/` contain the office and menu imagery, standalone desk art, logos, and intro placeholder. The standalone desk image is currently unused. `fonts/` and `themes/` provide UI typography and the shared theme.
- `assets/documents/` contains base document textures, unsigned medical and business variants, tear and stain overlays, and approval and rejection stamps. The tutorial and UI scene folders are empty. Case, rule, and service data and audio folders are also empty. The existing top-level `documents/` folder contains no reference material.

## Gaps and technical concerns

| Area | Current behavior and implications |
|---|---|
| Help versus gameplay | The Medical Assistance encounter supports decisions, citations, timed shifts, day-end autosave, Day 1 guidance, and the first branching newspaper story. |
| Mode progression | Story advances through five timed shifts with the current Medical Assistance case pool. Distinct campaign content and trust effects are pending. Arcade has no distinct run rules. |
| Save reliability | An unreadable or invalid save can appear as Not Started while still prompting for overwrite. The shift summary allows retrying a failed save. New Game still enters the office if creating its initial save fails. |
| Input and scene boundaries | The office handles R in `_input` and wheel movement in `_unhandled_input`. Desk controls may consume wheel events or coexist with the debug shortcut. Verify both interactions when introducing document UI. |
| Exports and memory | Dynamic texture discovery can miss variants in dependency-only exports. The full set of citizen textures is loaded on entering the office. Verify the exported pool and profile memory on target hardware. No export preset or automated test suite was found in the checkout. |

The Story call, document interactions, reference tools, and submissions were smoke-tested in Godot 4.7.2 headless. Visual placement and exports still require verification.
