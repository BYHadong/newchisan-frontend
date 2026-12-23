import 'dart:convert';

import 'package:flutter/material.dart';

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackAsset = 'assets/images/event_book.png',
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String fallbackAsset;

  static String normalizeAsset(String src) {
    return switch (src) {
      'assets/images/book.png' => 'assets/images/event_book.png',
      'assets/images/run.png' => 'assets/images/event_running.png',
      'assets/images/study.png' => 'assets/images/event_study.png',
      'assets/images/coffee.png' => 'assets/images/event_coffee.png',
      'assets/images/movie.png' => 'assets/images/event_movie.png',
      'assets/images/photo.png' => 'assets/images/event_photo.png',
      '' => 'assets/images/event_book.png',
      _ => src,
    };
  }

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeAsset(source.trim());

    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return Image.network(
        normalized,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
        ),
      );
    }

    if (normalized.startsWith('data:image/') && normalized.contains(',')) {
      try {
        final b64 = normalized.split(',').last;
        final bytes = base64Decode(b64);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => Image.asset(
            fallbackAsset,
            width: width,
            height: height,
            fit: fit,
          ),
        );
      } catch (_) {
        return Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
        );
      }
    }

    return Image.asset(
      normalized,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Image.asset(
        fallbackAsset,
        width: width,
        height: height,
        fit: fit,
      ),
    );
  }
}
