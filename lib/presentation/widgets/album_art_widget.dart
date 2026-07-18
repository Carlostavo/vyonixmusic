import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';

class AlbumArtWidget extends StatelessWidget {
  const AlbumArtWidget({
    super.key,
    required this.songId,
    this.artwork,
    this.artworkUri,
    this.size = 52,
    this.borderRadius = 14,
    this.elevated = false,
    this.animate = false,
  });

  final int songId;
  final Uint8List? artwork;
  final String? artworkUri;
  final double size;
  final double borderRadius;
  final bool elevated;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;
    final remoteArtwork = Uri.tryParse(artworkUri ?? '');
    final hasRemoteArtwork =
        remoteArtwork != null &&
        (remoteArtwork.scheme == 'https' || remoteArtwork.scheme == 'http');
    final Widget image;
    if (artwork != null) {
      image = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.memory(
          artwork!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _placeholder(profile),
        ),
      );
    } else if (hasRemoteArtwork) {
      image = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          remoteArtwork.toString(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          frameBuilder: (context, child, frame, synchronous) =>
              synchronous || frame != null ? child : _placeholder(profile),
          errorBuilder: (_, _, _) => _placeholder(profile),
        ),
      );
    } else {
      image = _placeholder(profile);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: profile.primary.withValues(
                    alpha: 0.35 * profile.glowStrength,
                  ),
                  blurRadius: 32 * profile.glowStrength,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: image,
    );
  }

  Widget _placeholder(AppThemeProfile profile) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              profile.primary.withValues(alpha: 0.95),
              profile.surface,
              profile.secondary.withValues(alpha: 0.9),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: -size * 0.18,
              top: -size * 0.14,
              child: _CoverOrb(
                size: size * 0.62,
                color: profile.secondary.withValues(alpha: 0.32),
              ),
            ),
            Positioned(
              right: -size * 0.22,
              bottom: -size * 0.2,
              child: _CoverOrb(
                size: size * 0.72,
                color: profile.tertiary.withValues(alpha: 0.26),
              ),
            ),
            Center(
              child: Container(
                width: size * 0.46,
                height: size * 0.46,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.24),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: profile.secondary.withValues(alpha: 0.22),
                      blurRadius: size * 0.14,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.music_note_rounded,
                  color: Colors.white.withValues(alpha: 0.92),
                  size: size * 0.24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<Uint8List> createDefaultArtworkBytes(AppThemeProfile profile) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const size = 512.0;
  final rect = Rect.fromLTWH(0, 0, size, size);

  final bgPaint = Paint()
    ..shader = ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      [
        profile.primary.withValues(alpha: 0.98),
        profile.secondary.withValues(alpha: 0.96),
      ],
      const [0.0, 1.0],
    );
  canvas.drawRect(rect, bgPaint);

  final orbitPaint = Paint()..color = profile.secondary.withValues(alpha: 0.24);
  canvas.drawCircle(const Offset(128, 132), 92, orbitPaint);
  orbitPaint.color = profile.tertiary.withValues(alpha: 0.18);
  canvas.drawCircle(const Offset(410, 390), 120, orbitPaint);

  final centerPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.28)
    ..style = PaintingStyle.fill;
  canvas.drawCircle(const Offset(256, 256), 96, centerPaint);

  final discPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.88)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 12;
  canvas.drawCircle(const Offset(256, 256), 66, discPaint);

  final linePaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.35)
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(110, 404), const Offset(402, 404), linePaint);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

class _CoverOrb extends StatelessWidget {
  const _CoverOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
