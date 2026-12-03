# Document damage balance and comparison

- Existing day-specific probabilities for zero, one or two violations are unchanged. On 45% of invalid randomized cases, one violation slot is reserved for physical damage; half are tears and half are stains. The rest of the slots use the existing non-damage discrepancies. Damage is not added on top of the selected violation count.
- Damage can occur on any submitted paper, and stains can also occur on the Government ID and Student ID. The damage kind, artwork variant (three tears or four stains), and one of four placements are fixed per encounter. The close-up and pinned comparison reuse these same rendered overlays. A single paper-condition rule covers all supported services, and feedback names the affected document. Existing tutorial, dilemma and featured cases remain unchanged.
- Missing supporting documents remain single-violation cases and cannot be combined with a defect on an absent paper.
- Comparison automatically fits both pieces of evidence over the original desk. Manual zoom controls are removed.
- Expected randomized-case damage rates by day: 11.25%, 15.75%, 18%, 20.25%, 22.5%. Short shifts may still have zero damaged cases by chance. These are initial balancing targets; playtest on the three-minute shift before changing them.
- Run `godot --headless --path . --script res://tests/document_damage_balance_test.gd` after importing the project. Visual inspection of each damaged paper and its pinned snapshot is required.
