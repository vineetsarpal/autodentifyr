import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:autodentifyr/services/model_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ModelManager.extractModelZip', () {
    late Directory target;
    final manager = ModelManager();

    setUp(() async {
      final temp = await Directory.systemTemp.createTemp('model_zip_');
      addTearDown(() => temp.delete(recursive: true));
      target = Directory('${temp.path}/best.mlpackage');
    });

    const payload = 'test model payload';
    List<int> modelZip() {
      final archive = Archive()
        ..addFile(ArchiveFile.string('best.mlpackage/Manifest.json', '{}'))
        ..addFile(
          ArchiveFile.string('best.mlpackage/Data/model.bin', payload)
            ..compression = CompressionType.none,
        );
      return ZipEncoder().encodeBytes(archive);
    }

    test('strips the mlpackage prefix and preserves nested files', () async {
      expect(await manager.extractModelZip(modelZip(), target), target.path);
      expect(await File('${target.path}/Manifest.json').readAsString(), '{}');
      expect(
        await File('${target.path}/Data/model.bin').readAsString(),
        payload,
      );
    });

    Future<void> expectRejected(List<int> bytes) async {
      final result = await manager.extractModelZip(bytes, target);
      expect(result, isNull);
      expect(await target.exists(), isFalse);
    }

    test('rejects a truncated ZIP', () async {
      final bytes = modelZip();
      await expectRejected(bytes.sublist(0, bytes.length ~/ 2));
    });

    test('removes the partial model when a later entry fails CRC', () async {
      final bytes = modelZip();
      // Flip a stored payload byte without damaging the ZIP structure.
      final offset = latin1.decode(bytes).indexOf(payload);
      expect(offset, isNonNegative);
      bytes[offset] ^= 1;
      await expectRejected(bytes);
    });

    test('rejects a package with no usable files', () async {
      final archive = Archive()
        ..addFile(ArchiveFile.directory('best.mlpackage/'))
        ..addFile(ArchiveFile.bytes('best.mlpackage/empty', []));
      await expectRejected(ZipEncoder().encodeBytes(archive));
    });
  });
}
