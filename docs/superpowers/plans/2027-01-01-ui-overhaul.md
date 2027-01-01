# UI Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move AutoDentifyr to one light, daylight-readable design and rebuild Home, photo results, the assessment list and Finding Review to the approved mockups.

**Architecture:** One `AppTheme.light` supplies colors, type and shapes, with an `AppThemeColors` extension for the roles Material lacks. Two shared widgets (`NumberedMarker`, `VehicleDamageDiagram`) are used by the rebuilt screens. Business rules stay in the existing controllers.

**Tech Stack:** Flutter 3.47.2, bundled Material library, flutter_bloc, flutter_test. No new packages.

**Spec:** `docs/superpowers/specs/2027-01-01-ui-overhaul-design.md`

## Global Constraints

- Colors: surface `#FFFFFF`, tint `#E9F1F4`, ink `#0D263D`, muted ink `#50606E`, action `#00607F`, "New" pill `#25E4E5`, damage `#C2301A`, divider `#D5DCE2`.
- Cyan is used only for the "New" pill, with ink text on it.
- Barlow for text, Barlow Semi Condensed for headings, bundled with their license.
- Sentence case. No all-caps labels, gradients or glows.
- Touch targets at least 48 px. Text contrast at least 4.5:1. Color is never the only signal.
- Works on small phones, landscape, tablets and 200% text.
- Keep existing widget keys. Change a test only where wording or layout changes on purpose.
- The whole overhaul is one branch (`feature/ui-overhaul`) and one pull request, with at least one focused commit per task.
- Screen tests pump screens with `theme: AppTheme.light`. Without it they miss layout breaks that the app's own text sizes cause.
- Every task ends with `dart format lib test`, `flutter analyze` and the full test suite, all clean.

## Review Focus

- Text at 200% on a 320 px wide phone: everything stays readable and reachable by scrolling (Tasks 2 to 5).
- A detection whose type has no price: shows "Not priced", and the total says it is partial (Task 3).
- Detections close together or at the photo's edge: markers stay inside the photo and readable (Task 3).
- A vehicle with a long label, or none: the row wraps or falls back to the plate, VIN or short ID (Task 4).
- A finding with no component, or no photo: the screen still offers a way forward (Task 5).

---

### Task 1: Theme, fonts and shared pieces

**Files:**
- Create: `assets/fonts/` (six font files and `OFL.txt`), `lib/core/theme/app_colors.dart`, `lib/presentation/widgets/numbered_marker.dart`, `lib/presentation/widgets/vehicle_damage_diagram.dart`
- Modify: `pubspec.yaml`, `lib/core/theme/theme.dart`, `lib/main.dart`, and any screen the light theme makes unreadable
- Test: `test/core/theme/theme_test.dart`, `test/presentation/widgets/numbered_marker_test.dart`, `test/presentation/widgets/vehicle_damage_diagram_test.dart`, plus the three tests that name `darkThemeMode`

**Interfaces:**
- Produces:
  - `AppColors` static constants: `surface`, `tint`, `ink`, `mutedInk`, `action`, `highlight`, `damage`, `divider`
  - `AppThemeColors extends ThemeExtension<AppThemeColors>` with `damage`, `onDamage`, `tint`, `mutedInk`, `highlight`, `onHighlight`, and `static AppThemeColors of(BuildContext)`, which falls back to the light values
  - `AppTheme.light` (`ThemeData`), replacing `AppTheme.darkThemeMode`
  - `NumberedMarker({required int number, double size = 32})`
  - `VehicleDamageDiagram({Set<VehicleComponentId> damaged = const {}, VehicleComponentId? numbered, int? number, Color? lineColor, Color? fillColor, String? semanticLabel})`, top view, front at the top; no label means hidden from screen readers

- [x] **Step 1: Write failing theme tests.** Assert the scheme is light; `primary`, `surface`, `onSurface`, `error` equal the values above; `bodyMedium` uses `Barlow` and `titleLarge` uses `Barlow Semi Condensed`; status bar icons are dark; filled, outlined and text buttons are at least 48 px high. Compute contrast for ink, muted ink, action and damage on surface, muted ink on tint, and ink on highlight, each at least 4.5.
- [x] **Step 2: Write failing widget tests.** Marker shows its number and grows with text scale. Diagram: every `VehicleComponentId` has a top-view region; `left_*` parts have centers left of the middle and `right_*` parts right of it; the painter repaints when `damaged` changes; the semantic label is exposed, and absent when null.
- [x] **Step 3: Run them.** `flutter test test/core test/presentation/widgets/numbered_marker_test.dart test/presentation/widgets/vehicle_damage_diagram_test.dart`. Expected: fail, names not defined.
- [x] **Step 4: Bundle the fonts and register the license** through `LicenseRegistry.addLicense` in `main.dart`, so it appears with the app's other licenses.
- [x] **Step 5: Implement the theme and both widgets.** The diagram draws `VehicleMapGeometry.forView(VehicleView.top)` scaled with `VehicleMapTransform`.
- [x] **Step 6: Switch `main.dart` to `AppTheme.light`.** Check every screen for text or controls that relied on a dark background, and fix those. `AppPalette` stays until Task 6.
- [x] **Step 7: Run the full checks.**

### Task 2: Home and login

**Files:** Modify `home_screen.dart`, `login_screen.dart`. Test `home_screen_test.dart`, new `login_screen_test.dart`.

**Interfaces:** Consumes `VehicleDamageDiagram`, `AppThemeColors`.

