import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class RotateScreen extends StatefulWidget {
  final Uint8List imageBytes;

  const RotateScreen({super.key, required this.imageBytes});

  @override
  State<RotateScreen> createState() => _RotateScreenState();
}

class _RotateScreenState extends State<RotateScreen> {
  final TransformationController _transformationController =
      TransformationController();
  double _rotation = 0.0;
  bool _isProcessing = false;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Future<Uint8List> _applyRotation(Uint8List imageBytes, double degrees) async {
    final image = img.decodeImage(imageBytes);
    if (image == null) return imageBytes;

    // Normalize degrees to 0-360 range
    double normalizedDegrees = degrees % 360;
    if (normalizedDegrees < 0) normalizedDegrees += 360;

    img.Image rotated = image;
    
    // Handle 90, 180, 270 degree rotations using pixel iteration
    if (normalizedDegrees == 90) {
      rotated = img.Image(width: image.height, height: image.width);
      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          rotated.setPixelRgba(y, image.width - 1 - x, image.getPixel(x, y).r.toInt(), 
            image.getPixel(x, y).g.toInt(), image.getPixel(x, y).b.toInt(), 
            image.getPixel(x, y).a.toInt());
        }
      }
    } else if (normalizedDegrees == 180) {
      rotated = img.Image(width: image.width, height: image.height);
      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          rotated.setPixelRgba(image.width - 1 - x, image.height - 1 - y, 
            pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt(), pixel.a.toInt());
        }
      }
    } else if (normalizedDegrees == 270) {
      rotated = img.Image(width: image.height, height: image.width);
      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          rotated.setPixelRgba(image.height - 1 - y, x, 
            pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt(), pixel.a.toInt());
        }
      }
    }
    
    return Uint8List.fromList(img.encodePng(rotated));
  }

  void _rotate90() {
    setState(() {
      _rotation += 90;
      if (_rotation >= 360) _rotation -= 360;
    });
  }

  void _resetRotation() {
    setState(() {
      _rotation = 0.0;
      _transformationController.value = Matrix4.identity();
    });
  }

  Future<void> _applyRotationToImage() async {
    if (_rotation == 0.0) {
      Navigator.of(context).pop(widget.imageBytes);
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final rotatedBytes = await _applyRotation(widget.imageBytes, _rotation);
      if (mounted) {
        Navigator.of(context).pop(rotatedBytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rotating image: $e')),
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
                    const Text(
                      'Rotate Image',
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
                            onPressed: _isProcessing ? null : _applyRotationToImage,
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

              // Image preview with rotation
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
                      child: Center(
                        child: Transform.rotate(
                          angle: _rotation * 3.14159265359 / 180,
                          child: InteractiveViewer(
                            transformationController: _transformationController,
                            panEnabled: true,
                            scaleEnabled: true,
                            minScale: 0.5,
                            maxScale: 4.0,
                            child: Image.memory(
                              widget.imageBytes,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Control buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _ControlButton(
                        icon: Icons.rotate_left,
                        label: 'Rotate Left',
                        onTap: () {
                          setState(() {
                            _rotation -= 90;
                            if (_rotation < 0) _rotation += 360;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ControlButton(
                        icon: Icons.refresh,
                        label: 'Reset',
                        onTap: _resetRotation,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ControlButton(
                        icon: Icons.rotate_right,
                        label: 'Rotate Right',
                        onTap: _rotate90,
                      ),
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

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

