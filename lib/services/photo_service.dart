import 'dart:convert';

import 'package:image_picker/image_picker.dart';

// Lets the user choose a profile photo from the phone's gallery.
// The photo is made small and returned as text (a data: URI), so it can
// be saved in the photoUrl field of users/{uid} without Firebase Storage.
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  // Firestore documents can't be larger than 1 MB
  static const maxLength = 500 * 1024;

  // Returns null if the user closes the gallery without choosing
  Future<String?> pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 75,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final type = file.mimeType ?? 'image/jpeg';
    final photo = 'data:$type;base64,${base64Encode(bytes)}';
    if (photo.length > maxLength) throw const PhotoTooLargeException();
    return photo;
  }
}

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}
