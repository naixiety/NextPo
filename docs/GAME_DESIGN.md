# Next Po! game design

Next Po! is a public service desk simulation by IndieGo, built in Godot 4. The player is a newly appointed Public Service Officer at MASA, the Municipal Assistance and Services Administration, in the fictional Philippine municipality of San Ignacio. Reviewing applications against municipal requirements explores public service, procedural responsibility, and the consequences of administrative decisions.

## Confirmed design

### Modes

- **Story** spans five working days, with the tutorial integrated into day one. One local save slot autosaves after each completed day. Continuing after a mid-day exit restarts that day. Starting over requires confirmation when previous progress exists.
- **Arcade** provides endless application processing and must leave Story progress intact.

### Services and documents

Story includes Medical Assistance, Educational Assistance, Business Permit, and Municipal Clearance.

Medical Assistance is the first playable service. It requires an Application Form, Government ID, Medical Certificate, and Hospital Bill. The prototype varies the applicant, certificate condition, and municipal records across calls.

Educational Assistance is introduced on the first call of Day 2. It requires an Application Form, Government ID, School Certification, and Student ID. Both school document names must match the Government ID. The Student ID number and program must match the School Certification, and the registrar must sign the certification. Missing or mismatched school documents are possible; Miguel retains only the missing signature.

Business Permit is introduced on the first call of Day 3. The first pass covers routine renewals using an Application Form, Government ID, and the previous Business Permit. The permit must still be valid, carry the mayor's signature, name the applicant as owner, and match the business name and type on the form.

Municipal Clearance is introduced on the first call of Day 4. It requires an Application Form with a stated clearance purpose, Government ID, and the matching Municipal Record. Each newly introduced service joins the earlier services in the randomized queue. All four appear on Friday.

The available paper documents are Application Form, Government ID, Medical Certificate, Hospital Bill, School Certification, and Business Permit. All services require a matching record for a San Ignacio citizen. Click the monitor in the upper view to look up 1–4 similar or identical names, then click a name to inspect its portrait, birthday, age, registered barangay, civil status, violations, warrants, tax status, and voter status. A matching registration can be absent even when other profiles appear. Zero results are also possible. A confirmed missing registration is ineligible. Retry any technical failure before deciding whether a registration exists. A name mismatch on the applicant's own registered record fails the identity check. Additional record fields are informational.

Normal lookup takes one second. Occasional slow lookups take 1.1–3 seconds. A failed lookup or simulated crash can be retried with the same records. Closing the panel leaves a pending lookup running. Practice cases each have one matching profile and no technical anomalies. The initial anomaly rates are 8% slow, 2% failed lookup, and 2% simulated crash.

The MASA Rulebook opens to general rules for citizenship, identity, ID expiry, and document condition. All four services have their own pages. Bold headings and bulleted lists distinguish required papers, application checks, and Municipal Records guidance. Use the bookmarks or Previous and Next to turn pages, and scroll within a page to read longer sections. The general page explains how to compare similar profiles, retry PC errors, and interpret informational record fields. Any tear or stain makes a document invalid.

The Citizen ID is visible in both Municipal Records and Government ID. Compare records by ID, then name, birthday and photo. Application Form and medical patient identity can differ independently from the ID. The requested medical or educational assistance must be positive and no greater than the independently displayed unpaid balance. Missing supporting papers are possible; the Application Form and Government ID remain present so a decision is always possible. Randomized Story cases start valid and receive a bounded discrepancy budget: valid / one / two violations are 75/25/0, 65/30/5, 60/30/10, 55/30/15, and 50/30/20 percent on Days 1–5. These are starting playtest values. The tutorial and featured applicants retain their authored outcomes. Technical PC anomalies remain independent and are not violations.

When rejecting, the book opens to the current service and offers the service and general pages. Rules show their full descriptions alongside short reason labels. The book keeps selections across both pages, displays the selected count, and requires at least one reason to confirm. The tutorial asks the player to visit Medical Assistance using either navigation method before closing the book.

### Applicant encounter

1. The player clicks the round intercom speaker beside the service window to call the next citizen. The citizen arrives and submits one Application Form stating the requested service, with supporting documents.
2. The player examines the documents and checks the applicable rules.
3. The player approves or rejects the application. Rejection requires an appropriate justification from the rulebook.
4. An incorrect decision or rejection reason results in citations.
5. The form is stamped and the packet animates back to the citizen. The player explains the outcome, then the citizen responds and changes expression. Click Continue after each line. The shift clock pauses during the exchange.
6. After the citizen leaves, any citation appears. The speaker pulses when the window is ready for the next call. At closing time the current encounter can finish and the speaker stays inactive.

The timer applies to the working day. Cases may appear ambiguous, and decisions are evaluated against established procedural rules. Document processing is the primary interaction.

The wall clock above the service window shows the Story date and whole hour. Day 1 is Monday, 4 May 2026, and the date advances one day per completed shift through Friday, 8 May. After the tutorial, a short message explains that the next NEXT PO! call starts the shift. Five real minutes take the clock from 8AM to 5PM. Time continues during document inspection, rulebook use, and PC lookup. At closing time, stop calling new applicants and let the current applicant's encounter finish. If there is no active applicant, end the shift immediately. The day summary shows applications processed and citations issued during that shift.

