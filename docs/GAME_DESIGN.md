# Next Po! game design

Next Po! is a public service desk simulation by IndieGo, built in Godot 4. The player is a newly appointed Public Service Officer at MASA, the Municipal Assistance and Services Administration, in the fictional Philippine municipality of San Ignacio. Reviewing applications against municipal requirements explores public service, procedural responsibility, and the consequences of administrative decisions.

## Confirmed design

### Modes

- **Story** spans five working days, with the tutorial integrated into day one. One local save slot autosaves after each completed day. Continuing after a mid-day exit restarts that day. Starting over requires confirmation when previous progress exists.
- **Arcade** provides endless application processing and must leave Story progress intact.

### Services and documents

The planned services are Medical Assistance, Educational Assistance, Business Permit, and Municipal Clearance.

Medical Assistance is the first playable service. It requires an Application Form, Government ID, Medical Certificate, and Hospital Bill. The prototype varies the applicant, certificate condition, and municipal records across calls.

Educational Assistance is introduced on the first call of Day 2. It requires an Application Form, Government ID, and School Certification. The student name must match the ID, and the registrar must sign the certification. Cases can contain a wrong student name or a blank signature line. Both services appear in the randomized pool after that first Day 2 call.

The planned paper documents are Application Form, Government ID, Medical Certificate, Hospital Bill, School Certification, and Business Registration. All services are for San Ignacio citizens. Click the monitor in the upper view to look up 1–4 similar or identical names, then click a name to inspect its portrait, birthday, age, registered barangay, civil status, violations, warrants, tax status, and voter status. The matching registration can be absent even when other profiles appear; zero results are also possible. A confirmed missing registration remains ineligible under the current citizenship rule; a technical failure is not evidence of missing registration. A name mismatch on the applicant's own registered record fails the identity check. Additional record fields are informational until service-specific rules are approved.

Normal lookup takes one second; occasional slow lookup takes 1.1–3 seconds. A failed lookup or simulated crash can be retried without changing the record set. Closing the panel does not interrupt a pending lookup. Day 1 tutorial uses Elena's single valid profile and no technical anomalies. Suggested initial technical anomaly rates: 8% slow, 2% failed lookup, 2% simulated crash, otherwise normal; playtest before tuning.

The MASA Rulebook has clickable General Rules and service tabs, with scrollable rule descriptions. Reading mode exposes all implemented services. Rejection mode exposes only General Rules and the current applicant's service, retains selected reasons across tabs, and requires at least one selection before confirmation. Any tear or stain makes a document invalid. Retry PC errors before treating a registration as missing; other municipal record flags are informational unless a service rule explicitly uses them. Approval and rejection retain drag-and-release on the application form. This interface update does not change eligibility checks or the citation policy.

### Applicant encounter

1. The player clicks the round intercom speaker beside the service window to call the next citizen. The citizen arrives and submits one Application Form stating the requested service, with supporting documents.
2. The player examines the documents and checks the applicable rules.
3. The player approves or rejects the application. Rejection requires an appropriate justification from the rulebook.
4. An incorrect decision or rejection reason results in citations.
5. The form is stamped, the packet animates back to the citizen, and the citizen reacts before leaving. The window stays empty until the player calls again. A citation is shown in a popup when incurred.

The timer applies to the working day. Application form checkboxes are planned as hold-to-confirm interactions. Cases may appear ambiguous, and their outcome is evaluated against established procedural rules. Document processing is the primary interaction. There is currently no dialogue system planned.

The wall clock above the service window shows the Story date and whole hour. Day 1 is Monday, 4 May 2026, and the date advances one day per completed shift through Friday, 8 May. The first regular NEXT PO! call starts the shift, and five real minutes take the clock from 8AM to 5PM. Time continues during document inspection, rulebook use, and PC lookup. At closing time, stop calling new applicants and let the current applicant's encounter finish. If there is no active applicant, end the shift immediately. The day summary shows applications processed and citations issued during that shift.

The Government ID remains valid through its printed expiry date. It fails the expiry check when the Story date is later than the printed expiry date. Randomized cases can include an ID that expires today or one that expired yesterday.

The upper-right Pause button freezes the shift, lookup, and gameplay animations. The pause menu lets the player resume or confirm a return to the main menu. Continuing Story after a mid-day exit restarts the unfinished shift.

### Citizens and office

Preserve the existing compatible body, clothing, hair, and expression layers, along with the walking and bobbing motion. Citizens arrive from the right and depart to the left. Available expressions are angry, happy, neutral, sad, and worried.

Planned behavior includes randomized starting moods, decision-dependent expressions and reactions before departure, and hidden public trust that influences the atmosphere of subsequent working days.

The waiting-room art sits behind the citizen and the illustrated window and desk sit in front. Use two mouse-wheel camera stops for the window and desk within the 1920×1080 logical viewport.

The illustrated red rulebook opens from the left side of the desk. Draggable papers begin on the open desk surface and return toward the window pass-through. Desk papers use base artwork with no generated fields and can use lower-resolution art where appropriate. The Government ID is visibly smaller on the desk and in close-up. The first click highlights a paper and enables dragging. A second click on the highlighted paper opens its close-up, where the generated fields align with the template. Clicking the backdrop closes the close-up and restores camera scrolling.

In the Application Form close-up, drag and release the form far enough toward the green left side to approve or the red right side to open the rejection rulebook. Releasing near the center returns the form to its starting position. After choosing at least one violated rule, click Confirm rejection.

A rejection is justified when at least one selected rule applies and every selected rule applies. An incorrect outcome or unsupported reason gives one citation per application. A wrong decision still stamps and returns the papers according to the player's choice. Reactions use happy for approval and sad for rejection in this pass.

After the working day, a newspaper scene shows consequences for selected applicants based on the player's decisions.

Monday and Tuesday open with supervisor memos at 8AM. Monday explains the hospital referral intake. Tuesday explains that the college has released tuition assessments and the window will now accept both services.

Day 1 begins with an untimed office tour, followed by Elena Reyes, a fixed Medical Assistance applicant whose documents and record meet the requirements. The tutorial is mandatory in release builds. It dims the scene around the part being explained and limits gameplay interactions to the active step. Pause remains available. The player learns the service window, speaker, clock, PC, pass-through, rulebook, and desk, then uses the real controls to process Elena's request. The tutorial highlights document evidence and compares her ID and municipal record side by side. The player still chooses whether to approve or reject, and The San Ignacio Chronicle reports the result. A temporary F8 shortcut skips the tutorial in debug builds.

## Unresolved design decisions

| Decision | What needs confirmation |
|---|---|
| Documents and rules | Exact fields, required documents per service, validation criteria, and allowable rejection justifications. |
| Timing | Tune the five-minute shift, one-second normal PC lookup, and technical anomaly rates after playtesting. |
| Confirmation and citations | Tune drag distance and feedback after playtesting. Decide whether a wrong decision and wrong reason can incur separate citations. |
| Citizen behavior and public trust | Starting mood probabilities, which reactions follow each outcome, how trust changes, and how later days reflect it. |
| Arcade | Scoring, difficulty progression, and the conditions that end a run. |

See [Architecture](ARCHITECTURE.md) for implemented behavior and [Roadmap](ROADMAP.md) for the proposed order of work.
