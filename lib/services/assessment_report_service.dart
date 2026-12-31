import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

import 'package:autodentifyr/models/assessment.dart';

class AssessmentReportSection {
  AssessmentReportSection({required this.heading, required List<String> lines})
    : lines = List.unmodifiable(lines);

  final String heading;
  final List<String> lines;
}

class AssessmentReportDocument {
  AssessmentReportDocument({
    required this.revisionId,
    required this.revisionNumber,
    required this.title,
    required List<Capture> captures,
    required List<AssessmentReportSection> sections,
  }) : captures = List.unmodifiable(captures),
       sections = List.unmodifiable(sections);

  final String revisionId;
  final int revisionNumber;
  final String title;
  final List<Capture> captures;
  final List<AssessmentReportSection> sections;

  String get canonicalText => [
    title,
    for (final section in sections) ...['', section.heading, ...section.lines],
  ].join('\n');
}

class AssessmentReportArtifact {
  const AssessmentReportArtifact({
    required this.revisionId,
    required this.canonicalText,
    required this.mimeType,
    required this.bytes,
  });

  final String revisionId;
  final String canonicalText;
  final String mimeType;
  final Uint8List bytes;
}

class AssessmentReportFileStore {
  const AssessmentReportFileStore({required Directory directory})
    : _directory = directory;

  final Directory _directory;

  Future<File> save(AssessmentReportArtifact artifact) async {
    final extension = switch (artifact.mimeType) {
      'application/pdf' => 'pdf',
      'image/png' => 'png',
      _ => throw const AssessmentInvariantViolation(
        'Unsupported Report artifact type.',
      ),
    };
    final safeRevisionId = artifact.revisionId.replaceAll(
      RegExp(r'[^A-Za-z0-9._-]'),
      '_',
    );
    if (safeRevisionId.isEmpty) {
      throw const AssessmentInvariantViolation(
        'A Report artifact requires a revision identity.',
      );
    }
    await _directory.create(recursive: true);
    final destination = File('${_directory.path}/$safeRevisionId.$extension');
    final temporary = File('${destination.path}.tmp');
    await temporary.writeAsBytes(artifact.bytes, flush: true);
    return temporary.rename(destination.path);
  }
}

Future<AssessmentReportFileStore> openDeviceLocalAssessmentReportStore() async {
  final supportDirectory = await getApplicationSupportDirectory();
  return AssessmentReportFileStore(
    directory: Directory('${supportDirectory.path}/assessment_reports'),
  );
}

