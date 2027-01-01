import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/presentation/bloc/auth/auth_bloc.dart';
import 'package:autodentifyr/presentation/screens/camera_inference_screen.dart';
import 'package:autodentifyr/presentation/screens/single_image_screen.dart';
import 'package:autodentifyr/presentation/controllers/assessment_workflow_composition.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';

/// Home screen that presents mode selection after login
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _maxContentWidth = 560.0;
  static const _maxContentHeight = 780.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('AutoDentifyr'),
      centerTitle: false,
      titleSpacing: 20,
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
          icon: const Icon(Icons.logout),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: _maxContentWidth,
                minHeight: math.min(constraints.maxHeight, _maxContentHeight),
              ),
              child: IntrinsicHeight(
                child: _content(
                  context,
                  Size(
                    math.min(constraints.maxWidth, _maxContentWidth),
                    constraints.maxHeight,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context, Size available) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.textScalerOf(context).scale(300),
            ),
            child: Semantics(
              header: true,
              child: Text(
                'What would you like to do?',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _quickChoices(context, available),
        const SizedBox(height: 12),
        Expanded(child: _WorkspacePanel(width: available.width - 40)),
      ],
    ),
  );

  Widget _quickChoices(BuildContext context, Size available) {
    final minHeight = (available.height * .28).clamp(150.0, 212.0);
    final photo = _QuickChoice(
      icon: Icons.image_outlined,
      title: 'Analyze Photo',
      description: 'Check one image for visible damage',
      minHeight: minHeight,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const SingleImageScreen()),
      ),
    );
    final live = _QuickChoice(
      icon: Icons.videocam_outlined,
      title: 'Live Detection',
      description: 'Preview damage detection in real time',
      minHeight: minHeight,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const CameraInferenceScreen()),
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [photo, const SizedBox(height: 12), live],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: photo),
          const SizedBox(width: 12),
          Expanded(child: live),
        ],
      ),
    );
  }
}

/// One tappable choice, read aloud as a single button.
class _ChoiceSurface extends StatelessWidget {
  const _ChoiceSurface({
    required this.color,
    required this.onTap,
    required this.child,
  });

  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class _QuickChoice extends StatelessWidget {
  const _QuickChoice({
    required this.icon,
    required this.title,
    required this.description,
    required this.minHeight,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final double minHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    return _ChoiceSurface(
      color: colors.tint,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 34, color: theme.colorScheme.primary),
              const SizedBox(height: 22),
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedInk,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspacePanel extends StatelessWidget {
  const _WorkspacePanel({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    final onPanel = theme.colorScheme.onSecondary;
    final panel = theme.colorScheme.secondary;
    final carWidth = math.min(width - 40, 380.0);
    return _ChoiceSurface(
      color: panel,
      onTap: () async {
        final screen = await openAssessmentWorkflowScreen();
        if (!context.mounted) return;
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => screen));
      },
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                // A fixed size, because the panel is measured before layout.
                child: SizedBox(
                  width: carWidth,
                  height: carWidth * VehicleDamageDiagram.aspectRatio,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: VehicleDamageDiagram(
                      lineColor: Color.lerp(panel, onPanel, .7),
                      fillColor: panel,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Assessment Workspace',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: onPanel,
                    fontSize: 26,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.highlight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    child: Text(
                      'New',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onHighlight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    'Create and manage documented vehicle intake assessments',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Color.lerp(panel, onPanel, .84),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.chevron_right, color: onPanel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
