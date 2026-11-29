import 'package:lucerna/interfaces/book_file_picker.dart';
import 'package:lucerna/models/picked_file.dart';

class FakeBookFilePicker implements BookFilePicker {
  FakeBookFilePicker(this.fileToPick);

  PickedFile? fileToPick;
  List<String>? lastAllowedExtensions;

  @override
  Future<PickedFile?> pickBook(List<String> allowedExtensions) async {
    lastAllowedExtensions = allowedExtensions;
    return fileToPick;
  }
}