class AssessmentReportService {
  AssessmentReportDocument build({
    required IntakeAssessment assessment,
    required String revisionId,
  }) {
    final revision = assessment.completedRevisions
        .where((candidate) => candidate.id == revisionId)
        .firstOrNull;
    if (revision == null) {
      throw AssessmentInvariantViolation(
        'Preliminary Damage Assessment revision $revisionId was not found.',
      );
    }
    final voidRecord = assessment.voidRecord;
    return AssessmentReportDocument(
      revisionId: revision.id,
      revisionNumber: revision.revisionNumber,
      title: 'Preliminary Damage Assessment',
      captures: revision.captures,
      sections: [
        if (voidRecord != null)
          AssessmentReportSection(
            heading: 'VOIDED',
            lines: [
              'Reason: ${voidRecord.reason}',
              'Voided by: ${voidRecord.voidedByName}',
              'Voided at: ${_time(voidRecord.voidedAt)}',
            ],
          ),
        AssessmentReportSection(
          heading: 'Vehicle',
          lines: [
            if (revision.vehicleSnapshot.displayLabel != null)
              revision.vehicleSnapshot.displayLabel!,
            if (revision.vehicleSnapshot.vin != null)
              'VIN: ${revision.vehicleSnapshot.vin}',
            if (revision.vehicleSnapshot.licencePlate != null)
              'Licence plate: ${revision.vehicleSnapshot.licencePlate}',
            'Internal Vehicle ID: ${revision.vehicleSnapshot.id}',
          ],
        ),
        AssessmentReportSection(
          heading: 'Photos',
          lines: [
            for (final capture in revision.captures)
              'Photo ${capture.id}: ${capture.source.name}',
          ],
        ),
        AssessmentReportSection(
          heading: 'Outcome',
          lines: [
            revision.isNoVisibleDamageOutcome
                ? 'No Visible Damage Outcome'
                : '${revision.confirmedFindings.length} Confirmed Finding(s)',
          ],
        ),
        AssessmentReportSection(
          heading: 'Confirmed Findings',
          lines: revision.confirmedFindings.isEmpty
              ? ['None']
              : [
                  for (final finding in revision.confirmedFindings)
                    '${finding.vehicleComponent.label} - ${finding.damageType}; photos ${finding.supportingCaptureIds.join(', ')}${finding.manualEvidenceNote == null ? '' : '; Appraiser note: ${finding.manualEvidenceNote}'}',
                ],
        ),
        _estimateSection(revision.estimate),
        _severitySection(revision.severityAssessments),
        AssessmentReportSection(
          heading: 'Limitations',
          lines: revision.limitations.isEmpty
              ? ['No additional limitations recorded.']
              : revision.limitations,
        ),
        AssessmentReportSection(
          heading: 'Important',
          lines: const [
            'This preliminary assessment is not a Formal Repair Estimate or repair authorization.',
          ],
        ),
        AssessmentReportSection(
          heading: 'Revision ${revision.revisionNumber} - audit details',
          lines: [
            'Revision ID: ${revision.id}',
            'Completed by: ${revision.completedByName} (${revision.completedByProfileId})',
            'Completed at: ${_time(revision.completedAt)}',
          ],
        ),
        AssessmentReportSection(
          heading: 'Accepted evidence history',
          lines: [
            for (final capture in revision.captures)
              'Capture ${capture.id}: ${capture.source.name}, accepted by ${capture.acceptedByProfileId} at ${_time(capture.acceptedAt)}',
            for (final observation in revision.observations)
              'Observation ${observation.id}: ${observation.rawClass}, confidence ${observation.confidence.toStringAsFixed(2)}, model ${observation.modelIdentifier}, runtime ${observation.runtimeIdentifier}',
          ],
        ),
        AssessmentReportSection(
          heading: 'Finding identities',
          lines: [
            for (final finding in revision.confirmedFindings)
              '${finding.vehicleComponent.label} - ${finding.damageType}: Finding ${finding.id}; component ${finding.vehicleComponent.id.wireValue}; observations ${finding.observationIds.join(', ')}',
          ],
        ),
        AssessmentReportSection(
          heading: 'Correction provenance',
          lines: revision.corrections.isEmpty
              ? ['No Assessment Corrections recorded.']
              : [
                  for (final correction in revision.corrections)
                    '${correction.id}: ${correction.kind.name}; Finding ${correction.findingId}; by ${correction.authorProfileId} at ${_time(correction.occurredAt)}; reason: ${correction.reason}; originals ${correction.originals.map(_correctionFindingIdentity).join(', ')}; replacements ${correction.replacements.map(_correctionFindingIdentity).join(', ')}',
                ],
        ),
      ],
    );
  }

  AssessmentReportSection _estimateSection(
    AssessmentEstimate estimate,
  ) => AssessmentReportSection(
    heading: estimate.isPartial ? 'Partial Estimate' : 'Assessment Estimate',
    lines: [
      'Source version: ${estimate.sourceVersion}',
      for (final operation in estimate.operations)
        '${operation.description}: ${_price(operation)}; Findings ${operation.findingIds.join(', ')}',
      if (estimate.operations.isEmpty) 'No Repair Operations.',
      for (final assumption in estimate.assumptions) 'Assumption: $assumption',
      if (estimate.isPartial)
        'Missing pricing acknowledged by ${estimate.missingPricingAcknowledgedByProfileId} at ${_time(estimate.missingPricingAcknowledgedAt!)}',
      for (final override in estimate.overrides)
        'Override ${override.id}: ${override.reason}; by ${override.authorProfileId} at ${_time(override.occurredAt)}',
    ],
  );

