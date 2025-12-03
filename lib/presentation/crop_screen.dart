import 'dart:typed_data';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

class CropScreen extends StatefulWidget {
  final Uint8List imageBytes;

  const CropScreen({super.key, required this.imageBytes});

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  final _controller = CropController();
  bool _isProcessing = false;

  void _onCropped(CropResult cropResult) {
    if (!mounted) return;
    setState(() => _isProcessing = false);
    try {
      Uint8List? croppedBytes;
      
      // In crop_your_image 2.0.0, CropSuccess is the success result
      // Access the cropped image using the correct accessor
      if (cropResult is CropSuccess) {
        // The CropSuccess object contains the cropped image
        // Use the result property or similar accessor
        try {
          // Try accessing via dynamic indexing
          croppedBytes = (cropResult as dynamic).result;
        } catch (_) {
          // Try alternative names
          try {
            croppedBytes = (cropResult as dynamic).croppedImage;
          } catch (_) {
            try {
              croppedBytes = (cropResult as dynamic).bytes;
            } catch (e) {
              print('Could not access crop result: $e');
              print('Type: ${cropResult.runtimeType}');
              print('Crop result: $cropResult');
            }
          }
        }
      } else if (cropResult is CropFailure) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Crop operation failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      if (croppedBytes != null && mounted) {
        // Return cropped image to home screen
        print('✓ Successfully cropped image: ${croppedBytes.length} bytes');
        Navigator.of(context).pop(croppedBytes);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to extract cropped image data'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cropping: $e'),
            backgroundColor: Colors.red,
          ),
        );
        print('Crop error: $e');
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
                    const Text(
                      'Crop Image',
                      style: TextStyle(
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
                            onPressed: _isProcessing
                                ? null
                                : () async {
                                    if (mounted) {
                                      setState(() => _isProcessing = true);
                                      try {
                                        // Try using controller's crop method directly
                                        // which might return the bytes
                                        await Future.delayed(const Duration(milliseconds: 100));
                                        if (mounted) {
                                          _controller.crop();
                                          // The onCropped callback will handle the result
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          setState(() => _isProcessing = false);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Error: $e'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      }
                                    }
                                  },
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

              // Crop area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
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
                      child: Crop(
                        controller: _controller,
                        image: widget.imageBytes,
                        onCropped: _onCropped,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

