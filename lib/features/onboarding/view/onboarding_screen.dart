import 'package:fivecourt/core/constants/brand.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fivecourt/core/constants/colors.dart';
import 'package:fivecourt/routes/routes_names.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'Draw your plays',
      subtitle: 'Move players on the court, run the play and share it with your team.',
      art: _SlideArt.play,
    ),
    _OnboardingSlide(
      title: 'Run your practice',
      subtitle: 'Shot clock, drill timers and a scoreboard, all on one screen.',
      art: _SlideArt.clock,
    ),
    _OnboardingSlide(
      title: 'Keep every team together',
      subtitle: 'Rosters, games, training and messages for directors, coaches and players.',
      art: _SlideArt.teams,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.pushReplacementNamed(
      context,
      RouteNames.login,
      arguments: 'admin',
    );
  }

  void _goToRegister() {
    Navigator.pushReplacementNamed(
      context,
      RouteNames.auth,
      arguments: 'admin',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'basketball_icon.png',
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Brand.name,
                        style: TextStyle(
                          color: AppColors.inkPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _goToLogin,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Carousel
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 320),
                            child: _SlideArtwork(slide.art),
                          ),
                        ),
                        const SizedBox(height: 32),

                        Text(
                          slide.title,
                          style: TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            height: 1.12,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.subtitle,
                          style: TextStyle(
                            color: AppColors.inkSecondary,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Controls
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (idx) {
                      final active = idx == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: active ? 28 : 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        if (isLast) {
                          _goToLogin();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      child: Text(
                        isLast ? 'Sign in' : 'Continue'),),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _goToRegister,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.inkPrimary,
                        side: BorderSide(color: AppColors.border),
                        backgroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Create an academy',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _SlideArt { play, clock, teams }

class _OnboardingSlide {
  final String title;
  final String subtitle;
  final _SlideArt art;

  const _OnboardingSlide({required this.title, required this.subtitle, required this.art});
}

class _SlideArtwork extends StatelessWidget {
  const _SlideArtwork(this.art);

  final _SlideArt art;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ArtPainter(
            art: art,
            line: AppColors.borderStrong,
            text: AppColors.textPrimary,
            muted: AppColors.textMuted,
            accent: AppColors.primary,
            onAccent: AppColors.onPrimary,
            fill: AppColors.surfaceAlt,
          ),
        ),
      ),
    );
  }
}

class _ArtPainter extends CustomPainter {
  _ArtPainter({
    required this.art,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.fill,
  });

  final _SlideArt art;
  final Color line, text, muted, accent, onAccent, fill;

  void _label(Canvas canvas, String value, Offset center, double size, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w700, letterSpacing: size > 40 ? -3 : 0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    switch (art) {
      case _SlideArt.play:
        _paintPlay(canvas, size);
      case _SlideArt.clock:
        _paintClock(canvas, size);
      case _SlideArt.teams:
        _paintTeams(canvas, size);
    }
  }

  void _paintCourt(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final lane = Rect.fromCenter(center: Offset(w / 2, h * 0.24), width: w * 0.32, height: h * 0.48);
    canvas.drawRect(lane, stroke);
    canvas.drawCircle(Offset(w / 2, h * 0.48), w * 0.11, stroke);
    canvas.drawCircle(Offset(w / 2, h * 0.13), 8, stroke);
    canvas.drawLine(Offset(w * 0.43, h * 0.08), Offset(w * 0.57, h * 0.08), stroke);
    final arc = Path()
      ..moveTo(w * 0.09, 0)
      ..lineTo(w * 0.09, h * 0.24)
      ..cubicTo(w * 0.14, h * 0.86, w * 0.86, h * 0.86, w * 0.91, h * 0.24)
      ..lineTo(w * 0.91, 0);
    canvas.drawPath(arc, stroke);
  }

  void _paintPlay(Canvas canvas, Size size) {
    _paintCourt(canvas, size);
    final w = size.width, h = size.height;
    final spots = [
      Offset(w * 0.5, h * 0.84),
      Offset(w * 0.15, h * 0.62),
      Offset(w * 0.85, h * 0.62),
      Offset(w * 0.34, h * 0.42),
      Offset(w * 0.66, h * 0.42),
    ];
    final move = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    final drive = Path()
      ..moveTo(spots[0].dx, spots[0].dy)
      ..quadraticBezierTo(w * 0.70, h * 0.62, w * 0.55, h * 0.24);
    canvas.drawPath(drive, move);
    final tip = Offset(w * 0.55, h * 0.24);
    canvas.drawLine(tip, tip + const Offset(-1, 13), move);
    canvas.drawLine(tip, tip + const Offset(12, 7), move);
    for (final metric in (Path()
          ..moveTo(spots[1].dx, spots[1].dy)
          ..quadraticBezierTo(w * 0.06, h * 0.36, w * 0.16, h * 0.14))
        .computeMetrics()) {
      for (double d = 0; d < metric.length; d += 14) {
        canvas.drawPath(metric.extractPath(d, d + 7), Paint()..color = muted..style = PaintingStyle.stroke..strokeWidth = 3);
      }
    }
    for (var i = 0; i < spots.length; i++) {
      canvas.drawCircle(spots[i], 18, Paint()..color = i == 0 ? accent : text);
      _label(canvas, '${i + 1}', spots[i], 16, i == 0 ? onAccent : fill);
    }
  }

  void _paintClock(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.38;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14;
    canvas.drawCircle(center, radius, ring..color = fill);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.35,
      false,
      ring..color = accent,
    );
    _label(canvas, '16', center, radius * 0.85, text);
  }

  void _paintTeams(Canvas canvas, Size size) {
    const initials = ['MH', 'DC', 'LS', 'TW'];
    final rowH = size.height / 4.6;
    final top = (size.height - rowH * 4) / 2;
    for (var i = 0; i < 4; i++) {
      final y = top + rowH * i + rowH / 2;
      canvas.drawCircle(Offset(46, y), rowH * 0.32, Paint()..color = i == 0 ? accent : fill);
      _label(canvas, initials[i], Offset(46, y), rowH * 0.24, i == 0 ? onAccent : text);
      RRect bar(double x, double dy, double w, double h) =>
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y + dy, w, h), const Radius.circular(6));
      canvas.drawRRect(bar(84, -13, size.width * (0.34 + 0.05 * (i % 3)), 10), Paint()..color = line);
      canvas.drawRRect(bar(84, 5, size.width * (0.22 + 0.04 * (i % 2)), 8), Paint()..color = fill);
      canvas.drawRRect(bar(size.width - 62, -9, 38, 18), Paint()..color = i == 0 ? accent : fill);
      if (i < 3) {
        canvas.drawLine(Offset(84, y + rowH / 2), Offset(size.width - 24, y + rowH / 2), Paint()..color = fill..strokeWidth = 1.5);
      }
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art || old.fill != fill || old.accent != accent;
}
