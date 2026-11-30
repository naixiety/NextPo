# Developing Next Po!

Next Po! is a Godot 4 public service desk simulation by IndieGo. Use the existing project configuration.

## Responsibilities

- The project lead owns game design, creative decisions, feature approval, playtesting, and feedback.
- The development assistant owns technical planning, implementation, scene creation, debugging, testing, and technical documentation. Make routine technical decisions independently and carry out script and scene changes directly when authorized.
- Ask the lead before implementing significant gameplay, creative, or player-experience decisions. Explain choices in terms of what the player will see or do. Get approval for final gameplay requirements and final assets. Clearly identify any temporary placeholders.
- Never commit or push without explicit approval.

## Working in this repository

- Inspect the relevant scripts, scenes, resources, and Git status before editing. Preserve working behavior, scene structures, resource paths, asset filename casing, and Godot UID files. Keep generated Godot caches out of Git.
- Use snake_case for new filenames, variables, and functions, and PascalCase for scene node names. Keep reusable systems modular. Prefer small changes and avoid unnecessary renames, refactors, and abstractions.
- Implement in testable steps, keep debug output clean, and verify through the normal game entry points when a compatible Godot executable is available. Report what ran and what remains unverified.
- Update the relevant project docs after significant decisions or completed implementations. Distinguish implemented behavior, confirmed plans, and open decisions.

## Project references

- [Game design](docs/GAME_DESIGN.md) records the confirmed design and unresolved decisions.
- [Architecture](docs/ARCHITECTURE.md) describes the current code, assets, and integration risks.
- [Roadmap](docs/ROADMAP.md) tracks the proposed one-service milestone. Wait for the lead's approval before starting gameplay implementation.
