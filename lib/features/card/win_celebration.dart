import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/whisgo_components.dart';

/// Kartını ilk bitiren oyuncuya çıkan büyük kutlama: dönen altın ışıklar,
/// kupa, havai fişek ve konfeti.
/// Oyuncu vision board'a gitmek isterse true döndürür.
Future<bool?> showWinCelebration(
  BuildContext context, {
  required String playerName,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierColor: const Color(0xF2111318),
    pageBuilder: (context, _, _) => WinCelebration(playerName: playerName),
  );
}

class WinCelebration extends StatefulWidget {
  const WinCelebration({super.key, required this.playerName});

  final String playerName;

  @override
  State<WinCelebration> createState() => _WinCelebrationState();
}

class _WinCelebrationState extends State<WinCelebration>
    with TickerProviderStateMixin {
  // Işık, havai fişek ve konfeti ekran kapanana kadar döner.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  // Kupa ve yazı bir kere zıplayarak gelir.
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _trophyPop = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.7, curve: Curves.elasticOut),
  );
  late final Animation<double> _textPop = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.35, 0.8, curve: Curves.easeOutBack),
  );

  final List<_Confetti> _confetti = _Confetti.create(140);
  final List<_Firework> _fireworks = _Firework.create(9);

  bool _started = false;
  bool _animate = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Telefonda animasyonlar kapatıldıysa sadece kupa ve yazı görünür.
    _animate = !MediaQuery.disableAnimationsOf(context);
    if (_animate) {
      _loop.repeat();
      _entrance.forward();
    } else {
      _entrance.value = 1;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          if (_animate)
            Positioned.fill(
              child: CustomPaint(painter: _FireworkPainter(_loop, _fireworks)),
            ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _trophy()),
                      ScaleTransition(
                        scale: _textPop,
                        child: const FittedBox(
                          child: Text(
                            'KAZANDIN!',
                            style: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: Color(0xFFFFD66B),
                              shadows: [
                                Shadow(color: Color(0xFFFF9F1C), blurRadius: 24),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tebrikler ${widget.playerName}!\n'
                        'Kartını ilk sen bitirdin, yılın şampiyonu sensin 🏆',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.4,
                          color: WhisgoColors.text,
                        ),
                      ),
                      const SizedBox(height: 28),
                      WhisgoButton(
                        label: 'Vision board\'a git',
                        icon: Icons.auto_awesome,
                        onPressed: () => Navigator.of(context).pop(true),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: WhisgoColors.muted,
                        ),
                        child: const Text('Karta dön'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Konfeti en üstte yağar ama dokunmayı engellemez.
          if (_animate)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _ConfettiPainter(_loop, _confetti)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _trophy() {
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RotationTransition(
              turns: _loop,
              child: const CustomPaint(painter: _RaysPainter()),
            ),
          ),
          ScaleTransition(
            scale: _trophyPop,
            child: Container(
              width: 150,
              height: 150,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: WhisgoColors.primary,
                border: Border.fromBorderSide(
                  BorderSide(color: Color(0xFFFFD66B), width: 4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x99FFC94D),
                    blurRadius: 40,
                    spreadRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_events,
                size: 96,
                color: Color(0xFFFFD66B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const List<Color> _palette = [
  Color(0xFFE53935), // kırmızı
  Color(0xFF2E9E5B), // yeşil
  Color(0xFFFFC94D), // altın
  Color(0xFFFFFFFF), // beyaz
  Color(0xFF5BB8F0), // buz mavisi
];

/// Kupanın arkasında dönen altın ışıklar.
class _RaysPainter extends CustomPainter {
  const _RaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xAAFFC94D), Color(0x00FFC94D)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    const count = 12;
    const halfWidth = pi / count / 2;
    final path = Path();
    for (var i = 0; i < count; i++) {
      final angle = i * 2 * pi / count;
      path
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + cos(angle - halfWidth) * radius,
          center.dy + sin(angle - halfWidth) * radius,
        )
        ..lineTo(
          center.dx + cos(angle + halfWidth) * radius,
          center.dy + sin(angle + halfWidth) * radius,
        )
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => false;
}

/// Tek bir havai fişek patlaması.
class _Firework {
  const _Firework({
    required this.x,
    required this.y,
    required this.start,
    required this.radius,
    required this.color,
  });

  final double x; // Ekrandaki yeri, 0 ile 1 arası
  final double y;
  final double start; // Turun neresinde patlayacağı, 0 ile 1 arası
  final double radius;
  final Color color;

  static List<_Firework> create(int count) {
    final random = Random();
    return [
      for (var i = 0; i < count; i++)
        _Firework(
          x: 0.1 + random.nextDouble() * 0.8,
          y: 0.08 + random.nextDouble() * 0.5,
          start: i / count,
          radius: 90 + random.nextDouble() * 80,
          color: _palette[i % _palette.length],
        ),
    ];
  }
}

class _FireworkPainter extends CustomPainter {
  _FireworkPainter(this.animation, this.fireworks) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Firework> fireworks;

  static const int _sparks = 22;
  static const double _length = 0.2; // Patlama turun beşte biri kadar sürer

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (final firework in fireworks) {
      final progress = ((animation.value - firework.start) % 1) / _length;
      if (progress >= 1) continue;

      final spread = Curves.easeOutCubic.transform(progress);
      final fall = progress * progress * 40;
      final center = Offset(
        firework.x * size.width,
        firework.y * size.height + fall,
      );
      paint.color = firework.color.withValues(alpha: 1 - progress);

      for (var i = 0; i < _sparks; i++) {
        final direction = Offset.fromDirection(i * 2 * pi / _sparks);
        // Bir uzun bir kısa ışın, patlama daha dolu görünsün.
        final reach = firework.radius * spread * (i.isEven ? 1 : 0.6);
        canvas.drawLine(
          center + direction * (reach * 0.75),
          center + direction * reach,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FireworkPainter oldDelegate) => false;
}

/// Tek bir konfeti parçası. Hızlar tam sayı, böylece tur başa dönünce
/// konfeti ekranda zıplamaz.
class _Confetti {
  const _Confetti({
    required this.x,
    required this.offset,
    required this.falls,
    required this.sway,
    required this.spins,
    required this.size,
    required this.color,
  });

  final double x; // Ekranda soldan yeri, 0 ile 1 arası
  final double offset; // Düşüşün neresinden başlayacağı
  final int falls; // Bir turda kaç kere yukarıdan düşeceği
  final double sway; // Sağa sola salınma
  final int spins; // Bir turda kaç kere döneceği
  final double size;
  final Color color;

  static List<_Confetti> create(int count) {
    final random = Random();
    return [
      for (var i = 0; i < count; i++)
        _Confetti(
          x: random.nextDouble(),
          offset: random.nextDouble(),
          falls: 2 + random.nextInt(2),
          sway: 10 + random.nextDouble() * 25,
          spins: 3 + random.nextInt(6),
          size: 7 + random.nextDouble() * 8,
          color: _palette[i % _palette.length],
        ),
    ];
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.confetti) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Confetti> confetti;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final turn = animation.value;

    for (final piece in confetti) {
      final fall = (piece.offset + turn * piece.falls) % 1;
      final y = -20 + fall * (size.height + 40);
      final x = piece.x * size.width + sin(fall * 4 * pi) * piece.sway;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((piece.offset + turn * piece.spins) * 2 * pi);
      paint.color = piece.color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.55,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => false;
}
