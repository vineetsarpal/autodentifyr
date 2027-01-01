import 'dart:io';

import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/component_question.dart';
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
    required this.damageType,
    required this.evidence,
    required this.menu,
    required this.onOpenEvidence,
    required this.onOpenCapture,
    required this.onChooseComponent,
    required this.onOpenMap,
    required this.onChooseDamageType,
    this.likelyComponents = const [],
    this.supportingCapture,
  });

  final DamageFinding finding;
  final int number;
  final int total;

  /// The component to show: chosen, recorded or suggested.
  final VehicleComponentId? component;

  /// Offered as buttons when the detector cannot tell which one it is.
  final List<VehicleComponentId> likelyComponents;

  /// The damage type to show: chosen, recorded or suggested.
  final String? damageType;
  final List<FindingEvidence> evidence;

  /// Shown when there is no detection to outline.
  final Capture? supportingCapture;
  final Widget menu;
  final void Function(Capture capture, DamageObservation observation)
  onOpenEvidence;
  final ValueChanged<Capture> onOpenCapture;
  final ValueChanged<VehicleComponentId> onChooseComponent;
  final VoidCallback onOpenMap;
  final VoidCallback onChooseDamageType;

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
                        damageQuestion(widget.damageType),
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
    final damageType = widget.damageType?.trim() ?? '';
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
        if (widget.likelyComponents.isEmpty)
          _EditableField(
            key: const Key('focused-component'),
            label: 'Component',
            value: component == null
                ? 'Choose component'
                : VehicleComponentCatalog.byId(component).label,
            onTap: widget.onOpenMap,
          )
        else
          _likelyComponents(context),
        const Divider(height: 1),
        _EditableField(
          key: const Key('focused-damage-type'),
          label: 'Damage type',
          value: damageType.isEmpty
              ? 'Add damage type'
              : damageName(damageType),
          onTap: widget.onChooseDamageType,
        ),
      ],
    );
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (largeText || constraints.maxWidth < 320) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Likely parts come first, so answering does not need scrolling.
          if (widget.likelyComponents.isEmpty) ...[
            Center(child: map),
            const SizedBox(height: 8),
            fields,
          ] else ...[
            fields,
            const SizedBox(height: 8),
            Center(child: map),
          ],
        ],
      );
    }
    return Row(
      children: [
        map,
        SizedBox(width: widget.likelyComponents.isEmpty ? 24 : 16),
        Expanded(child: fields),
      ],
    );
  }

  Widget _likelyComponents(BuildContext context) {
    final likely = widget.likelyComponents;
    final component = widget.component;
    final (:question, :answers) = componentQuestion(likely);
    final rows = _rowsBySide(likely);
    return Padding(
      key: const Key('likely-components'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(question, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final id in row)
                      Expanded(
                        child: _AnswerButton(
                          key: Key('likely-component-${id.wireValue}'),
                          label: answers[likely.indexOf(id)],
                          semanticsLabel: VehicleComponentCatalog.byId(
                            id,
                          ).label,
                          selected: id == component,
                          onTap: () => widget.onChooseComponent(id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          // Picked on the map, so it has no button of its own yet.
          if (component != null && !likely.contains(component)) ...[
            _AnswerButton(
              label: VehicleComponentCatalog.byId(component).label,
              selected: true,
              onTap: widget.onOpenMap,
            ),
            const SizedBox(height: 8),
          ],
          _AnswerButton(
            key: const Key('another-part'),
            label: 'Another part',
            onTap: widget.onOpenMap,
          ),
        ],
      ),
    );
  }

  /// Left parts on the left and right parts on the right, as on the car.
  /// Parts that do not pair up get a row each.
  static List<List<VehicleComponentId>> _rowsBySide(
    List<VehicleComponentId> parts,
  ) {
    List<VehicleComponentId> on(String side) => [
      for (final id in parts)
        if (VehicleComponentCatalog.byId(id).label.startsWith('$side ')) id,
    ];
    final left = on('Left');
    final right = on('Right');
    if (left.length != right.length ||
        left.length + right.length != parts.length) {
      return [
        for (final id in parts) [id],
      ];
    }
    return [
      for (final (index, id) in left.indexed) [id, right[index]],
    ];
  }
}

/// A choice that is easy to hit with one hand, and fills the width it is given.
class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    super.key,
    required this.label,
    required this.onTap,
    this.semanticsLabel,
    this.selected = false,
  });

  final String label;
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            backgroundColor: selected ? scheme.primary : null,
            foregroundColor: selected ? scheme.onPrimary : scheme.onSurface,
          ),
          onPressed: onTap,
          child: Text(
            label,
            semanticsLabel: semanticsLabel,
            textAlign: TextAlign.center,
          ),
        ),
      ),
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
    required this.confirmLabel,
    required this.onNotDamage,
    required this.onConfirm,
  });

  final String findingId;

  /// What [onConfirm] does: confirm, or ask for what is still missing.
  final String confirmLabel;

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
      child: Text(confirmLabel, textAlign: TextAlign.center),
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
