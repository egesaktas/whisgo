import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/whisgo_components.dart';

/// Çinko kutlamasını açar: konfeti yağar, dolan sıralar küçük kartta parlar.
/// Oyuncu vision board'a gitmek isterse true döndürür.
Future<bool?> showCinkoCelebration(
  BuildContext context, {
  required Set<String> cinkos,
  required int gridSize,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Kapat',
    barrierColor: Colors.black54,
    pageBuilder: (context, _, _) =>
        CinkoCelebration(cinkos: cinkos, gridSize: gridSize),
  );
}

class CinkoCelebration extends StatefulWidget {
  const CinkoCelebration({
    super.key,
    required this.cinkos,
    required this.gridSize,
  });

  final Set<String> cinkos; // Yeni yapılan çinkolar: 'row_0', 'col_2' gibi
  final int gridSize;

  @override
  State<CinkoCelebration> createState() => _CinkoCelebrationState();
}

class _CinkoCelebrationState extends State<CinkoCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  // Pencere ilk yarım saniyede zıplayarak büyür.
  late final Animation<double> _pop = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.13, curve: Curves.easeOutBack),
  );

  final List<_Confetti> _confetti = _Confetti.create(90);

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final count = widget.cinkos.length;

    return Stack(
      children: [
        Center(
          child: ScaleTransition(
            scale: _pop,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Material(
                  color: WhisgoColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          count == 1 ? 'ÇİNKO!' : '$count ÇİNKO!',
                          textAlign: TextAlign.center,
                          style: textTheme.displaySmall?.copyWith(
                            color: WhisgoColors.accent,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: _MiniCard(
                            cinkos: widget.cinkos,
                            gridSize: widget.gridSize,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Vision board\'una $count hayal fotoğrafı '
                          'ekleyebilirsin ✨',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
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
          ),
        ),
        // Konfeti en üstte yağar ama dokunmayı engellemez.
        // Telefonda animasyonlar kapatıldıysa gösterilmez.
        if (!MediaQuery.disableAnimationsOf(context))
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ConfettiPainter(_controller, _confetti),
              ),
            ),
          ),
      ],
    );
  }
}

/// Kartın küçük hâli. Çinko olan sıradaki kareler renkli ve yıldızlı görünür.
class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.cinkos, required this.gridSize});

  final Set<String> cinkos;
  final int gridSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < gridSize; row++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var col = 0; col < gridSize; col++)
                _miniCell(
                  cinkos.contains('row_$row') || cinkos.contains('col_$col'),
                ),
            ],
          ),
      ],
    );
  }

  Widget _miniCell(bool isCinko) {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isCinko
            ? WhisgoColors.primary
            : WhisgoColors.muted.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: isCinko
          ? const Icon(
              Icons.star_rounded,
              size: 20,
              color: WhisgoColors.accent,
            )
          : null,
    );
  }
}

/// Tek bir konfeti parçası.
class _Confetti {
  const _Confetti({
    required this.x,
    required this.delay,
    required this.speed,
    required this.sway,
    required this.spin,
    required this.size,
    required this.color,
  });

  final double x; // Ekranda soldan yeri, 0 ile 1 arası
  final double delay; // Düşmeye ne zaman başlayacağı
  final double speed;
  final double sway; // Sağa sola salınma
  final double spin; // Dönme hızı
  final double size;
  final Color color;

  static const List<Color> _palette = [
    Color(0xFFE53935), // kırmızı
    Color(0xFF2E9E5B), // yeşil
    Color(0xFFFFC94D), // altın
    Color(0xFFFFFFFF), // beyaz
    Color(0xFF5BB8F0), // buz mavisi
  ];

  static List<_Confetti> create(int count) {
    final random = Random();
    return [
      for (var i = 0; i < count; i++)
        _Confetti(
          x: random.nextDouble(),
          delay: random.nextDouble() * 0.4,
          speed: 1.7 + random.nextDouble() * 1.1,
          sway: 10 + random.nextDouble() * 25,
          spin: 4 + random.nextDouble() * 10,
          size: 6 + random.nextDouble() * 7,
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

    for (final piece in confetti) {
      final time = animation.value - piece.delay;
      if (time <= 0) continue;

      final y = -20 + time * piece.speed * (size.height + 40);
      if (y > size.height + 20) continue;

      final x = piece.x * size.width + sin(time * 12 + piece.delay * 20) * piece.sway;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(time * piece.spin);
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