The Government ID remains valid through its printed expiry date. It fails the expiry check when the Story date is later than the printed expiry date. Randomized cases can include an ID that expires today or one that expired yesterday.

The upper-right Pause button freezes the shift, lookup, and gameplay animations. The pause menu lets the player resume or confirm a return to the main menu. Continuing Story after a mid-day exit restarts the unfinished shift.

### Citizens and office

Preserve the existing compatible body, clothing, hair, and expression layers, along with the walking and bobbing motion. Citizens arrive from the right and depart to the left. Available expressions are angry, happy, neutral, sad, and worried.

Planned behavior includes randomized starting moods, decision-dependent expressions and reactions before departure, and hidden public trust that influences the atmosphere of subsequent working days.

The waiting-room art sits behind the citizen and the illustrated window and desk sit in front. Use two mouse-wheel camera stops for the window and desk within the 1920×1080 logical viewport.

The illustrated red rulebook opens from the left side of the desk. Draggable papers begin on the open desk surface and return toward the window pass-through. Desk papers use base artwork with no generated fields and can use lower-resolution art where appropriate. The Government ID is visibly smaller on the desk and in close-up. The first click highlights a paper and enables dragging. A second click on the highlighted paper opens its close-up, where the generated fields align with the template. Clicking the backdrop closes the close-up and restores camera scrolling.

In the Application Form close-up, drag and release the form far enough toward the green left side to approve or the red right side to open the rejection rulebook. Releasing near the center returns the form to its starting position. After choosing at least one violated rule, click Confirm rejection.

A rejection is justified when at least one selected rule applies and every selected rule applies. An incorrect outcome or unsupported reason gives one citation per application. The citation now explains the actual violated rules and their document evidence; unsupported rejection reasons are identified separately. The stamp reflects the player's choice. A rejection line explains the selected rules. Citizens can accept a justified rejection with concern or embarrassment, and challenge an unsupported reason. Approval can receive a grateful reply even when it incurs a citation. Drag-and-drop remains unchanged.

After the working day, a newspaper scene shows consequences for selected applicants based on the player's decisions.

Days 1 and 5 open with a supervisor memo at 8AM. On Days 2–4, an untimed supervisor spotlight highlights the illustrated rulebook. Opening it starts on that day's new service. Close the book to return to the window and call the first applicant. Friday's memo reminds the player that all four services are in rotation. Only Day 1 guides the player through applicants. The midweek newspaper follows the bakery renewal and employment clearance decisions. Friday's edition closes the first week and shows total citations.

Day 1 begins with an untimed office tour and two Medical Assistance practice cases. The first teaches approval with a valid packet and matching Municipal Record. The second teaches rejection using an unsigned Medical Certificate. The guide explains the evidence and the correct action. Practice mistakes can be retried without citations. The clock starts on the first regular call after both cases. Pause and Skip tutorial remain available, and F8 remains a debug shortcut for skipping. The guide uses spotlights and letter-by-letter prompts, covers the real office controls, and teaches how to inspect Municipal Records and recover from a technical error.

### Story finale (initial playtest design)

Daily newspapers display up to three actual completed encounter outcomes, plus hidden-trust sentiment. Trust starts at 50; day-end change is round(4 × mean decision impact), clamped 0–100. Correct approval +2, correct rejection +1, incorrect approval −3, incorrect rejection −4, explicit exception +2. This supersedes the earlier per-applicant trust proposal. Tutorials and Arcade do not count.

Day 2 begins with Miguel Reyes, a student whose only missing requirement is the registrar signature. He explains his deadline. Dragging left allows recording an exception, ordinary approval, or returning to inspection. A recorded exception receives one procedural citation but is excluded from avoidable mistakes and accuracy. Ordinary approval remains an error. Friday retains the weekly citations, then Continue opens a mandatory three-line ending using existing office artwork. Ending priority: Huling Serbisyo (5+ mistakes at ≥25% error or 3+ mistakes at <50% accuracy), Mabuting Hangarin (explicit exception), Sa Likod ng Papel (correct dilemma rejection and ≥80% accuracy), Serbisyong Tapat (fallback). Pending endings are saved and resumed, no Day 6. Only actual completed Miguel encounters can show his return. Thresholds require playtesting.

## Unresolved design decisions

| Decision | What needs confirmation |
|---|---|
| Documents and rules | Exact fields, required documents per service, validation criteria, and allowable rejection justifications. |
| Timing | Tune the five-minute shift, one-second normal PC lookup, and technical anomaly rates after playtesting. |
| Confirmation and citations | Tune drag distance and feedback after playtesting. Decide whether a wrong decision and wrong reason can incur separate citations. |
| Citizen behavior and public trust | Starting mood probabilities, which reactions follow each outcome, how trust changes, and how later days reflect it. |
| Arcade | Scoring, difficulty progression, and the conditions that end a run. |

See [Architecture](ARCHITECTURE.md) for implemented behavior and [Roadmap](ROADMAP.md) for the proposed order of work.
