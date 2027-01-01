import 'dart:async';

import 'package:flutter/material.dart';
import 'package:autodentifyr/presentation/widgets/page_layout.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/presentation/widgets/assessment_list_row.dart';

import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/presentation/controllers/assessment_workflow_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_progress.dart';
import 'package:autodentifyr/services/assessment_repository.dart';

typedef AssessmentStageOpener =
    Future<void> Function(BuildContext context, String assessmentId);
typedef GuidedAssessmentStageOpener =
    Future<bool?> Function(
      BuildContext context,
      String assessmentId,
      AssessmentStage stage,
    );

String _vehicleLabel(Vehicle vehicle) {
  final label = vehicle.displayLabel?.trim();
  if (label != null && label.isNotEmpty) return label;
  final plate = vehicle.licencePlate?.trim();
  if (plate != null && plate.isNotEmpty) return 'Plate $plate';
  final vin = vehicle.vin?.trim();
  if (vin != null && vin.isNotEmpty) return 'VIN $vin';
  if (!vehicle.id.startsWith('vehicle-')) return vehicle.id;
  final generatedPart = vehicle.id.substring('vehicle-'.length);
  final shortId = generatedPart.length > 8
      ? generatedPart.substring(generatedPart.length - 8)
      : generatedPart;
  return 'Vehicle $shortId';
}

class AssessmentWorkflowScreen extends StatefulWidget {
  const AssessmentWorkflowScreen({
    super.key,
    required this.controller,
    required this.openEvidence,
    required this.openFindings,
    required this.openEstimate,
    required this.openSeverity,
    required this.openCompletion,
    this.openGuidedStage,
    this.onDispose,
  });

  final AssessmentWorkflowController controller;
  final AssessmentStageOpener openEvidence;
  final AssessmentStageOpener openFindings;
  final AssessmentStageOpener openEstimate;
  final AssessmentStageOpener openSeverity;
  final AssessmentStageOpener openCompletion;
  final GuidedAssessmentStageOpener? openGuidedStage;
  final Future<void> Function()? onDispose;

  @override
  State<AssessmentWorkflowScreen> createState() =>
      _AssessmentWorkflowScreenState();
}

