import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../data/image_services.dart';

class HomeLogic {
  final ImagePicker _picker = ImagePicker();

  Future<Uint8List?> pickImage() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 4000,
      maxHeight: 4000,
      imageQuality: 90,
    );
    if (picked == null) return null;
    return await picked.readAsBytes();
  }

  Future<void> saveImageToGallery(Uint8List bytes) async {
    await ImageServices.saveToGallery(bytes);
  }
}

