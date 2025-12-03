import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../data/image_services.dart';

class BrightnessContrastScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final String filterType; // "Brightness" or "Contrast"

  const BrightnessContrastScreen({
    super.key,
    required this.imageBytes,
    required this.filterType,
  });

  @override
  State<BrightnessContrastScreen> createState() =>
      _BrightnessContrastScreenState();
}

class _BrightnessContrastScreenState extends State<BrightnessContrastScreen> {
  late double _value;
  bool _isProcessing = false;
  Uint8List? _previewImageBytes;

  @override
  void initState() {
    super.initState();
    _value = 50.0;
    _previewImageBytes = widget.imageBytes;
  }

  Future<void> _updatePreview() async {
    setState(() => _isProcessing = true);

    try {
      final Map<String, dynamic> parameters;
      final String filterName;

      if (widget.filterType == 'Brightness') {
        parameters = {"brightness": _value.toInt()};
        filterName = 'Brightness';
      } else {
        parameters = {"contrast": _value.toInt()};
        filterName = 'Contrast';
      }

      final processed = await ImageServices.processImage(
        imageBytes: widget.imageBytes,
        filter: filterName,
        options: parameters,
      );

      if (processed != null && mounted) {
        setState(() => _previewImageBytes = processed);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating preview: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _applyFilter() async {
    setState(() => _isProcessing = true);

    try {
      final Map<String, dynamic> parameters;
      final String filterName;

      if (widget.filterType == 'Brightness') {
        parameters = {"brightness": _value.toInt()};
        filterName = 'Brightness';
      } else {
        parameters = {"contrast": _value.toInt()};
        filterName = 'Contrast';
      }

      final processed = await ImageServices.processImage(
        imageBytes: widget.imageBytes,
        filter: filterName,
        options: parameters,
      );

      if (mounted) {
        Navigator.of(context).pop(processed ?? widget.imageBytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error applying filter: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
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
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.filterType,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close, color: Colors.white),
                            tooltip: 'Close',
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
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6366F1).withOpacity(0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            onPressed: _isProcessing ? null : _applyFilter,
                            icon: _isProcessing
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Icon(Icons.check, color: Colors.white),
                            tooltip: 'Apply',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Image preview
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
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
                          Image.memory(
                            _previewImageBytes ?? widget.imageBytes,
                            fit: BoxFit.cover,
                          ),
                          if (_isProcessing)
                            Container(
                              color: Colors.black.withOpacity(0.3),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Slider controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      '${widget.filterType}: ${_value.toInt()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 8,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 12,
                          elevation: 4,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 20,
                        ),
                      ),
                      child: Slider(
                        value: _value,
                        min: 0,
                        max: 100,
                        activeColor: const Color(0xFF6366F1),
                        inactiveColor: Colors.white.withOpacity(0.2),
                        onChanged: (newValue) {
                          setState(() => _value = newValue);
                          _updatePreview();
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '0',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '100',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
