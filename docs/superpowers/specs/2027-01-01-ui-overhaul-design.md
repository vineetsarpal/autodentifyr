# AutoDentifyr UI overhaul

Status: awaiting approval. Date: 2027-01-01.

## Why

The app looks dark and dated, its screens are styled in two different ways, and detection labels cover the damage they describe. The main user is an Appraiser standing at a vehicle in a repair shop, often in bright light, with one hand free.

Success looks like this: an Appraiser can read every screen in daylight, see which assessment needs work next, and confirm a finding without opening a dialog when the suggestion is right.

## Decisions made

- The look is direction A ("Job board"): white surfaces, brand navy, one blue-teal for actions, red for damage.
- Finding Review gets the large top-down vehicle diagram from direction B.
- Wherever the diagram shows damage, it is vertical with the front at the top. On Home it is a horizontal line drawing, used only as decoration and hidden from screen readers.
- The app still opens on the "What would you like to do?" menu with its three choices.

Mockups: the "AutoDentifyr design directions" canvas, top row. They are throwaway and show sample data.

## Goals

- One light theme that every screen takes its colors, type and shapes from.
- Home, Assessment Workspace list, photo results and Finding Review rebuilt to the mockups.
- Every other screen moved onto the theme, with its layout left alone unless something breaks.

## Non-goals

- New features, a dark mode, or changes to detection, prices, stored data, sign-in or PDF reports.
- Changing the order or rules of the assessment stages.

This would be a failure: a prettier app where an existing action is harder to find, or where a rough price looks like a quote.

## Approaches considered

1. **Theme first, then screen by screen (recommended).** Each step is its own commit that leaves the app usable, all in one pull request so `main` never mixes old and new layouts.
2. **Rebuild all screens at once.** No steps to review or test separately, and late discovery of problems.
3. **Theme change only.** Cheapest, but keeps the covered damage, the plain list and the small evidence thumbnail.

The look was picked from three directions (A, B and C). The build order above is a recommendation that this document's approval would settle.

## Visual system

| Role | Value |
|---|---|
| Surface | `#FFFFFF` |
| Tinted surface | `#E9F1F4` |
| Text and brand | `#0D263D` |
| Secondary text | `#50606E` |
| Action | `#00607F` |
| "New" pill, cyan from the logo | `#25E4E5` |
| Damage | `#C2301A` |
| Divider | `#D5DCE2` |

- Type: Barlow for text, Barlow Semi Condensed for headings. Both use the SIL Open Font License. Bundle the font files and their license, so the app never downloads fonts.
- The logo's cyan is used only for the "New" pill, with navy text on it. It is too faint to use on white (1.6:1).
- The detected area on evidence photos has a white outline with a navy edge.
- Sentence case throughout. No all-caps labels, gradients or glowing accents.
- Touch targets are at least 48 px. Text contrast is at least 4.5:1.
- Color is never the only signal: damage also carries a number or a written status.
- Live camera and the full-screen photo viewer keep dark controls over the image, because they sit on top of a photo.

Colors live in the theme's color scheme, with a small theme extension for damage and tinted surfaces. Screens stop using `AppPalette` directly, and it is removed once nothing refers to it.

## Screens

### Home

- Heading "What would you like to do?", then Analyze Photo and Live Detection side by side, then a larger Assessment Workspace panel marked "New" (replacing "BETA"). The order is unchanged.
- The section labels and the "Saved, Reviewable, Reportable" line go.
- The top bar shows the app name without the icon, as in the mockup.
- Sign out stays at the top right and gains a label for screen readers.
- Nothing extra loads on this screen.

### Assessment Workspace list

- Each row shows the vehicle label, what it needs next, when it was updated, and a small vertical top-down diagram with affected components filled in. The top-down view is used because it includes every component; a front view would hide side and rear damage.
- "What it needs next" is the first stage that is not ready, taken from the existing `AssessmentProgress`. Completed and voided assessments show that status instead.
- Filled components come from proposed and confirmed findings. Dismissed findings are not filled. Findings without a component appear in the status only.
- The Appraiser name moves from the row to the assessment screen.
- "New assessment" becomes a full-width button at the bottom. Pull to refresh, the empty state and error messages stay. The empty state explains how to start the first assessment.

