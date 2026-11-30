# Next Po! game design

Next Po! is a public service desk simulation by IndieGo, built in Godot 4. The player is a newly appointed Public Service Officer at MASA, the Municipal Assistance and Services Administration, in the fictional Philippine municipality of San Ignacio. Reviewing applications against municipal requirements explores public service, procedural responsibility, and the consequences of administrative decisions.

## Confirmed design

### Modes

- **Story** spans five working days, with the tutorial integrated into day one. One local save slot autosaves after each completed day. Continuing after a mid-day exit restarts that day. Starting over requires confirmation when previous progress exists.
- **Arcade** provides endless application processing and must leave Story progress intact.

### Services and documents

The planned services are Medical Assistance, Educational Assistance, Business Permit, and Municipal Clearance.

Medical Assistance is the first playable service. It requires an Application Form, Government ID, Medical Certificate, and Hospital Bill. The prototype varies the applicant, certificate condition, and municipal record across calls. It can show a matching name, a different registered name with the applicant's portrait, or no record.

The planned paper documents are Application Form, Government ID, Medical Certificate, Hospital Bill, School Certification, and Business Registration. The Municipal Record is displayed on the tablet only. The lookup takes time and continues while the player inspects other papers.

Any tear or stain makes a document invalid. The rulebook must state this explicitly.

### Applicant encounter

1. The player calls the next citizen using the speaker at the lower right of the window. The citizen arrives and submits one Application Form stating the requested service, with supporting documents.
2. The player examines the documents and checks the applicable rules.
3. The player approves or rejects the application. Rejection requires an appropriate justification from the rulebook.
4. An incorrect decision or rejection reason results in citations.
5. The form is stamped, the packet animates back to the citizen, and the citizen reacts before leaving. The window stays empty until the player calls again. A citation is shown in a popup when incurred.

The timer applies to the working day. Application form checkboxes and final submission require hold-to-confirm. Cases may appear ambiguous, and their outcome is evaluated against established procedural rules. Document processing is the primary interaction. There is currently no dialogue system planned.

### Citizens and office

Preserve the existing compatible body, clothing, hair, and expression layers, along with the walking and bobbing motion. Citizens arrive from the right and depart to the left. Available expressions are angry, happy, neutral, sad, and worried.

Planned behavior includes randomized starting moods, decision-dependent expressions and reactions before departure, and hidden public trust that influences the atmosphere of subsequent working days.

Preserve the existing office and character artwork, the citizen behind the window overlay, the window and desk camera positions, mouse-wheel navigation, and the 1920×1080 logical viewport.

Place the rulebook at the upper left of the desk and the tablet at the center. Papers can cover the tablet. Desk papers use base artwork with no generated fields and can use lower-resolution art where appropriate. The first click highlights a paper and enables dragging. A second click on the highlighted paper opens its close-up, where the generated fields align with the template. Keep camera scrolling disabled until the close-up closes.

The Application Form close-up presents green and red gradients for Approve and Reject. Rejection opens the rulebook so the player can choose at least one violated rule before holding to confirm. Approval also uses hold-to-confirm.

The first playable pass uses a 0.8-second hold. A rejection is justified when at least one selected rule applies and every selected rule applies. An incorrect outcome or unsupported reason gives one citation per application. A wrong decision still stamps and returns the papers according to the player's choice. Reactions use happy for approval and sad for rejection in this pass.

After the working day, a newspaper scene shows consequences for selected applicants based on the player's decisions.

## Unresolved design decisions

| Decision | What needs confirmation |
|---|---|
| Documents and rules | Exact fields, required documents per service, validation criteria, and allowable rejection justifications. |
| Timing | Day duration, tablet lookup delay, and how a pending application is handled when the day ends. |
| Confirmation and citations | Hold duration and feedback, and whether a wrong decision and wrong reason can incur separate citations. |
| Citizen behavior and public trust | Starting mood probabilities, which reactions follow each outcome, how trust changes, and how later days reflect it. |
| Arcade | Scoring, difficulty progression, and the conditions that end a run. |

See [Architecture](ARCHITECTURE.md) for implemented behavior and [Roadmap](ROADMAP.md) for the proposed order of work.
