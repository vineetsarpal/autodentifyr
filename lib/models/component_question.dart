import 'package:autodentifyr/models/vehicle_component.dart';

final _position = RegExp(r'^((?:left|right|front|rear) )+');

/// Asks which of [candidates] is damaged, with one short answer for each.
///
/// Parts that differ only in position share the part's name in the question:
/// "Which fender?", answered by "Left front" or "Right front".
({String question, List<String> answers}) componentQuestion(
  List<VehicleComponentId> candidates,
) {
  final labels = [
    for (final id in candidates) VehicleComponentCatalog.byId(id).label,
  ];
  final parts = {
    for (final label in labels)
      label.toLowerCase().replaceFirst(_position, '').trim(),
  };
  final sharedPart = parts.length == 1 ? parts.single : null;
  if (sharedPart == null ||
      labels.any((label) => label.length <= sharedPart.length)) {
    return (question: 'Which part?', answers: labels);
  }
  return (
    question: 'Which $sharedPart?',
    answers: [
      for (final label in labels)
        label.substring(0, label.length - sharedPart.length).trim(),
    ],
  );
}
