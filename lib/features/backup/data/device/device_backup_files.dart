import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'package:lucerna/features/backup/domain/interfaces/backup_files.dart';

class DeviceBackupFiles implements BackupFiles {
  const DeviceBackupFiles();

  static const _zipMimeType = 'application/zip';
  static const _zipExtension = 'zip';

  @override
  Future<bool> save(String fileName, Uint8List backup) async {
    final Uri? savedFile = await FilePicker.saveFile(
      fileName: fileName,
      bytes: backup,
      mimeType: _zipMimeType,
    );

    return savedFile != null;
  }

  @override
  Future<Stream<List<int>>?> pick() async {
    final PlatformFile? pickedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [_zipExtension],
    );

    return pickedFile?.readAsByteStream();
  }
}
