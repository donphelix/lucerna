import 'package:lucerna/features/library/domain/models/picked_file.dart';

abstract interface class BookFilePicker {
  Future<PickedFile?> pickBook(List<String> allowedExtensions);
}