class _AssessmentWorkflowScreenState extends State<AssessmentWorkflowScreen> {
  @override
  void dispose() {
    final release = widget.onDispose;
    if (release != null) {
      unawaited(
        release().catchError((Object error) {
          debugPrint('Unable to release workflow inference: $error');
        }),
      );
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.controller.state.phase == AssessmentWorkflowPhase.idle) {
      widget.controller.load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assessment Workspace')),
    body: SafeArea(
      minimum: const EdgeInsets.only(bottom: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, _) => _buildState(widget.controller.state),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: FilledButton.icon(
                  key: const Key('new-assessment'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 54),
                  ),
                  onPressed: _startAssessment,
                  icon: const Icon(Icons.add),
                  label: const Text('New assessment'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildState(AssessmentWorkflowState state) {
    final assessments = state.assessments;
    if (state.phase == AssessmentWorkflowPhase.idle ||
        (state.phase == AssessmentWorkflowPhase.loading &&
            assessments.isEmpty)) {
      return const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    final failed = state.phase == AssessmentWorkflowPhase.failed;
    final heading = MediaQuery.textScalerOf(context).scale(1) > 1.3
        ? theme.textTheme.titleLarge
        : theme.textTheme.headlineMedium;
    return RefreshIndicator(
      onRefresh: widget.controller.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          if (state.message case final message?)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Material(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    message,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ),
            ),
          if (assessments.isEmpty && failed)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: widget.controller.load,
                child: const Text('Try again'),
              ),
            )
          else if (assessments.isEmpty) ...[
            Semantics(
              header: true,
              child: Text('No assessments yet', style: heading),
            ),
            const SizedBox(height: 8),
            Text(
              'Start with a vehicle, then add photos of any damage. '
              'Assessments are saved on this device.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppThemeColors.of(context).mutedInk,
              ),
            ),
          ] else ...[
            Semantics(
              header: true,
              child: Text(
                '${assessments.length} assessment${assessments.length == 1 ? '' : 's'}',
                style: heading,
              ),
            ),
            const SizedBox(height: 6),
            for (final (index, assessment) in assessments.indexed) ...[
              if (index > 0) const Divider(height: 1),
              AssessmentListRow(
                key: Key('assessment-${assessment.id}'),
                assessment: assessment,
                vehicleLabel: _vehicleLabel(assessment.vehicle),
                onTap: () => _openWorkspace(assessment.id),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _openWorkspace(String assessmentId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _AssessmentWorkspaceScreen(
          assessmentId: assessmentId,
          controller: widget.controller,
          openEvidence: widget.openEvidence,
          openFindings: widget.openFindings,
          openEstimate: widget.openEstimate,
          openSeverity: widget.openSeverity,
          openCompletion: widget.openCompletion,
          openGuidedStage: widget.openGuidedStage,
          startAnother: _startAssessment,
        ),
      ),
    );
    await widget.controller.load();
  }

  Future<void> _startAssessment([Vehicle? existingVehicle]) async {
    final vehicles = widget.controller.state.vehicles;
    final profiles = widget.controller.state.appraiserProfiles;
    Vehicle? selectedVehicle = existingVehicle == null
        ? null
        : vehicles
              .where((vehicle) => vehicle.id == existingVehicle.id)
              .firstOrNull;
    AppraiserProfile? selectedProfile = profiles.firstOrNull;
    var createVehicle = existingVehicle == null;
    var createProfile = profiles.isEmpty;
    var displayLabel = '';
    var vin = '';
    var licencePlate = '';
    var appraiserName = '';
    String? newVehicleId;
    String? newProfileId;
    final formKey = GlobalKey<FormState>();
    String? saveError;
    var saving = false;
    final createdId = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => PopScope(
          canPop: !saving,
          child: AlertDialog(
            title: Text(
              existingVehicle == null ? 'New assessment' : 'Another assessment',
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (vehicles.isNotEmpty) ...[
                      Wrap(
                        key: const Key('vehicle-choice'),
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Existing vehicle'),
                            selected: !createVehicle,
                            onSelected: saving
                                ? null
                                : (_) => setDialogState(
                                    () => createVehicle = false,
                                  ),
                          ),
                          ChoiceChip(
                            label: const Text('New vehicle'),
                            selected: createVehicle,
                            onSelected: saving
                                ? null
                                : (_) => setDialogState(
                                    () => createVehicle = true,
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (!createVehicle)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Vehicle *'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<Vehicle>(
                            key: const Key('vehicle-selector'),
                            isExpanded: true,
                            itemHeight: null,
                            initialValue: selectedVehicle,
                            items: [
                              for (final vehicle in vehicles)
                                DropdownMenuItem(
                                  value: vehicle,
                                  child: Text(
                                    _vehicleLabel(vehicle),
                                    softWrap: true,
                                  ),
                                ),
                            ],
                            onChanged: saving
                                ? null
                                : (value) => setDialogState(
                                    () => selectedVehicle = value,
                                  ),
                            validator: (value) =>
                                value == null ? 'Select a Vehicle.' : null,
                            decoration: const InputDecoration(
                              hintText: 'Select a Vehicle',
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _field(
                        initialValue: displayLabel,
                        label: 'Vehicle description (optional)',
                        key: 'vehicle-display-label',
                        onChanged: (value) => displayLabel = value,
                      ),
                      _field(
                        initialValue: vin,
                        label: 'VIN (optional)',
                        key: 'vehicle-vin',
                        onChanged: (value) => vin = value,
                      ),
                      _field(
                        initialValue: licencePlate,
                        label: 'Licence plate (optional)',
                        key: 'vehicle-licence-plate',
                        onChanged: (value) => licencePlate = value,
                      ),
                    ],
                    if (profiles.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        key: const Key('appraiser-choice'),
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Select Appraiser'),
                            selected: !createProfile,
                            onSelected: saving
                                ? null
                                : (_) => setDialogState(
                                    () => createProfile = false,
                                  ),
                          ),
                          ChoiceChip(
                            label: const Text('New Appraiser'),
                            selected: createProfile,
                            onSelected: saving
                                ? null
                                : (_) => setDialogState(
                                    () => createProfile = true,
                                  ),
                          ),
                        ],
                      ),
                    ],
                    if (!createProfile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Declared Appraiser Profile *'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<AppraiserProfile>(
                            key: const Key('appraiser-selector'),
                            isExpanded: true,
                            itemHeight: null,
                            initialValue: selectedProfile,
                            items: [
                              for (final profile in profiles)
                                DropdownMenuItem(
                                  value: profile,
                                  child: Text(
                                    profile.displayName,
                                    softWrap: true,
                                  ),
                                ),
                            ],
                            onChanged: saving
                                ? null
                                : (value) => setDialogState(
                                    () => selectedProfile = value,
                                  ),
                            validator: (value) => value == null
                                ? 'Select an Appraiser Profile.'
                                : null,
                            decoration: const InputDecoration(
                              hintText: 'Select an Appraiser Profile',
                            ),
                          ),
                        ],
                      )
                    else
                      _field(
                        initialValue: appraiserName,
                        label: 'Appraiser name',
                        key: 'appraiser-name',
                        required: true,
                        onChanged: (value) => appraiserName = value,
                      ),
                    const Text(
                      'Appraiser Profiles are device-local declared identities.',
                    ),
                    if (saveError != null)
                      Text(
                        saveError!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('start-assessment'),
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          saveError = null;
                        });
                        final createdId = await widget.controller
                            .startAssessment(
                              vehicle: createVehicle
                                  ? Vehicle(
                                      id: newVehicleId ??= widget.controller
                                          .generateVehicleId(),
                                      displayLabel: _optional(displayLabel),
                                      vin: _optional(vin),
                                      licencePlate: _optional(licencePlate),
                                    )
                                  : selectedVehicle!,
                              appraiserProfile: createProfile
                                  ? AppraiserProfile(
                                      id: newProfileId ??= widget.controller
                                          .generateAppraiserProfileId(),
                                      displayName: appraiserName.trim(),
                                    )
                                  : selectedProfile!,
                            );
                        if (!dialogContext.mounted) return;
                        if (createdId != null) {
                          Navigator.pop(dialogContext, createdId);
                        } else {
                          setDialogState(() {
                            saving = false;
                            saveError =
                                widget.controller.state.message ??
                                'Unable to save Intake Assessment.';
                          });
                        }
                      },
                child: const Text('Start draft'),
              ),
            ],
          ),
        ),
      ),
    );
    if (createdId != null && mounted) await _openWorkspace(createdId);
  }

  Widget _field({
    required String initialValue,
    required String label,
    required String key,
    required ValueChanged<String> onChanged,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: LabeledField(
      label: required ? '$label *' : label,
      child: TextFormField(
        key: Key(key),
        initialValue: initialValue,
        onChanged: onChanged,
        validator: required
            ? (value) =>
                  (value?.trim().isEmpty ?? true) ? '$label is required.' : null
            : null,
      ),
    ),
  );

  String? _optional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _AssessmentWorkspaceScreen extends StatelessWidget {
  const _AssessmentWorkspaceScreen({
    required this.assessmentId,
    required this.controller,
    required this.openEvidence,
    required this.openFindings,
    required this.openEstimate,
    required this.openSeverity,
    required this.openCompletion,
    required this.openGuidedStage,
    required this.startAnother,
  });

  final String assessmentId;
  final AssessmentWorkflowController controller;
  final AssessmentStageOpener openEvidence;
  final AssessmentStageOpener openFindings;
  final AssessmentStageOpener openEstimate;
  final AssessmentStageOpener openSeverity;
  final AssessmentStageOpener openCompletion;
  final GuidedAssessmentStageOpener? openGuidedStage;
  final Future<void> Function([Vehicle? vehicle]) startAnother;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assessment Workspace')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final assessment = controller.state.assessments
              .where((value) => value.id == assessmentId)
              .firstOrNull;
          if (assessment == null) {
            return const Center(child: Text('Intake Assessment unavailable.'));
          }
          final editable = assessment.status == IntakeAssessmentStatus.draft;
          final deleting =
              controller.state.phase == AssessmentWorkflowPhase.deleting;
          final progress = AssessmentProgress.fromAssessment(assessment);
          return PageContent(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              children: [
                Text(
                  _vehicleLabel(assessment.vehicle),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(assessment.status.label),
                if (editable) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${progress.readyStageCount} of 5 stages ready, '
                    '${progress.outstandingCount} outstanding before completion',
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress.readyStageCount / 5,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 12),
                ],
                Text('Appraiser: ${assessment.appraiserProfile.displayName}'),
                if (assessment.vehicle.vin != null)
                  Text('VIN: ${assessment.vehicle.vin}'),
                if (assessment.vehicle.licencePlate != null)
                  Text('Licence plate: ${assessment.vehicle.licencePlate}'),
                const SizedBox(height: 20),
                _stage(
                  stage: AssessmentStage.evidence,
                  progress: progress,
                  key: 'open-evidence',
                  icon: Icons.add_a_photo_outlined,
                  label: AssessmentStage.evidence.action,
                  enabled: editable,
                  onPressed: openEvidence,
                  context: context,
                ),
                _stage(
                  stage: AssessmentStage.findings,
                  progress: progress,
                  key: 'open-findings',
                  icon: Icons.fact_check_outlined,
                  label: AssessmentStage.findings.action,
                  enabled: editable,
                  onPressed: openFindings,
                  context: context,
                ),
                _stage(
                  stage: AssessmentStage.severity,
                  progress: progress,
                  key: 'open-severity',
                  icon: Icons.monitor_heart_outlined,
                  label: AssessmentStage.severity.action,
                  enabled: editable,
                  onPressed: openSeverity,
                  context: context,
                ),
                _stage(
                  stage: AssessmentStage.estimate,
                  progress: progress,
                  key: 'open-estimate',
                  icon: Icons.receipt_long_outlined,
                  label: AssessmentStage.estimate.action,
                  enabled: editable,
                  onPressed: openEstimate,
                  context: context,
                ),
                _stage(
                  stage: AssessmentStage.finalReview,
                  progress: progress,
                  key: 'open-completion',
                  icon: Icons.task_alt_outlined,
                  label: editable
                      ? AssessmentStage.finalReview.action
                      : 'Revisions and reports',
                  enabled: true,
                  onPressed: openCompletion,
                  context: context,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('delete-assessment'),
                  onPressed: deleting
                      ? null
                      : () => _deleteAssessment(context, assessment),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete assessment'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await startAnother(assessment.vehicle);
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('New assessment for this vehicle'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Future<void> _deleteAssessment(
    BuildContext context,
    IntakeAssessment assessment,
  ) async {
    final status = assessment.status.label;
    final historical = assessment.status != IntakeAssessmentStatus.draft;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          historical ? 'Delete historical assessment?' : 'Delete assessment?',
        ),
        content: Text(
          historical
              ? 'Permanently delete the $status Intake Assessment for '
                    '${_vehicleLabel(assessment.vehicle)}? This will permanently '
                    'remove all completed revisions and audit history. This '
                    'cannot be undone. Exported Reports and backups are '
                    'unaffected.'
              : 'Delete the Draft assessment for '
                    '${_vehicleLabel(assessment.vehicle)}? Its history and '
                    'device-local evidence will be permanently removed. '
                    'Exported Reports and backups are unaffected.',
        ),
        actions: [
          TextButton(
            key: const Key('delete-cancel'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete assessment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = await controller.deleteAssessment(assessmentId);
    if (!context.mounted) return;
    if (result is AssessmentDeleted) {
      Navigator.pop(context);
      return;
    }
    final message = result is AssessmentDeleteNotFound
        ? 'This assessment was already deleted. The workspace has been refreshed.'
        : result is AssessmentDeleteFailed
        ? result.message
        : 'Unable to delete the assessment.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _stage({
    required AssessmentStage stage,
    required AssessmentProgress progress,
    required String key,
    required IconData icon,
    required String label,
    required bool enabled,
    required AssessmentStageOpener onPressed,
    required BuildContext context,
  }) => Card(
    child: ListTile(
      key: Key(key),
      enabled: enabled,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(_stageSubtitle(progress, stage)),
      trailing: const Icon(Icons.chevron_right),
      onTap: enabled
          ? () async {
              if (openGuidedStage == null) {
                await onPressed(context, assessmentId);
                await controller.load();
              } else {
                var current = stage;
                while (true) {
                  final continueNext = await openGuidedStage!(
                    context,
                    assessmentId,
                    current,
                  );
                  await controller.load();
                  if (!context.mounted ||
                      continueNext != true ||
                      controller.state.phase != AssessmentWorkflowPhase.ready ||
                      current.next == null) {
                    break;
                  }
                  current = current.next!;
                }
              }
            }
          : null,
    ),
  );

  String _stageSubtitle(AssessmentProgress progress, AssessmentStage stage) {
    if (progress.assessment.status != IntakeAssessmentStatus.draft) {
      return progress.assessment.status.label;
    }
    final summary = switch (stage) {
      AssessmentStage.evidence =>
        progress.acceptedCaptureCount == 1
            ? '1 accepted Capture'
            : '${progress.acceptedCaptureCount} accepted Captures',
      AssessmentStage.findings =>
        progress.proposedDecisionCount == 1
            ? '1 Proposed decision needed'
            : '${progress.proposedDecisionCount} Proposed decisions needed',
      AssessmentStage.severity || AssessmentStage.estimate
          when progress.confirmedFindingCount == 0 =>
        'No confirmed findings',
      AssessmentStage.severity =>
        '${progress.currentSeverityReviewCount} of ${progress.confirmedFindingCount} Confirmed reviewed',
      AssessmentStage.estimate =>
        '${progress.currentEstimateReviewCount} of ${progress.confirmedFindingCount} Confirmed current',
      AssessmentStage.finalReview => 'Final review',
    };
    final prerequisite = progress.prerequisiteFor(stage);
    if (prerequisite != null) return '$summary. $prerequisite';
    return '$summary. ${progress.readyFor(stage) ? 'Ready' : '${progress.outstandingFor(stage)} outstanding'}';
  }
}
