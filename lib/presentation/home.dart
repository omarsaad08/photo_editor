import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../logic/home_logic.dart';
import '../data/auth_service.dart';
import 'crop_screen.dart';
import 'rotate_screen.dart';
import 'signin_screen.dart';
import 'history_screen.dart';
import '../data/image_services.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Uint8List? _imageBytes;
  Uint8List? _originalImageBytes; // Store original image for comparison
  double _comparisonSliderPosition = 0.5; // 0.0 to 1.0
  bool _showComparisonSlider = false; // Toggle slider mode
  final HomeLogic _logic = HomeLogic();
  String? _selectedCategory;

  // Filter categories
  final List<FilterCategory> _categories = [
    FilterCategory(
      name: 'Edit',
      icon: Icons.edit_outlined,
      color: const Color(0xFF6366F1),
      filters: [
        FilterOption(name: 'Crop', icon: Icons.crop),
        FilterOption(name: 'Rotate', icon: Icons.rotate_right),
      ],
    ),
    FilterCategory(
      name: 'Basic Filters',
      icon: Icons.filter_alt_outlined,
      color: const Color(0xFF8B5CF6),
      filters: [
        FilterOption(name: 'Grayscale', icon: Icons.filter_b_and_w),
        FilterOption(name: 'Negative', icon: Icons.invert_colors),
        FilterOption(name: 'Brightness', icon: Icons.brightness_7),
        FilterOption(name: 'Contrast', icon: Icons.contrast),
        FilterOption(name: 'Histogram Equalization', icon: Icons.equalizer),
      ],
    ),
    FilterCategory(
      name: 'Blur & Sharpen',
      icon: Icons.blur_on_outlined,
      color: const Color(0xFF6366F1),
      filters: [
        FilterOption(name: 'Mean Blur', icon: Icons.blur_on),
        FilterOption(name: 'Gaussian Blur', icon: Icons.blur_on),
        FilterOption(name: 'Sharpen', icon: Icons.blur_off),
      ],
    ),
    FilterCategory(
      name: 'Edge Detection',
      icon: Icons.analytics_outlined,
      color: const Color(0xFF8B5CF6),
      filters: [
        FilterOption(name: 'Sobel Edge Detection', icon: Icons.analytics),
        FilterOption(name: 'Sketch Effect', icon: Icons.draw),
      ],
    ),
    FilterCategory(
      name: 'Morphological',
      icon: Icons.layers_outlined,
      color: const Color(0xFF6366F1),
      filters: [
        FilterOption(name: 'Erosion', icon: Icons.layers),
        FilterOption(name: 'Dilation', icon: Icons.layers),
      ],
    ),
  ];

  Future<void> _pickImage() async {
    final bytes = await _logic.pickImage();
    if (bytes != null) {
      setState(() {
        _imageBytes = bytes;
        _originalImageBytes = bytes; // Save original
        _comparisonSliderPosition = 0.5; // Reset slider
      });
    }
  }

  Future<void> _saveImage() async {
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await _logic.saveImageToGallery(_imageBytes!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image saved to gallery!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleSignOut() async {
    final authService = AuthService();
    await authService.signOut();
    
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
      );
    }
  }

  void _openCategoryPanel(FilterCategory category) {
    setState(() {
      _selectedCategory = category.name;
    });
  }

  void _closeCategoryPanel() {
    setState(() {
      _selectedCategory = null;
    });
  }

  Future<void> _showSliderDialog(String filterType) async {
    double sliderValue = filterType == 'Brightness' ? 0.0 : 1.0;
    final double minValue = filterType == 'Brightness' ? -100.0 : 0.5;
    final double maxValue = filterType == 'Brightness' ? 100.0 : 3.0;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          title: Text(
            filterType,
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filterType == 'Brightness' 
                  ? '${sliderValue.toInt()}' 
                  : '${sliderValue.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 12,
                  ),
                ),
                child: Slider(
                  value: sliderValue,
                  min: minValue,
                  max: maxValue,
                  activeColor: const Color(0xFF6366F1),
                  inactiveColor: Colors.white.withOpacity(0.2),
                  onChanged: (newValue) {
                    setState(() => sliderValue = newValue);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                _applySliderFilter(filterType, sliderValue);
              },
              child: const Text('Apply', style: TextStyle(color: Color(0xFF6366F1))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applySliderFilter(String filterType, double value) async {
    // Show loading
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final Map<String, dynamic> parameters;

      if (filterType == 'Brightness') {
        parameters = {"brightness": value.toInt()};
      } else if (filterType == 'Contrast') {
        parameters = {"contrast": value};
      } else {
        parameters = {};
      }

      final processed = await ImageServices.processImage(
        imageBytes: _imageBytes!,
        filter: filterType,
        options: parameters,
      );

      if (mounted) Navigator.of(context).pop();

      if (processed != null && mounted) {
        setState(() {
          _originalImageBytes = _imageBytes; // Save current as original for next comparison
          _imageBytes = processed;
          _comparisonSliderPosition = 0.5; // Reset slider
        });
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to process image'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showKernelSizeDialog(String filterName) async {
    int kernelSize = 3;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          title: Text(
            '$filterName - Kernel Size',
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$kernelSize',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                ),
                child: Slider(
                  value: kernelSize.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 3,
                  activeColor: const Color(0xFF6366F1),
                  inactiveColor: Colors.white.withOpacity(0.2),
                  onChanged: (newValue) {
                    setState(() => kernelSize = newValue.toInt());
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyParameterFilter(filterName, {"kernelSize": kernelSize});
              },
              child: const Text('Apply', style: TextStyle(color: Color(0xFF6366F1))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSharpnessDialog() async {
    double strength = 1.0;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          title: const Text(
            'Sharpen - Strength',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${strength.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                ),
                child: Slider(
                  value: strength,
                  min: 0.5,
                  max: 2.0,
                  activeColor: const Color(0xFF6366F1),
                  inactiveColor: Colors.white.withOpacity(0.2),
                  onChanged: (newValue) {
                    setState(() => strength = newValue);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyParameterFilter('Sharpen', {"strength": strength});
              },
              child: const Text('Apply', style: TextStyle(color: Color(0xFF6366F1))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSketchThresholdDialog() async {
    int threshold = 128;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          title: const Text(
            'Sketch Effect - Threshold',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$threshold',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                ),
                child: Slider(
                  value: threshold.toDouble(),
                  min: 50,
                  max: 200,
                  activeColor: const Color(0xFF6366F1),
                  inactiveColor: Colors.white.withOpacity(0.2),
                  onChanged: (newValue) {
                    setState(() => threshold = newValue.toInt());
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyParameterFilter('Sketch Effect', {"threshold": threshold});
              },
              child: const Text('Apply', style: TextStyle(color: Color(0xFF6366F1))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMorphKernelDialog(String filterName) async {
    int kernelSize = 3;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          title: Text(
            '$filterName - Kernel Size',
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$kernelSize',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 8,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                ),
                child: Slider(
                  value: kernelSize.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 2,
                  activeColor: const Color(0xFF6366F1),
                  inactiveColor: Colors.white.withOpacity(0.2),
                  onChanged: (newValue) {
                    setState(() => kernelSize = newValue.toInt());
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyParameterFilter(filterName, {"kernelSize": kernelSize});
              },
              child: const Text('Apply', style: TextStyle(color: Color(0xFF6366F1))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applyParameterFilter(String filterName, Map<String, dynamic> parameters) async {
    // Show loading
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final processed = await ImageServices.processImage(
        imageBytes: _imageBytes!,
        filter: filterName,
        options: parameters,
      );

      if (mounted) Navigator.of(context).pop();

      if (processed != null && mounted) {
        setState(() {
          _originalImageBytes = _imageBytes;
          _imageBytes = processed;
          _comparisonSliderPosition = 0.5;
        });
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to process image'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleFilterOption(FilterOption filter) async {
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image first'),
          backgroundColor: Colors.red,
        ),
      );
      _closeCategoryPanel();
      return;
    }

    _closeCategoryPanel();

    Uint8List? result;

    if (filter.name == 'Crop') {
      result = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (context) => CropScreen(imageBytes: _imageBytes!),
        ),
      );
    } else if (filter.name == 'Rotate') {
      result = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (context) => RotateScreen(imageBytes: _imageBytes!),
        ),
      );
    } else if (filter.name == 'Brightness') {
      _showSliderDialog('Brightness');
      return;
    } else if (filter.name == 'Contrast') {
      _showSliderDialog('Contrast');
      return;
    } else if (filter.name == 'Mean Blur' || filter.name == 'Gaussian Blur') {
      _showKernelSizeDialog(filter.name);
      return;
    } else if (filter.name == 'Sharpen') {
      _showSharpnessDialog();
      return;
    } else if (filter.name == 'Sketch Effect') {
      _showSketchThresholdDialog();
      return;
    } else if (filter.name == 'Erosion' || filter.name == 'Dilation') {
      _showMorphKernelDialog(filter.name);
      return;
    }

    // For non-edit filters (basic filters), send the image to the backend
    // and replace the displayed image with the processed result.
    else {
      // Show a blocking loading dialog while processing
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        final processed = await ImageServices.processImage(
          imageBytes: _imageBytes!,
          filter: filter.name,
        );

        // remove loading
        if (mounted) Navigator.of(context).pop();

        if (processed != null) {
          result = processed;
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to process image'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) Navigator.of(context).pop();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error processing image: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    if (result != null) {
      setState(() {
        _originalImageBytes = _imageBytes; // Save current as original for next comparison
        _imageBytes = result;
        _comparisonSliderPosition = 0.5; // Reset slider
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0A0E27),
              const Color(0xFF1A1F3A),
              const Color(0xFF2D1B4E),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Main content
              Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: IconButton(
                                    iconSize: 18,
                                    onPressed: _pickImage,
                                    icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
                                    tooltip: 'Pick Image',
                                  ),
                                ),
                                if (_imageBytes != null) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: _showComparisonSlider
                                          ? const Color(0xFF6366F1)
                                          : Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: _showComparisonSlider
                                            ? const Color(0xFF6366F1)
                                            : Colors.white.withOpacity(0.2),
                                        width: 1,
                                      ),
                                    ),
                                    child: IconButton(
                                      iconSize: 18,
                                      onPressed: () {
                                        setState(() {
                                          _showComparisonSlider = !_showComparisonSlider;
                                          if (_showComparisonSlider) {
                                            _comparisonSliderPosition = 0.5;
                                          }
                                        });
                                      },
                                      icon: const Icon(Icons.compare, color: Colors.white),
                                      tooltip: 'Compare Mode',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          const Color(0xFF6366F1),
                                          const Color(0xFF8B5CF6),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF6366F1).withOpacity(0.4),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: IconButton(
                                      iconSize: 18,
                                      onPressed: _saveImage,
                                      icon: const Icon(Icons.save_outlined, color: Colors.white),
                                      tooltip: 'Save to Gallery',
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: IconButton(
                                    iconSize: 18,
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const HistoryScreen()),
                                      );
                                    },
                                    icon: const Icon(Icons.history_outlined, color: Colors.white),
                                    tooltip: 'History',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: IconButton(
                                    iconSize: 18,
                                    onPressed: _handleSignOut,
                                    icon: const Icon(Icons.logout_outlined, color: Colors.white),
                                    tooltip: 'Sign Out',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Image preview area with before/after comparison
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.4),
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (_imageBytes != null)
                                  if (_showComparisonSlider)
                                    // Before/After Comparison Slider Mode
                                    GestureDetector(
                                      onHorizontalDragUpdate: (details) {
                                        setState(() {
                                          _comparisonSliderPosition = (_comparisonSliderPosition + details.delta.dx / 300).clamp(0.0, 1.0);
                                        });
                                      },
                                      child: MouseRegion(
                                        cursor: SystemMouseCursors.resizeColumn,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            // Processed image (bottom - the "After")
                                            Image.memory(_imageBytes!, fit: BoxFit.cover),
                                            // Original image (top with clipping - the "Before")
                                            Align(
                                              alignment: Alignment.centerLeft,
                                              child: FractionallySizedBox(
                                                widthFactor: _comparisonSliderPosition,
                                                heightFactor: 1.0,
                                                child: ClipRect(
                                                  child: Image.memory(
                                                    _originalImageBytes ?? _imageBytes!,
                                                    fit: BoxFit.cover,
                                                    alignment: Alignment.centerLeft,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // Slider divider
                                            Align(
                                              alignment: Alignment(_comparisonSliderPosition * 2 - 1, 0),
                                              child: Container(
                                                width: 4,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF6366F1),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(0xFF6366F1).withOpacity(0.9),
                                                      blurRadius: 15,
                                                      spreadRadius: 1,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            // Slider handle with arrows
                                            Align(
                                              alignment: Alignment(_comparisonSliderPosition * 2 - 1, 0),
                                              child: Container(
                                                width: 60,
                                                height: 60,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF6366F1),
                                                  shape: BoxShape.circle,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: const Color(0xFF6366F1).withOpacity(0.7),
                                                      blurRadius: 20,
                                                      spreadRadius: 3,
                                                    ),
                                                  ],
                                                ),
                                                child: const Icon(
                                                  Icons.compare_arrows,
                                                  color: Colors.white,
                                                  size: 28,
                                                ),
                                              ),
                                            ),
                                            // Left label (Before)
                                            Positioned(
                                              top: 20,
                                              left: 20,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withOpacity(0.6),
                                                  borderRadius: BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: Colors.white.withOpacity(0.3),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: const Text(
                                                  'BEFORE',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // Right label (After)
                                            Positioned(
                                              top: 20,
                                              right: 20,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF6366F1).withOpacity(0.8),
                                                  borderRadius: BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: const Color(0xFF6366F1).withOpacity(0.6),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: const Text(
                                                  'AFTER',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // Hint text
                                            if (_comparisonSliderPosition == 0.5)
                                              Positioned(
                                                bottom: 30,
                                                left: 0,
                                                right: 0,
                                                child: Center(
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black.withOpacity(0.7),
                                                      borderRadius: BorderRadius.circular(20),
                                                    ),
                                                    child: const Text(
                                                      'Drag left or right to compare',
                                                      style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    // Normal Image Display Mode
                                    Image.memory(_imageBytes!, fit: BoxFit.cover)
                                else
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withOpacity(0.08),
                                          Colors.white.withOpacity(0.03),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.15),
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.2),
                                              width: 2,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.add_photo_alternate_outlined,
                                            size: 64,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        const Text(
                                          'Tap to select a photo',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Choose an image to start editing',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.6),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Categories scrollable row
                  SizedBox(
                    height: 110,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: _CategoryCard(
                            category: category,
                            onTap: () => _openCategoryPanel(category),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),

              // Category overlay panel
              if (_selectedCategory != null)
                _CategoryOverlayPanel(
                  category: _categories.firstWhere(
                    (c) => c.name == _selectedCategory,
                  ),
                  onClose: _closeCategoryPanel,
                  onFilterSelected: _handleFilterOption,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FilterCategory {
  final String name;
  final IconData icon;
  final Color color;
  final List<FilterOption> filters;

  FilterCategory({
    required this.name,
    required this.icon,
    required this.color,
    required this.filters,
  });
}

class FilterOption {
  final String name;
  final IconData icon;

  FilterOption({required this.name, required this.icon});
}

class _CategoryCard extends StatelessWidget {
  final FilterCategory category;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              category.color.withOpacity(0.3),
              category.color.withOpacity(0.15),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: category.color.withOpacity(0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: category.color.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                category.icon,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              '${category.filters.length}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryOverlayPanel extends StatelessWidget {
  final FilterCategory category;
  final VoidCallback onClose;
  final Function(FilterOption) onFilterSelected;

  const _CategoryOverlayPanel({
    required this.category,
    required this.onClose,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.7),
      child: GestureDetector(
        onTap: onClose,
        child: Container(
          color: Colors.transparent,
          child: Center(
            child: GestureDetector(
              onTap: () {}, // Prevent closing when tapping inside
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                constraints: const BoxConstraints(maxWidth: 500),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF1A1F3A).withOpacity(0.95),
                      const Color(0xFF2D1B4E).withOpacity(0.95),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: category.color.withOpacity(0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 40,
                      offset: const Offset(0, 20),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: category.color.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              category.icon,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              category.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: onClose,
                            icon: const Icon(Icons.close_rounded, color: Colors.white70),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Filter options
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: category.filters.map((filter) {
                          return GestureDetector(
                            onTap: () => onFilterSelected(filter),
                            child: _FilterOptionCard(
                              filter: filter,
                              categoryColor: category.color,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterOptionCard extends StatelessWidget {
  final FilterOption filter;
  final Color categoryColor;

  const _FilterOptionCard({
    required this.filter,
    required this.categoryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: categoryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: categoryColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              filter.icon,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            filter.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}