### Photo results

- The photo carries numbered markers only. A list below matches each number to a label, confidence and price, replacing the detections pop-up.
- The total reads "Rough total" with "From fixed prices. Not a quote." The full estimate disclaimer stays one tap away.
- The note that detection can miss or misread damage is always visible.
- Main actions are Share and Another photo. Back replaces the red Close button.
- No detections, still analyzing, and analysis failed each get their own clear state.

### Finding Review

- From top to bottom: the question ("Is this a dent?"), finding count and confidence, the evidence photo with the detection outlined, the vehicle diagram beside the component and damage type, then the two decision buttons.
- The diagram is the same top-down map used in the list and on the existing vehicle map screen. There are no front, side or rear views: the photo shows the damage itself, and the diagram only has to show where it is.
- The component is filled and carries the finding's number, so thin parts such as bumpers and headlights are easy to spot. It reuses the top view of `VehicleMapGeometry`, which already places left and right correctly. Tapping it opens the existing vehicle map, where tapping a part picks it and returns.
- With large text or on a narrow phone, the component and damage type move below the diagram. Likely parts go above it instead, so they can be answered without scrolling.
- With no component yet, the diagram is blank and the field reads "Choose component". When the detector names a few possible parts, they are buttons: "Which fender?", "Left front", "Right front", "Another part". Left parts are on the left and right parts on the right, as on the car. The enlarged map also shows the selected part in red.
- The damage type is picked from a short list: the detected type, Dent or Scratch. "Something else" opens the full form, which is also in the finding's menu as "Review details".
- Picks are saved only by "Confirm and next". Picking just the part records a reason automatically. Changing the damage type still asks for one.
- With no damage type yet, the heading reads "What damage is this?"
- "Confirm and next" appears only when a component and damage type are shown and no extra view was requested. Otherwise the button names what is missing ("Choose component", "Choose damage type"), or reads "Review details" when an extra view was requested.
- Review details, Need more evidence, Cannot determine, Split finding, Add finding, Merge findings and View vehicle map all stay in menus. Reviewed findings stay below the decision, and "Continue to severity" keeps its current rules.
- The decision buttons stay pinned at the bottom. Everything above them scrolls.

### All other screens

Login, Live Detection, evidence, severity, estimate, completion and the component picker and map take the new theme. Layout changes are limited to fixing what the theme breaks.

## Constraints

- Small phones, landscape, tablets, and text enlarged to 200% must work without clipped or overlapping content. Home's two tiles stack when text is large.
- Keep existing widget keys so the current tests keep their meaning. Update tests only where the wording or layout changes on purpose.
- Business rules stay in controllers and BLoCs.
- Stay on Flutter's bundled Material library for this work. Moving to the separate `material_ui` package is its own task.

## Build order

1. Theme, fonts and shared pieces (numbered marker, vehicle diagram thumbnail), applied to all screens.
2. Home and login.
3. Photo results, then a check of Live Detection.
4. Assessment Workspace list.
5. Finding Review.
6. Accessibility and consistency pass, with Impeccable used for the critique.

All steps go into one pull request, with before and after screenshots.

## Testing

- Widget tests for each new state named above, including large text and a small phone.
- A test that the top-down diagram shows every component, and that left and right parts land on the correct side.
- A contrast test for the theme's text and action colors.
- `flutter analyze`, `dart format` and the full test suite on every step, plus a check on a simulator and a real phone for camera screens.

## Calls made for you

These were not discussed and can be changed: the fonts, light mode only, the build order, the next-step status on list rows, moving the Appraiser name off the row, and leaving Live Detection's layout alone.

## Left to the builder

Exact spacing, widget boundaries, and how the numbered markers avoid overlapping when detections sit close together.
