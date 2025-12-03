# Photo Editor App - Complete Documentation

## Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Authentication Flow](#authentication-flow)
4. [Application Structure](#application-structure)
5. [Feature Details](#feature-details)
6. [Technical Stack](#technical-stack)
7. [API Integration](#api-integration)
8. [Data Flow](#data-flow)

---

## Overview

The Photo Editor App is a Flutter-based mobile application that allows users to:
- Upload and edit images with various filters and effects
- Apply real-time transformations (crop, rotate, adjust brightness/contrast)
- Compare before/after versions of edited images with an interactive slider
- Save edited images to device gallery
- Access history of all edited images
- Manage user profile and authentication

**Target Platforms:** iOS, Android, Web, Linux, macOS, Windows

---

## Architecture

### Design Pattern: MVC + Service Layer

The application follows a layered architecture:

```
┌─────────────────────────────────────────┐
│         Presentation Layer              │
│    (Screens, Widgets, UI Components)    │
├─────────────────────────────────────────┤
│           Logic Layer                   │
│   (Business Logic, State Management)    │
├─────────────────────────────────────────┤
│            Data Layer                   │
│  (Services, API Calls, Local Storage)   │
├─────────────────────────────────────────┤
│          External Services              │
│  (Backend API, Device Services)         │
└─────────────────────────────────────────┘
```

### Project Structure

```
lib/
├── main.dart                 # Entry point, router configuration
├── appRouter.dart            # Named route definitions
├── data/
│   ├── auth_service.dart     # Authentication & token management
│   ├── image_services.dart   # Image filtering & processing
│   └── history_service.dart  # User history & API integration
├── logic/
│   └── home_logic.dart       # Business logic for home screen
├── presentation/
│   ├── home.dart             # Main editor screen
│   ├── crop_screen.dart      # Image cropping interface
│   ├── rotate_screen.dart    # Image rotation interface
│   ├── history_screen.dart   # Image history gallery
│   ├── profile_screen.dart   # User profile management
│   ├── signup_screen.dart    # Registration screen
│   └── signin_screen.dart    # Login screen
└── assets/
    └── quicksand.ttf         # Custom font
```

---

## Authentication Flow

### Overview
The app uses JWT (JSON Web Token) based authentication with secure token storage.

### Flow Diagram

```
User Launch
    ↓
Check Token in SecureStorage
    ├─→ Token Exists & Valid → Home Screen
    └─→ No Token → Auth Screen
         ↓
    Sign Up / Sign In
         ↓
    Backend Validation
         ↓
    Receive JWT Token + User ID
         ↓
    Store in SecureStorage
         ↓
    Navigate to Home Screen
```

### Implementation Details

**File:** `lib/data/auth_service.dart`

```dart
class AuthService {
  static final AuthService _instance = AuthService._internal();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  
  // Singleton pattern for app-wide access
  factory AuthService() => _instance;
  
  // Secure storage keys
  static const String _tokenKey = "auth_token";
  static const String _userIdKey = "user_id";
}
```

### Key Methods

**1. Sign Up**
```
POST /api/auth/signup
Body: { email, password, name }
Response: { success, token, userId }
```

**2. Sign In**
```
POST /api/auth/signin
Body: { email, password }
Response: { success, token, userId }
```

**3. Token Storage**
- Tokens stored in `FlutterSecureStorage` (encrypted)
- Accessed via singleton pattern
- Auto-injected into all API requests

**4. Sign Out**
- Clears secure storage
- Removes all cached data
- Navigates to authentication screen

### Password Change
```
PUT /api/auth/change-password
Headers: { Authorization: Bearer {token} }
Body: { currentPassword, newPassword }
```

---

## Application Structure

### Core Screens

#### 1. **Authentication Screens**
- **SignIn Screen**: Email/password login
- **SignUp Screen**: New user registration
- Both include form validation and error handling
- Post-authentication: tokens stored securely

#### 2. **Home Screen** (`lib/presentation/home.dart`)
The main editor interface with:

**Header Section** (Horizontally Scrollable)
- **Pick Image**: Launch device image picker
- **Compare Toggle**: Enable/disable before-after slider (visible when image loaded)
- **Save Button**: Save edited image to gallery (visible when image loaded, gradient styling)
- **History**: Navigate to image history screen
- **Profile**: Access user profile
- **SignOut**: Logout and return to auth

**Image Preview Area**
- Displays either full edited image OR before/after comparison slider
- Comparison slider: Draggable handle showing before/after versions side-by-side

**Filter Categories Section** (Scrollable)
- **Edit Category**: Crop, Rotate
- **Basic Filters**: Grayscale, Negative, Brightness, Contrast, Histogram Equalization

**Design System**
- Dark gradient background: `#0A0E27` → `#2D1B4E`
- Accent colors: `#6366F1` (indigo), `#8B5CF6` (violet)
- Icon size: 18px with 10px border radius
- Responsive layout with horizontal scrolling for overflow

#### 3. **Crop Screen** (`lib/presentation/crop_screen.dart`)
- Full-screen image cropping interface
- Uses `crop_your_image` package
- Returns cropped image to home screen
- Maintains aspect ratio and zoom controls

#### 4. **Rotate Screen** (`lib/presentation/rotate_screen.dart`)
- Image rotation interface
- Supports rotation in increments
- Real-time preview
- Returns rotated image to home screen

#### 5. **History Screen** (`lib/presentation/history_screen.dart`)
- 2-column grid gallery of all edited images
- Image cards with filter metadata
- Tap to view details in modal
- **Save to Gallery** button for each image
- Displays: Filter name, creation date, dimensions, parameters

**Data Handling**
```dart
class EditedImage {
  final String id;                      // Unique identifier
  final String imageBase64;             // Processed image data
  final String filterId;                // Applied filter ID
  final String filterName;              // Human-readable filter name
  final Map<String, dynamic> parameters; // Filter parameters
  final String createdAt;               // ISO timestamp
  final int imageWidth;                 // Image dimensions
  final int imageHeight;
}
```

#### 6. **Profile Screen**
- Display user information
- Edit mode for profile updates
- Password change functionality
- User details: email, name, created date

---

## Feature Details

### 1. Image Filtering

**File:** `lib/data/image_services.dart`

#### Supported Filters

**Basic Filters**
- **Grayscale**: Convert to black & white
- **Negative**: Invert colors
- **Brightness**: Adjust brightness level (parameter: 0.5-2.0)
- **Contrast**: Adjust contrast level (parameter: 0.5-3.0)
- **Histogram Equalization**: Enhance contrast automatically

**Edit Filters**
- **Crop**: Custom aspect ratio cropping
- **Rotate**: 90° rotation options

#### API Integration

```
POST /api/filters/apply
Headers: {
  Authorization: Bearer {token},
  Content-Type: application/json
}
Body: {
  filterId: "grayscale" | "negative" | "brightness" | etc,
  imageBase64: "base64_encoded_image",
  parameters: { /* filter-specific params */ }
}
Response: {
  success: boolean,
  processedImageBase64: "base64_encoded_result"
}
```

#### Image Transport
- Images converted to base64 before transmission
- Reduces request size vs. file upload
- Works across all platforms

### 2. Before/After Comparison

**Location:** Home screen image preview

**Features**
- **Slider Mode Toggle**: Purple-highlighted button when active
- **Draggable Handle**: 60x60px circular button with compare icon
- **Visual Feedback**:
  - 4px glowing divider line
  - 15px blur effect
  - "BEFORE" / "AFTER" labels
  - Centered hint text at 50% position

**Implementation**
```dart
// Slider position: 0.0 (left/before) to 1.0 (right/after)
_comparisonSliderPosition = 0.5; // Start at center

// GestureDetector for drag handling
GestureDetector(
  onHorizontalDragUpdate: (details) {
    // Update position based on drag delta
    _comparisonSliderPosition += delta / width;
  },
)

// Stack with overlaid images
Stack(
  children: [
    Image(processedImage),      // Base layer
    ClipRect(
      child: Image(originalImage), // Overlay with clipping
    ),
  ],
)
```

### 3. Image History

**File:** `lib/data/history_service.dart`

#### API Endpoint
```
GET /api/history?userId={userId}
Headers: { Authorization: Bearer {token} }

Response: [
  {
    id: "uuid",
    userId: "uuid",
    filterId: "grayscale",
    filterName: "Grayscale",
    category: "basic",
    parameters: {},
    processingTimeMs: 160,
    imageWidth: 540,
    imageHeight: 1170,
    imageSizeBytes: 55280,
    createdAt: "2025-12-02T20:24:53.224807",
    processedImageBase64: "iVBORw0KGgoAAAANS..."
  },
  ...
]
```

#### Response Handling
- Supports both direct array responses and wrapped responses
- Parses `processedImageBase64` field for display
- Filters by userId for personalization

#### History Service Methods
```dart
Future<List<EditedImage>> getHistory()
  // Fetches all edited images for current user
  // Includes extensive debugging output
  // Handles multiple response formats
```

### 4. Image Saving to Gallery

**File:** `lib/presentation/history_screen.dart`

**Package:** `gal` (image gallery saver)

#### Save Flow
```
1. User taps "Save to Gallery" in history modal
   ↓
2. Decode base64 to bytes
   ↓
3. Use gal.putImageBytes() to save
   ↓
4. Show success/error snackbar
   ↓
5. Auto-close modal on success
```

**Code**
```dart
Future<void> _saveImageToGallery(EditedImage image) async {
  final bytes = base64Decode(image.imageBase64);
  await Gal.putImageBytes(
    bytes,
    name: '${image.filterName}_${timestamp}',
  );
}
```

---

## Technical Stack

### Framework & Language
- **Framework**: Flutter 3.10+
- **Language**: Dart
- **UI Framework**: Material Design 3

### Key Dependencies

| Package | Purpose | Version |
|---------|---------|---------|
| `flutter` | Core framework | SDK 3.10+ |
| `dio` | HTTP client | 5.9.0 |
| `flutter_secure_storage` | Encrypted token storage | 9.2.4 |
| `image_picker` | Device image selection | 1.2.1 |
| `crop_your_image` | Image cropping UI | 2.0.0 |
| `image` | Image manipulation | 4.5.4 |
| `gal` | Gallery save functionality | 2.0.1 |

### Design System

**Colors**
```dart
// Primary gradient
const Color primaryStart = Color(0xFF0A0E27);   // Dark navy
const Color primaryMid = Color(0xFF1A1F3A);    // Darker navy
const Color primaryEnd = Color(0xFF2D1B4E);    // Deep purple

// Accents
const Color accentIndigo = Color(0xFF6366F1);  // Primary action
const Color accentViolet = Color(0xFF8B5CF6);  // Secondary action
```

**Typography**
- **Font Family**: Quicksand (custom)
- **Headings**: 24px, bold, white
- **Body**: 14-16px, semi-bold
- **Secondary**: 12-14px, regular

**Spacing System**
- Button padding: 12px (standard), 16px (large)
- Icon size: 18px
- Card border radius: 10-12px
- Modal corner radius: 20px

---

## API Integration

### Base URL
```
https://subordinative-connately-elianna.ngrok-free.dev
```

### Request/Response Format

**Standard Request**
```json
{
  "headers": {
    "Authorization": "Bearer {jwt_token}",
    "Content-Type": "application/json"
  },
  "body": { /* payload */ }
}
```

**Standard Response**
```json
{
  "success": true,
  "data": { /* response data */ },
  "message": "Operation successful"
}
```

### Error Handling

All API calls wrapped in try-catch:
```dart
try {
  final response = await _dio.get(...);
  if (response.statusCode == 200) {
    // Process response
  }
} catch (e) {
  print("❌ Error: $e");
  // Show error UI / retry logic
}
```

### Request Interceptors

**Dio Configuration**
```dart
final Dio _dio = Dio(
  BaseOptions(
    connectTimeout: Duration(seconds: 30),
    receiveTimeout: Duration(seconds: 30),
  ),
);
```

### Auth Headers

**Automatic Injection**
```dart
Map<String, dynamic> getAuthHeaders() {
  return {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };
}
// Applied to all protected endpoints
```

---

## Data Flow

### Image Editing Flow

```
User Picks Image
    ↓
Load to Home Screen (_imageBytes)
    ↓
User Selects Filter
    ↓
Encode Image to Base64
    ↓
POST /api/filters/apply
    ├─ Send: base64 image + filter ID
    └─ Response: processed base64
    ↓
Decode Response Base64
    ↓
Display in Preview (_imageBytes = processed)
    ↓
Store Original (_originalImageBytes)
    ↓
Enable Comparison Slider Toggle
```

### Save Image Flow

```
User Taps "Save" Button
    ↓
Check if Image Loaded
    ↓
POST /api/images/save
    ├─ Headers: { Authorization: Bearer token }
    └─ Body: { imageBase64, filterId, parameters }
    ↓
Backend: Process & Store Image
    ↓
Backend: Add to User History
    ↓
Response: { success: true, id: imageId }
    ↓
Show Success Message
    ↓
Updated History on Next Load
```

### History Retrieval Flow

```
History Screen Loaded
    ↓
FutureBuilder triggers getHistory()
    ↓
GET /api/history?userId={userId}
    ├─ Headers: { Authorization: Bearer token }
    └─ Response: [ EditedImage[], ... ]
    ↓
Parse Response (Handle Multiple Formats)
    ├─ Direct array
    └─ Wrapped in {history: [...]}
    ↓
Decode processedImageBase64 for Each Item
    ↓
Build GridView (2 columns)
    ↓
Display Image Cards
```

### Save to Gallery Flow (History)

```
User Taps Image Card
    ↓
Show Modal Details
    ↓
User Taps "Save to Gallery"
    ↓
Decode base64ImageBase64 to Bytes
    ↓
Gal.putImageBytes()
    ↓
Request Device Gallery Permission
    ↓
Save Image to Device
    ↓
Show Success/Error Snackbar
```

---

## State Management

### Local State (StatefulWidget)

**Home Screen State Variables**
```dart
class _HomeScreenState extends State<HomeScreen> {
  // Image data
  Uint8List? _imageBytes;              // Current processed image
  Uint8List? _originalImageBytes;      // Original before processing
  
  // Comparison slider
  double _comparisonSliderPosition = 0.5;
  bool _showComparisonSlider = false;
  
  // UI state
  bool _isProcessing = false;
  String? _selectedFilterCategory;
}
```

### Service Singletons

**Pattern**
```dart
class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  
  factory HistoryService() => _instance;
  HistoryService._internal();
}

// App-wide access
final historyService = HistoryService();
```

**Benefits**
- Single instance across app
- Shared state & cached data
- Efficient resource usage

---

## Error Handling

### Network Errors
```dart
catch (DioException e) {
  if (e.type == DioExceptionType.connectionTimeout) {
    showError("Connection timeout");
  } else if (e.type == DioExceptionType.unknown) {
    showError("Network error");
  }
}
```

### Validation Errors
- Email format validation on signup/signin
- Password strength requirements
- Image format checking

### User Feedback
- **SnackBars**: Temporary messages for actions
- **Dialogs**: Important errors requiring acknowledgment
- **Loading Indicators**: Show during async operations

---

## Security Considerations

### Token Security
- Tokens stored in encrypted `FlutterSecureStorage`
- Never stored in plain SharedPreferences
- Auto-cleared on logout
- Injected via Authorization header

### Base64 Encoding
- Images transported as base64 (reduces size)
- Allows safe JSON transmission
- No file upload vulnerabilities

### HTTPS Only
- All API calls over HTTPS
- ngrok URL ensures secure tunnel

### Input Validation
- Email validation (regex pattern)
- Password requirements enforced
- Image format verification

---

## Performance Optimizations

### Image Handling
- Base64 encoding reduces network payload
- Lazy loading in history grid
- Memory-efficient byte handling

### UI Responsiveness
- Async/await for API calls
- FutureBuilder for loading states
- Main thread not blocked during processing

### Caching
- Services use singleton pattern
- Auth tokens cached in secure storage
- History cached until refresh

---

## Testing & Debugging

### Debug Logging
Extensive console output throughout:
```dart
print("🔍 [HistoryService] Fetching history");
print("✅ [HistoryService] Response received");
print("❌ [HistoryService] Error occurred");
```

### Console Markers
- 🔍 Info/debug
- ✅ Success
- ❌ Error
- 📦 Data
- 🔄 Processing

---

## Future Enhancements

### Potential Features
1. **Advanced Filters**: More sophisticated effects (blur, sepia, etc.)
2. **Batch Processing**: Apply filters to multiple images
3. **Filter Presets**: Save and apply custom filter combinations
4. **Cloud Sync**: Backup history across devices
5. **Sharing**: Direct share to social media
6. **Real-time Collaboration**: Share edits with others
7. **Undo/Redo**: Full edit history with state management
8. **ML Features**: Auto-enhance, object detection

### Backend Improvements
1. Image compression on backend
2. Async job queue for heavy processing
3. CDN for faster image delivery
4. Version control for images
5. Metadata extraction & EXIF preservation

---

## Deployment

### Build Commands

**iOS**
```bash
flutter build ios --release
```

**Android**
```bash
flutter build apk --release
flutter build appbundle --release
```

**Web**
```bash
flutter build web --release
```

### App Store Requirements
- iOS: Minimum version 12.0
- Android: Minimum SDK 21

### Configuration Files
- `pubspec.yaml`: Dependencies and metadata
- `android/app/build.gradle.kts`: Android configuration
- `ios/Runner.xcodeproj`: iOS project settings

---

## Conclusion

This Photo Editor App demonstrates a complete Flutter application with:
- ✅ Secure JWT authentication
- ✅ RESTful API integration
- ✅ Real-time image processing
- ✅ Interactive UI components
- ✅ Data persistence
- ✅ Multi-platform support
- ✅ Professional design system

The modular architecture allows for easy maintenance and feature expansion.
