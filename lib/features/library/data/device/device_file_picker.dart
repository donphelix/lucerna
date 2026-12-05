import 'package:file_picker/file_picker.dart';

import 'package:lucerna/features/library/domain/interfaces/book_file_picker.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';

class DeviceFilePicker implements BookFilePicker {
  const DeviceFilePicker();

  @override
  Future<PickedFile?> pickBook(List<String> allowedExtensions) async {
    final selectedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (selectedFile == null) {
      return null;
    }
    return PickedFile(
      name: selectedFile.name,
      bytes: await selectedFile.readAsBytes(),
    );
  }
}
