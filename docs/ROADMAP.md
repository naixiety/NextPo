# Next Po! development roadmap

## First milestone — one playable applicant encounter

The first Medical Assistance encounter is playable in Story. Call an applicant using the illustrated round speaker, inspect the desk papers and PC record, then drag the Application Form left to approve or right to choose a rejection reason. Submission stamps and returns the paperwork through the window pass-through, plays a citizen reaction, and shows a citation when applicable. In debug builds, R skips the active applicant.

| Phase | Work | Acceptance check |
|---|---|---|
| 1. Define and generate the case | Confirm the first service, required documents and fields, rules, and valid rejection reasons. Add reproducible valid and invalid example cases and associate each case with a generated applicant. | The approved examples load consistently with the expected documents and outcomes. |
| 2. Present the documents | Use the window speaker, illustrated desk rulebook, and upper-view PC. Show base artwork on the desk and generated fields in the close-up. Include delayed on-screen lookup if the service uses the Municipal Record. | The first click highlights a paper and enables dragging. The second opens its close-up and locks camera scrolling. Clicking the backdrop closes it. PC lookup continues during inspection. |
| 3. Validate and submit | Evaluate approvals after a left drag release past the threshold. A right drag release opens rule selection and requires confirmation. Apply citations according to the approved policy and present feedback. | A short drag resets the form. A valid approval, a justified rejection, a wrong decision, and a wrong rejection reason produce the expected results. One submission resolves the case once. |
| 4. React and advance | Stamp the form, animate the packet back to the citizen, play the approved reaction before departure, and clear the resolved case. | From normal menu entry, the player can process consecutive applicants without stale documents or overlapping transitions. The next applicant waits for the speaker. |
| 5. Playtest and document | Run the full encounter in Godot when available and record verified behavior and remaining issues. Have the lead playtest clarity, pacing, and feedback. | The lead can complete the encounter and give feedback before the design expands to additional services. |

## After the first encounter

- Implemented the five-minute Story shift, closing after the active encounter, day-end autosave, and mid-day restart from the last saved day. Story returns to the menu after Day 5.
- Implemented morning memos for Days 1 and 5, rulebook spotlights for each new service on Days 2–4, and guided approval and rejection on Day 1.
- Added clearer rulebook headings and lists, a next-applicant cue on the intercom, and click-to-advance dialogue and reactions after decisions.
- Added menu and newspaper music, office ambience, and sound cues for the intercom, documents, records PC, and decisions. In-game listening is still needed to tune levels and loop seams.
- Added Educational Assistance on Day 2, Business Permit renewal on Day 3, and Municipal Clearance on Day 4. All four services are in the Friday queue.
- Added branching newspaper outcomes for the bakery renewal and employment clearance, plus a Friday ending with cumulative citations.
- Playtest campaign pacing and document readability. Public trust effects and Arcade-specific progression remain to be designed.

See [unresolved design decisions](GAME_DESIGN.md#unresolved-design-decisions) for the approvals that affect these phases.
