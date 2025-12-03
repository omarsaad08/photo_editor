import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'auth_service.dart';

Dio dio = Dio();
String baseUrl = "https://subordinative-connately-elianna.ngrok-free.dev";

class ImageServices {
  // Map filter names to backend filter IDs
  static String _getFilterId(String filterName) {
    final filterMap = {
      'Grayscale': 'grayscale',
      'Negative': 'negative',
      'Brightness': 'brightness',
      'Contrast': 'contrast',
      'Brightness/Contrast': 'brightness',
      'Histogram Equalization': 'histogram_equalization',
      'Mean Blur': 'mean_blur',
      'Gaussian Blur': 'gaussian_blur',
      'Sharpen': 'sharpen',
      'Sobel Edge Detection': 'sobel',
      'Sketch Effect': 'sketch',
      'Erosion': 'erosion',
      'Dilation': 'dilation',
    };
    return filterMap[filterName] ?? filterName.toLowerCase();
  }

  static Future<Uint8List?> processImage({
    required Uint8List imageBytes,
    required String filter,
    Map<String, dynamic>? options,
  }) async {
    try {
      // Convert image to base64
      String base64Image = base64Encode(imageBytes);

      // Build request body
      final data = {
        "filterId": _getFilterId(filter),
        "imageBase64": base64Image,
        "parameters": options ?? {}
      };

      // Get auth headers
      final authService = AuthService();
      final headers = authService.getAuthHeaders();

      final response = await dio.post(
        "${baseUrl}/api/images/apply-filter",
        data: data,
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        // Extract base64 string from backend response
        String base64Result = response.data["processedImageBase64"];
        return base64Decode(base64Result);
      } else {
        print("Error: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Exception: $e");
      return null;
    }
  }

  static Future<void> saveToGallery(Uint8List bytes) async {
    try {
      // Request permission first
      if (!await Gal.hasAccess()) {
        await Gal.requestAccess();
      }
      
      // Save the image
      await Gal.putImageBytes(
        bytes,
        name: "processed_image_${DateTime.now().millisecondsSinceEpoch}",
      );
      
      print('Image saved successfully to gallery');
    } catch (e) {
      print('Error saving image: $e');
      rethrow;
    }
  }

}