  AssessmentReportSection _severitySection(
    List<SeverityAssessment> severities,
  ) => AssessmentReportSection(
    heading: 'Severity Assessments',
    lines: severities.isEmpty
        ? ['Not applicable.']
        : [
            for (final severity in severities) ...[
              '${severity.findingId}: ${_level(severity.reviewedLevel)}; evidence ${severity.evidenceCaptureIds.join(', ')}; reviewed by ${severity.reviewerProfileId} at ${_time(severity.reviewedAt)}',
              'Reason: ${severity.reason}',
              if (severity.uncertainty != null)
                'Uncertainty: ${severity.uncertainty}',
              if (severity.followUpNeed != null)
                'Follow-up need: ${severity.followUpNeed}',
              if (severity.followUpOverrideReason != null)
                'Follow-up override: ${severity.followUpOverrideReason}',
              if (severity.limitation != null)
                'Limitation: ${severity.limitation}',
              if (severity.automationLimitation != null)
                'Automation limitation: ${severity.automationLimitation}',
              if (severity.originalSuggestion != null)
                'Original suggestion: ${_level(severity.originalSuggestion!)}; source ${severity.automationSourceVersion}; evidence ${severity.suggestionEvidenceCaptureIds.join(', ')}${severity.suggestionIsSynthetic ? '; synthetic workflow only' : ''}',
            ],
          ],
  );

  String _price(RepairOperation operation) {
    if (!operation.hasPricing) return 'Pricing unavailable';
    return '${operation.currency} ${_money(operation.minimumCents!)} - ${_money(operation.maximumCents!)} (${operation.pricingSourceVersion})';
  }

  String _money(int cents) => (cents / 100).toStringAsFixed(2);

  String _level(SeverityLevel level) => switch (level) {
    SeverityLevel.minor => 'Minor',
    SeverityLevel.moderate => 'Moderate',
    SeverityLevel.severe => 'Severe',
    SeverityLevel.undetermined => 'Undetermined',
  };

  String _correctionFindingIdentity(DamageFinding finding) =>
      '${finding.id} (${finding.vehicleComponentId?.wireValue ?? 'unassigned'})';

  String _time(DateTime value) => value.toUtc().toIso8601String();
}

class AssessmentPdfReportRenderer {
  const AssessmentPdfReportRenderer();

  Future<AssessmentReportArtifact> render(AssessmentReportDocument document) =>
      compute(
        _renderPdfReport,
        _ReportRenderRequest.fromDocument(document),
        debugLabel: 'assessment-pdf-report',
      );
}

Future<AssessmentReportArtifact> _renderPdfReport(
  _ReportRenderRequest document,
) async {
  final photos = <String, Uint8List>{};
  for (final capture in document.captures) {
    final photo = _readReducedPhoto(capture, maxDimension: 1200);
    if (photo != null) {
      photos[capture.id] = Uint8List.fromList(img.encodeJpg(photo));
    }
  }
  final pdf = pw.Document(
    title: '${document.title} - Revision ${document.revisionNumber}',
    author: 'AutoDentifyr',
    subject: 'Immutable Preliminary Damage Assessment revision',
  );
  pdf.addPage(
    pw.MultiPage(
      margin: const pw.EdgeInsets.all(36),
      header: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(width: 0.5)),
        ),
        child: pw.Text(
          document.title,
          style: const pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Page ${context.pageNumber} of ${context.pagesCount}'),
      ),
      build: (context) => [
        for (final section in document.sections) ...[
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 14),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  section.heading,
                  style: const pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                for (final line in section.lines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3),
                    child: pw.Text(
                      line,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
              ],
            ),
          ),
          if (section.heading == 'Photos')
            for (final capture in document.captures)
              if (photos[capture.id] case final bytes?)
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 8, bottom: 8),
                  child: pw.Image(
                    pw.MemoryImage(bytes),
                    height: 180,
                    fit: pw.BoxFit.contain,
                  ),
                )
              else
                pw.Text('Photo ${capture.id} unavailable on this device.'),
        ],
      ],
    ),
  );
  return AssessmentReportArtifact(
    revisionId: document.revisionId,
    canonicalText: document.canonicalText,
    mimeType: 'application/pdf',
    bytes: await pdf.save(),
  );
}

class AssessmentSharedImageReportRenderer {
  const AssessmentSharedImageReportRenderer();

  Future<AssessmentReportArtifact> render(AssessmentReportDocument document) =>
      compute(
        _renderSharedImageReport,
        _ReportRenderRequest.fromDocument(document),
        debugLabel: 'assessment-shared-image-report',
      );
}

