import 'dart:io';

import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/damage_names.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/widgets/observation_evidence.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:flutter/material.dart';

/// A detection and the photo it was made on.
typedef FindingEvidence = ({Capture capture, DamageObservation observation});

/// One finding to decide on: the question, its photo, and where it is.
///
/// The decision itself is in [FindingDecisionBar], which stays on screen while
/// this scrolls.
class FocusedFindingView extends StatefulWidget {
  const FocusedFindingView({
    super.key,
    required this.finding,
    required this.number,
    required this.total,
    required this.component,
    required this.evidence,
    required this.menu,
    required this.onOpenEvidence,
    required this.onOpenCapture,
    required this.onOpenMap,
    required this.onReview,
    this.supportingCapture,
  });

  final DamageFinding finding;
  final int number;
  final int total;

  /// The recorded component, or the detector's exact suggestion.
  final VehicleComponentId? component;
  final List<FindingEvidence> evidence;

  /// Shown when there is no detection to outline.
  final Capture? supportingCapture;
  final Widget menu;
  final void Function(Capture capture, DamageObservation observation)
  onOpenEvidence;
  final ValueChanged<Capture> onOpenCapture;
  final VoidCallback onOpenMap;
  final VoidCallback onReview;

  @override
  State<FocusedFindingView> createState() => _FocusedFindingViewState();
}

class _FocusedFindingViewState extends State<FocusedFindingView> {
  int _selectedPhoto = 0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = AppThemeColors.of(context);
    final evidence = widget.evidence;
    final selected = evidence.isEmpty
        ? null
        : evidence[_selectedPhoto.clamp(0, evidence.length - 1)];
    final position = 'Finding ${widget.number} of ${widget.total}';
    final confidence = selected?.observation.confidence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        damageQuestion(widget.finding.damageType),
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      confidence == null
                          ? position
                          : '$position, ${(confidence * 100).toStringAsFixed(0)}% confidence',
                      key: const Key('finding-review-progress'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              widget.menu,
            ],
          ),
        ),
        _photo(context, selected),
        if (evidence.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Wrap(
              spacing: 8,
              children: [
                for (var index = 0; index < evidence.length; index++)
                  ChoiceChip(
                    label: Text('Photo ${index + 1}'),
                    selected: evidence[index] == selected,
                    onSelected: (_) => setState(() => _selectedPhoto = index),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: LayoutBuilder(builder: _details),
        ),
      ],
    );
  }

  Widget _photo(BuildContext context, FindingEvidence? selected) {
    final colors = AppThemeColors.of(context);
    final supporting = widget.supportingCapture;
    if (selected == null && supporting == null) {
      return Container(
        color: colors.tint,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Text(
          'No photo is available for this finding.',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.mutedInk),
        ),
      );
    }
    void open() => selected == null
        ? widget.onOpenCapture(supporting!)
        : widget.onOpenEvidence(selected.capture, selected.observation);
    final screenHeight = MediaQuery.sizeOf(context).height;
    return SizedBox(
      height: (screenHeight * .28).clamp(160.0, 420.0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            key: selected == null
                ? null
                : Key('open-finding-observation-${selected.observation.id}'),
            // The labelled button below does the same for screen readers.
            excludeFromSemantics: true,
            onTap: open,
            child: selected == null
                ? ColoredBox(
                    color: colors.tint,
                    child: Image.file(
                      File(supporting!.localPath),
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.image_not_supported_outlined),
                    ),
                  )
                : ObservationImageOverlay(
                    capture: selected.capture,
                    observation: selected.observation,
                    imageKey: Key(
                      'finding-observation-image-${selected.observation.id}',
                    ),
                    boundsKey: Key(
                      'finding-thumbnail-bounds-${selected.observation.id}',
                    ),
                    outlineColor: AppColors.surface,
                    backgroundColor: colors.tint,
                  ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: IconButton(
              tooltip: 'Enlarge photo',
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.surface,
                fixedSize: const Size.square(48),
              ),
              onPressed: open,
              icon: const Icon(Icons.open_in_full, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, BoxConstraints constraints) {
    final colors = AppThemeColors.of(context);
    final component = widget.component;
    final damageType = widget.finding.damageType?.trim() ?? '';
    final map = Material(
      color: colors.tint,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('finding-map'),
        onTap: widget.onOpenMap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: SizedBox(
            height: 250,
            child: Semantics(
              button: true,
              child: VehicleDamageDiagram(
                damaged: {?component},
                numbered: component,
                number: component == null ? null : widget.number,
                semanticLabel: component == null
                    ? 'Vehicle map, no component chosen'
                    : 'Vehicle map, ${VehicleComponentCatalog.byId(component).label} marked',
              ),
            ),
          ),
        ),
      ),
    );
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _EditableField(
          key: const Key('focused-component'),
          label: 'Component',
          value: component == null
              ? 'Choose component'
              : VehicleComponentCatalog.byId(component).label,
          onTap: widget.onReview,
        ),
        const Divider(height: 1),
        _EditableField(
          key: const Key('focused-damage-type'),
          label: 'Damage type',
          value: damageType.isEmpty
              ? 'Add damage type'
              : damageName(damageType),
          onTap: widget.onReview,
        ),
      ],
    );
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (largeText || constraints.maxWidth < 320) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: map),
          const SizedBox(height: 8),
          fields,
        ],
      );
    }
    return Row(
      children: [
        map,
        const SizedBox(width: 24),
        Expanded(child: fields),
      ],
    );
  }
}

class _EditableField extends StatelessWidget {
  const _EditableField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = AppThemeColors.of(context).mutedInk;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.bodyMedium?.copyWith(color: muted),
                      ),
                      Text(value, style: textTheme.titleMedium),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.edit_outlined, size: 20, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The two ways to settle a finding, kept in reach at the bottom.
class FindingDecisionBar extends StatelessWidget {
  const FindingDecisionBar({
    super.key,
    required this.findingId,
    required this.canConfirm,
    required this.onNotDamage,
    required this.onConfirm,
  });

  final String findingId;

  /// Whether the suggestion is complete enough to accept in one tap.
  final bool canConfirm;

  /// Both are null while a decision is being saved.
  final VoidCallback? onNotDamage;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    const size = Size(64, 54);
    final notDamage = FilledButton(
      key: Key('not-damage-$findingId'),
      style: FilledButton.styleFrom(
        minimumSize: size,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        backgroundColor: AppThemeColors.of(context).tint,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      onPressed: onNotDamage,
      child: const Text('Not damage', textAlign: TextAlign.center),
    );
    final confirm = FilledButton(
      key: Key('confirm-and-next-$findingId'),
      style: FilledButton.styleFrom(
        minimumSize: size,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      onPressed: onConfirm,
      child: Text(
        canConfirm ? 'Confirm and next' : 'Review details',
        textAlign: TextAlign.center,
      ),
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: stacked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [confirm, const SizedBox(height: 8), notDamage],
                  )
                : Row(
                    children: [
                      Expanded(flex: 2, child: notDamage),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: confirm),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
