import 'package:flutter/material.dart';

const _pageWidth = 640.0;

/// Keeps a page's content at a readable width on tablets and in landscape.
class PageContent extends StatelessWidget {
  const PageContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _pageWidth),
      child: child,
    ),
  );
}

/// The one main action of a page, always in reach at the bottom.
class PageAction extends StatelessWidget {
  const PageAction({
    super.key,
    required this.buttonKey,
    required this.label,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.only(bottom: 16),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _pageWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: buttonKey,
              style: FilledButton.styleFrom(minimumSize: const Size(64, 54)),
              onPressed: onPressed,
              child: Text(label, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A form field with its name above it, where long names can wrap.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Read out as the field's own name instead of as separate text.
      ExcludeSemantics(child: Text(label)),
      const SizedBox(height: 6),
      Semantics(label: label, child: child),
    ],
  );
}