AssessmentReportArtifact _renderSharedImageReport(
  _ReportRenderRequest document,
) {
  final displayLines = <_ImageLine>[
    _ImageLine(document.title, heading: true),
    for (final section in document.sections) ...[
      const _ImageLine(''),
      _ImageLine(section.heading, heading: true),
      for (final line in section.lines)
        for (final wrapped in _wrap(line, 92)) _ImageLine(wrapped),
    ],
  ];
  final photos = <(_ReportPhoto, img.Image?)>[];
  for (final capture in document.captures) {
    final photo = _readReducedPhoto(capture, maxDimension: 320);
    photos.add((capture, photo));
  }
  final photoHeight = ((photos.length + 2) ~/ 3) * 340;
  final image = img.Image(
    width: 1200,
    height: 64 + displayLines.length * 30 + photoHeight,
  );
  img.fill(image, color: img.ColorRgb8(248, 250, 252));
  var y = 30;
  for (final line in displayLines) {
    img.drawString(
      image,
      line.text,
      font: line.heading ? img.arial24 : img.arial14,
      x: 36,
      y: y,
      color: line.text == 'VOIDED'
          ? img.ColorRgb8(185, 28, 28)
          : img.ColorRgb8(13, 38, 61),
    );
    y += 30;
    if (line.heading && line.text == 'Photos') {
      for (final (index, slot) in photos.indexed) {
        final (capture, photo) = slot;
        final x = 36 + (index % 3) * 380;
        final top = y + (index ~/ 3) * 340;
        img.drawString(
          image,
          'Photo ${capture.id}',
          font: img.arial14,
          x: x,
          y: top,
        );
        if (photo != null) {
          img.compositeImage(image, photo, dstX: x, dstY: top + 24);
        } else {
          img.drawString(
            image,
            'Image unavailable on this device',
            font: img.arial14,
            x: x,
            y: top + 32,
          );
        }
      }
      y += photoHeight;
    }
  }
  return AssessmentReportArtifact(
    revisionId: document.revisionId,
    canonicalText: document.canonicalText,
    mimeType: 'image/png',
    bytes: Uint8List.fromList(img.encodePng(image)),
  );
}

List<String> _wrap(String value, int width) {
  if (value.length <= width) return [value];
  final output = <String>[];
  var current = '';
  for (final word in value.split(' ')) {
    if (current.isEmpty) {
      current = word;
    } else if (current.length + word.length + 1 <= width) {
      current = '$current $word';
    } else {
      output.add(current);
      current = word;
    }
  }
  if (current.isNotEmpty) output.add(current);
  return output;
}

img.Image? _readReducedPhoto(
  _ReportPhoto capture, {
  required int maxDimension,
}) {
  try {
    final file = File(capture.localPath);
    if (!file.existsSync()) return null;
    final decoded = img.decodeImage(file.readAsBytesSync());
    if (decoded == null) return null;
    final scale =
        maxDimension /
        (decoded.width > decoded.height ? decoded.width : decoded.height);
    if (scale >= 1) return decoded;
    return img.copyResize(
      decoded,
      width: (decoded.width * scale).round(),
      height: (decoded.height * scale).round(),
    );
  } catch (_) {
    return null;
  }
}

class _ImageLine {
  const _ImageLine(this.text, {this.heading = false});

  final String text;
  final bool heading;
}

// Only immutable report text and photo paths cross the isolate boundary. No UI,
// repository, plugin, open file, or decoded image objects enter the worker.
typedef _ReportPhoto = ({String id, String localPath});
typedef _ReportSection = ({String heading, List<String> lines});

class _ReportRenderRequest {
  _ReportRenderRequest.fromDocument(AssessmentReportDocument document)
    : revisionId = document.revisionId,
      revisionNumber = document.revisionNumber,
      title = document.title,
      canonicalText = document.canonicalText,
      captures = [
        for (final capture in document.captures)
          (id: capture.id, localPath: capture.localPath),
      ],
      sections = [
        for (final section in document.sections)
          (heading: section.heading, lines: List<String>.of(section.lines)),
      ];

  final String revisionId;
  final int revisionNumber;
  final String title;
  final String canonicalText;
  final List<_ReportPhoto> captures;
  final List<_ReportSection> sections;
}
