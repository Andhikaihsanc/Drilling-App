import 'dart:io';

import 'package:flutter/material.dart';

void showFullScreenImage(BuildContext context, String imagePath) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => _FullScreenImageViewer(imagePath: imagePath),
    ),
  );
}

class _FullScreenImageViewer extends StatefulWidget {
  final String imagePath;

  const _FullScreenImageViewer({required this.imagePath});

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer>
    with SingleTickerProviderStateMixin {
  static const double _doubleTapScale = 2.5;

  final TransformationController _transformationController =
      TransformationController();

  late final AnimationController _animationController;
  late final Animation<double> _animation;
  Matrix4Tween? _matrixTween;
  Offset _doubleTapPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _animation =
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut)
          ..addListener(() {
            final tween = _matrixTween;
            if (tween != null) {
              _transformationController.value = tween.evaluate(_animation);
            }
          });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final Matrix4 target;

    if (currentScale > 1.01) {
      target = Matrix4.identity();
    } else {
      final p = _doubleTapPosition;
      final x = -p.dx * (_doubleTapScale - 1);
      final y = -p.dy * (_doubleTapScale - 1);
      target = Matrix4.identity()
        ..setEntry(0, 0, _doubleTapScale)
        ..setEntry(1, 1, _doubleTapScale)
        ..setTranslationRaw(x, y, 0);
    }

    _matrixTween = Matrix4Tween(
      begin: _transformationController.value,
      end: target,
    );
    _animationController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18),
        title: const Text('Activity photo'),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                onDoubleTapDown: (details) {
                  _doubleTapPosition = details.localPosition;
                },
                onDoubleTap: _handleDoubleTap,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1,
                  maxScale: 5,
                  clipBehavior: Clip.none,
                  child: Center(child: Image.file(File(widget.imagePath))),
                ),
              ),
            ),
            const Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: IgnorePointer(
                child: Text(
                  'Pinch or double tap to zoom',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
