import 'package:dio/dio.dart';
import 'auth_service.dart';

const String baseUrl = "https://subordinative-connately-elianna.ngrok-free.dev";

class EditedImage {
  final String id;
  final String imageBase64;
  final String filterId;
  final String filterName;
  final Map<String, dynamic> parameters;
  final String createdAt;
  final int imageWidth;
  final int imageHeight;

  EditedImage({
    required this.id,
    required this.imageBase64,
    required this.filterId,
    required this.filterName,
    required this.parameters,
    required this.createdAt,
    required this.imageWidth,
    required this.imageHeight,
  });

  factory EditedImage.fromJson(Map<String, dynamic> json) {
    print("🔄 [EditedImage.fromJson] Parsing: $json");
    print("🔄 [EditedImage.fromJson] Available keys: ${json.keys.toList()}");
    
    final processedImageBase64 = json['processedImageBase64'] as String?;
    
    final editedImage = EditedImage(
      id: json['id'] ?? '',
      imageBase64: processedImageBase64 ?? '',
      filterId: json['filterId'] ?? '',
      filterName: json['filterName'] ?? json['filterId'] ?? '',
      parameters: json['parameters'] ?? {},
      createdAt: json['createdAt'] ?? '',
      imageWidth: json['imageWidth'] ?? 0,
      imageHeight: json['imageHeight'] ?? 0,
    );
    
    print("✅ [EditedImage.fromJson] Created EditedImage - id: ${editedImage.id}, filterId: ${editedImage.filterId}, createdAt: ${editedImage.createdAt}");
    print("✅ [EditedImage.fromJson] Image base64 length: ${editedImage.imageBase64.length}");
    
    return editedImage;
  }
}

class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  final Dio _dio = Dio();
  final AuthService _authService = AuthService();

  HistoryService._internal();

  factory HistoryService() {
    return _instance;
  }

  // Get user's image editing history
  Future<List<EditedImage>> getHistory() async {
    try {
      final userId = _authService.userId;
      print("🔍 [HistoryService] Getting history for userId: $userId");
      
      if (userId == null) {
        print("❌ [HistoryService] User ID not found");
        return [];
      }

      final headers = _authService.getAuthHeaders();
      print("🔍 [HistoryService] Auth headers: $headers");
      
      print("🔍 [HistoryService] Making request to: $baseUrl/api/history?userId=$userId");
      final response = await _dio.get(
        "$baseUrl/api/history",
        queryParameters: {"userId": userId},
        options: Options(headers: headers),
      );

      print("✅ [HistoryService] Response status: ${response.statusCode}");
      print("📦 [HistoryService] Full response data: ${response.data}");
      print("📦 [HistoryService] Response type: ${response.data.runtimeType}");

      if (response.statusCode == 200) {
        final data = response.data;
        print("✅ [HistoryService] Data is Map: ${data is Map}");
        print("✅ [HistoryService] Data is List: ${data is List}");
        
        List<dynamic> historyList = [];
        
        // Handle response as direct array
        if (data is List) {
          historyList = data;
          print("✅ [HistoryService] Response is direct array with ${historyList.length} items");
        }
        // Handle response wrapped in object with 'history' key
        else if (data is Map && data['history'] != null) {
          historyList = data['history'] as List<dynamic>;
          print("✅ [HistoryService] Response has history key with ${historyList.length} items");
        }
        
        if (historyList.isNotEmpty) {
          print("✅ [HistoryService] Parsed ${historyList.length} images");
          
          for (int i = 0; i < historyList.length; i++) {
            print("📸 [HistoryService] Image $i: ${historyList[i]}");
          }
          
          final result = historyList
              .map((item) {
                print("🔄 [HistoryService] Converting item: $item");
                return EditedImage.fromJson(item as Map<String, dynamic>);
              })
              .toList();
          
          print("✅ [HistoryService] Successfully converted ${result.length} images");
          return result;
        } else {
          print("❌ [HistoryService] No images found in response");
          return [];
        }
      } else {
        print("❌ [HistoryService] Unexpected status code: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      print("❌ [HistoryService] Get History Error: $e");
      print("❌ [HistoryService] Stack trace: ${StackTrace.current}");
      return [];
    }
  }
}
