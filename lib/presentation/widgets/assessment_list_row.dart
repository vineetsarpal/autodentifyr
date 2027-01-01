import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/controllers/assessment_progress.dart';
import 'package:autodentifyr/presentation/widgets/assessment_date_time.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:flutter/material.dart';

/// One assessment in a list: where the damage is, which vehicle it is and what
/// it needs next.
class AssessmentListRow extends StatelessWidget {
  const AssessmentListRow({
    super.key,
    required this.assessment,
    required this.vehicleLabel,
    required this.onTap,
    this.now,
  });

  final IntakeAssessment assessment;
  final String vehicleLabel;
  final VoidCallback onTap;

  /// Decides whether the last update was today. Defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    final progress = AssessmentProgress.fromAssessment(assessment);
    final isDraft = assessment.status == IntakeAssessmentStatus.draft;
    final nextStage = progress.nextStage ?? AssessmentStage.finalReview;
    final affected = progress.affectedComponents;
    // Leaves room for whole words on a narrow phone.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: VehicleDamageDiagram(damaged: affected),
                ),
                SizedBox(width: largeText ? 12 : 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vehicleLabel, style: theme.textTheme.titleLarge),
                      Text(
                        isDraft ? nextStage.action : assessment.status.label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: switch (nextStage) {
                            _ when !isDraft => colors.mutedInk,
                            AssessmentStage.findings => colors.damage,
                            _ => theme.colorScheme.primary,
                          },
                        ),
                      ),
                      Text(
                        'Updated ${formatRecentAssessmentDateTime(context, assessment.updatedAt, now: now)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.mutedInk,
                        ),
                      ),
                      if (affected.isNotEmpty)
                        Semantics(
                          label:
                              'Damage: ${affected.map((id) => VehicleComponentCatalog.byId(id).label).join(', ')}',
                          child: const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
                if (!largeText) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: colors.mutedInk),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
