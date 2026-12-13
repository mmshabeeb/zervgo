import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Lightweight painted map used until a Google Maps API key is configured.
/// It exposes the same contract the real map needs: a centre coordinate that
/// the user can drag (pin stays centred), plus optional markers.
///
/// To switch to `google_maps_flutter`, replace this widget in
/// `location_screen.dart` and `order_detail_screen.dart` only.
class MapPane extends StatefulWidget {
  const MapPane({
    super.key,
    required this.lat,
    required this.lng,
    this.onCenterChanged,
    this.onCenterSettled,
    this.interactive = true,
    this.showCenterPin = true,
    this.partnerLat,
    this.partnerLng,
    this.height = 260,
    this.metersPerPixel = 4,
  });

  final double lat;
  final double lng;
  final ValueChanged<(double, double)>? onCenterChanged;
  final ValueChanged<(double, double)>? onCenterSettled;
  final bool interactive;
  final bool showCenterPin;
  final double? partnerLat;
  final double? partnerLng;
  final double height;
  final double metersPerPixel;

  @override
  State<MapPane> createState() => _MapPaneState();
}

class _MapPaneState extends State<MapPane> {
  late double _lat = widget.lat;
  late double _lng = widget.lng;
  bool _dragging = false;

  @override
  void didUpdateWidget(MapPane old) {
    super.didUpdateWidget(old);
    if (!_dragging && (old.lat != widget.lat || old.lng != widget.lng)) {
      _lat = widget.lat;
      _lng = widget.lng;
    }
  }

  static const _mPerDegLat = 111320.0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final map = CustomPaint(
      painter: _MapPainter(
        lat: _lat,
        lng: _lng,
        dark: dark,
        mpp: widget.metersPerPixel,
        partner: (widget.partnerLat != null && widget.partnerLng != null)
            ? (widget.partnerLat!, widget.partnerLng!)
            : null,
        home: widget.showCenterPin ? null : (widget.lat, widget.lng),
      ),
      child: widget.showCenterPin
          ? Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: AnimatedScale(
                  scale: _dragging ? 1.15 : 1,
                  duration: const Duration(milliseconds: 120),
                  child: const Icon(Icons.location_on,
                      size: 46, color: ZColors.red, semanticLabel: 'Map pin'),
                ),
              ),
            )
          : null,
    );
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: Semantics(
          label: 'Map. Drag to move the pin.',
          child: widget.interactive
              ? GestureDetector(
                  onPanStart: (_) => setState(() => _dragging = true),
                  onPanUpdate: (d) {
                    final mpp = widget.metersPerPixel;
                    setState(() {
                      _lat += d.delta.dy * mpp / _mPerDegLat;
                      _lng -= d.delta.dx *
                          mpp /
                          (_mPerDegLat * math.cos(_lat * math.pi / 180));
                    });
                    widget.onCenterChanged?.call((_lat, _lng));
                  },
                  onPanEnd: (_) {
                    setState(() => _dragging = false);
                    widget.onCenterSettled?.call((_lat, _lng));
                  },
                  child: map,
                )
              : map,
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.lat,
    required this.lng,
    required this.dark,
    required this.mpp,
    this.partner,
    this.home,
  });
  final double lat;
  final double lng;
  final bool dark;
  final double mpp;
  final (double, double)? partner;
  final (double, double)? home;

  static const _mPerDegLat = 111320.0;

  Offset _toPx(Size s, double la, double ln) {
    final mPerDegLng = _mPerDegLat * math.cos(lat * math.pi / 180);
    final dx = (ln - lng) * mPerDegLng / mpp;
    final dy = -(la - lat) * _mPerDegLat / mpp;
    return Offset(s.width / 2 + dx, s.height / 2 + dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bg = dark ? const Color(0xFF0F1A30) : const Color(0xFFE9EEF7);
    final road = dark ? const Color(0xFF1E2B47) : Colors.white;
    final minor = dark ? const Color(0xFF16233D) : const Color(0xFFF7F9FD);
    final green = dark ? const Color(0xFF123127) : const Color(0xFFD6EBDD);
    final water = dark ? const Color(0xFF0E2A4A) : const Color(0xFFC9DDF5);
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    // Pseudo-random park / lake blocks anchored to world coordinates.
    final step = 0.0045; // ~500 m cells
    final c0 = (lng / step).floor() - 6, c1 = (lng / step).ceil() + 6;
    final r0 = (lat / step).floor() - 6, r1 = (lat / step).ceil() + 6;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final h = (r * 73856093) ^ (c * 19349663);
        final k = (h & 0xff);
        if (k < 26) {
          final p0 = _toPx(size, (r + 1) * step, c * step);
          final p1 = _toPx(size, r * step, (c + 1) * step);
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromPoints(p0, p1).deflate(6), const Radius.circular(10)),
              Paint()..color = k < 8 ? water : green);
        }
      }
    }

    // Street grid in world coordinates so it scrolls with the pan.
    void lines(double spacing, double width, Color color) {
      final p = Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      for (var i = (lng / spacing).floor() - 8; i <= (lng / spacing).ceil() + 8; i++) {
        final jitter = ((i * 37) % 5 - 2) * spacing * 0.04;
        final a = _toPx(size, lat + .05, i * spacing + jitter);
        final b = _toPx(size, lat - .05, i * spacing - jitter);
        canvas.drawLine(a, b, p);
      }
      for (var j = (lat / spacing).floor() - 8; j <= (lat / spacing).ceil() + 8; j++) {
        final jitter = ((j * 53) % 5 - 2) * spacing * 0.04;
        final a = _toPx(size, j * spacing + jitter, lng - .05);
        final b = _toPx(size, j * spacing - jitter, lng + .05);
        canvas.drawLine(a, b, p);
      }
    }

    lines(0.0011, 2, minor);
    lines(0.0045, 5, road);

    if (partner != null) {
      final a = _toPx(size, partner!.$1, partner!.$2);
      final b = _toPx(size, lat, lng);
      canvas.drawLine(
          a,
          b,
          Paint()
            ..color = ZColors.red.withValues(alpha: .5)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round);
      canvas.drawCircle(a, 16, Paint()..color = ZColors.navy);
      canvas.drawCircle(a, 16,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      final tp = TextPainter(
          text: const TextSpan(
              text: '●', style: TextStyle(color: Colors.white, fontSize: 10)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, a - Offset(tp.width / 2, tp.height / 2));
    }
    if (home != null) {
      final h = _toPx(size, home!.$1, home!.$2);
      canvas.drawCircle(h, 14, Paint()..color = ZColors.red);
      canvas.drawCircle(h, 14,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
      canvas.drawCircle(h, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_MapPainter o) =>
      o.lat != lat ||
      o.lng != lng ||
      o.dark != dark ||
      o.partner != partner ||
      o.home != home;
}