- [x] **Step 1: Write failing tests.** Home shows "What would you like to do?", then Analyze Photo and Live Detection, then Assessment Workspace with one "New" pill and no "BETA". No all-caps section labels. Sign out has the tooltip "Sign out". At 320 px and 200% text there is no overflow, the tiles stack, and all three choices can be scrolled to. Login at the same size has no overflow in both sign-in and sign-up modes.
- [x] **Step 2: Run them and see them fail.**
- [x] **Step 3: Rebuild Home** to the mockup. The horizontal car is `VehicleDamageDiagram` in a `RotatedBox`, without a semantic label, centered in the space above the text.
- [x] **Step 4: Restyle login** from the theme: no gradient, no fixed colors, "Sign in" and "Create account" in sentence case, matching "Sign out" on Home. Sign-in behavior is unchanged.
- [x] **Step 5: Run the full checks, including both screens on a simulator.**

### Task 3: Photo results

**Files:** Create `lib/models/photo_damage.dart`, `lib/presentation/widgets/photo_damage_markers.dart`, `lib/presentation/widgets/photo_results_view.dart`, `lib/services/upright_photo.dart`. Modify `single_image_screen.dart`. Delete `photo_detections_button.dart` and its test once the results list covers the same cases.

**Interfaces:**
- Consumes: `NumberedMarker`.
- Produces: `PhotoDamage({required String name, double? confidence, double? estimate, Rect? box})` with `PhotoDamage.fromDetection(Map<String, dynamic>)`; `PhotoResultsView({required ImageProvider photo, required Size photoSize, required List<PhotoDamage> damages, required GlobalKey reportKey, required VoidCallback onAnotherPhoto, required ValueChanged<Rect> onShare, bool isSharing = false})`; `uprightPhoto(Uint8List)`, which turns a photo with a rotation tag upright before detection, because Android's detector ignores the tag.

- [x] **Step 1: Write failing tests.** Names and prices match today's mapping. Two detections give markers 1 and 2 and matching rows, and total `$750`. An unpriced type shows "Not priced" and the total reads "Rough total, 1 not priced". Zero detections reads "No damage detected. This does not rule out damage." and shows no total. "From fixed prices. Not a quote." and the misread note are visible. Edge and overlapping boxes keep markers inside the photo and at least 8 px apart where the photo has room.
- [x] **Step 2: Run them and see them fail.**
- [x] **Step 3: Build the view.** Use the original photo, not the annotated one. Remove the price and number drawing from the image code; keep orientation handling.
- [x] **Step 4: Keep sharing complete.** The shared image includes the photo, markers, the whole list, the total and the "Not a quote" line, even when the list is longer than the screen.
- [x] **Step 5: Add loading, analyzing and failed states.** A failed analysis offers "Try another photo".
- [x] **Step 6: Run the full checks, then check Live Detection on a real phone.**

### Task 4: Assessment Workspace list

**Files:** Create `lib/presentation/widgets/assessment_list_row.dart`. Modify `assessment_workflow_screen.dart`, `assessment_progress.dart`. Tests beside each.

**Interfaces:**
- Consumes: `VehicleDamageDiagram`.
- Produces: `AssessmentProgress.nextStage` (`AssessmentStage?`, the first stage that is not ready), `AssessmentProgress.affectedComponents` (`Set<VehicleComponentId>`, from proposed and confirmed findings).

- [x] **Step 1: Write failing tests.** `nextStage` for an assessment blocked at each stage, and null when all are ready. Dismissed findings and findings without a component are left out of `affectedComponents`. Rows show label, next step (or Completed or Voided) and updated time, and not the Appraiser name. The Appraiser name is on the assessment screen. Empty state explains how to start. Long labels wrap at 200% text.
- [x] **Step 2: Run them and see them fail.**
- [x] **Step 3: Implement the two getters and the row.**
- [x] **Step 4: Replace the floating button** with a full-width "New assessment" button at the bottom, keeping the `new-assessment` key.
- [x] **Step 5: Run the full checks.**

### Task 5: Finding Review

**Files:** Create `lib/presentation/widgets/focused_finding_view.dart`. Modify `assessment_finding_review_screen.dart`, `observation_evidence.dart`. Extend the existing screen test.

**Interfaces:** Consumes `VehicleDamageDiagram`, `ObservationImageOverlay`. Keep the keys `focused-component`, `focused-damage-type`, `not-damage-*`, `confirm-and-next-*`, `finding-more-actions-*`.

- [x] **Step 1: Write failing tests.** Heading reads "Is this a dent?" for a dent, "Is this a scratch?" for a scratch, "Is this damage?" for the detector's general damage types, and "What damage is this?" with no type. The diagram marks the finding's component with its number and opens the vehicle map when tapped. No component reads "Choose component" with a blank diagram. No photo says so and keeps both buttons. The decision buttons stay visible while the rest scrolls, and the fields move below the diagram at 200% text.
- [x] **Step 2: Run them and see them fail.**
- [x] **Step 3: Build the view.** Turn photos with a rotation tag upright for detection with `uprightPhoto`, as Analyze Photo does, so outlines match the displayed photo. Draw the detection outline at a constant on-screen width. Today it scales with the photo, so it is almost invisible on a large photo shown small. The button reads "Confirm and next" only when quick confirm is allowed, otherwise "Review details". All menu actions, the reviewed list and "Continue to severity" keep their current rules.
- [x] **Step 4: Run the full checks, with the existing tests passing apart from deliberate wording changes.**

### Task 6: Consistency and accessibility pass

**Files:** Remaining screens and widgets that name `AppPalette`. Delete `app_palette.dart`.

- [ ] **Step 1: Move the remaining users of `AppPalette`** onto the theme. Camera and full-screen photo controls keep dark backgrounds.
- [ ] **Step 2: Run Impeccable's critique** on screenshots of every screen and fix what it finds within the spec.
- [ ] **Step 3: Check every screen** at 320 px, landscape, tablet width and 200% text, and with a screen reader.
- [ ] **Step 4: Run the full checks and delete `app_palette.dart`.**
