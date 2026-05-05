import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../branding.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';

// ─── Camera Capture ─────────────────────────────────────────
class PhotoCaptureScreen extends StatefulWidget {
  final VoidCallback onCapture;
  final VoidCallback onClose;

  const PhotoCaptureScreen({super.key, required this.onCapture, required this.onClose});

  @override
  State<PhotoCaptureScreen> createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _flash;

  @override
  void initState() {
    super.initState();
    _flash = AnimationController(duration: const Duration(milliseconds: 240), vsync: this);
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  void _shoot() async {
    _flash.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 240));
    if (mounted) widget.onCapture();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background gradient
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.9,
              colors: [Color(0xFF3A2E1E), Color(0xFF0A0908)],
              stops: [0, 0.7],
            ),
          ),
        ),
        // Plate illustration
        Center(
          child: Container(
            width: 280,
            height: 280,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0xFFF5EFE2), Color(0xFFE8DFC8), Color(0xFFC9BDA0)],
                stops: [0, 0.8, 1],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x99000000),
                  offset: Offset(0, 20),
                  blurRadius: 60,
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 50,
                  left: 60,
                  child: _foodBlob(90, 90, [const Color(0xFFC97A3D), const Color(0xFFA05822)]),
                ),
                Positioned(
                  top: 60,
                  right: 50,
                  child: _foodBlob(110, 90, [const Color(0xFFE8B84A), const Color(0xFFB8871E)]),
                ),
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _foodBlob(120, 70, [const Color(0xFF4A7C3A), const Color(0xFF2D5C24)]),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Corner brackets
        ..._corners(),

        // Top bar
        Positioned(
          top: 56,
          left: 20,
          right: 20,
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onClose,
                child: _glassButton(child: const Icon(Icons.close, size: 20, color: Colors.white)),
              ),
              const Spacer(),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, size: 14, color: Colors.white),
                        const SizedBox(width: 6),
                        Text('AI CAMERA',
                            style: AppText.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.3)),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _glassButton(child: const Text('⚡', style: TextStyle(fontSize: 18))),
            ],
          ),
        ),

        // Hint
        Positioned(
          top: 110,
          left: 0,
          right: 0,
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0x99000000),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text('Center your meal in frame',
                      style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ),
          ),
        ),

        // Mode strip
        Positioned(
          bottom: 160,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _modeText('BARCODE'),
              const SizedBox(width: 22),
              _modeText('MEAL', active: true),
              const SizedBox(width: 22),
              _modeText('LABEL'),
            ],
          ),
        ),

        // Shutter row
        Positioned(
          bottom: 50,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE8841A), Color(0xFFC9671A)],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 50),
              GestureDetector(
                onTap: _shoot,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Container(
                    decoration:
                        const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
              ),
              const SizedBox(width: 50),
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: Color(0x26FFFFFF),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
              ),
            ],
          ),
        ),

        // Flash overlay
        AnimatedBuilder(
          animation: _flash,
          builder: (_, __) => IgnorePointer(
            child: Container(
              color: Colors.white.withValues(alpha: 1 - _flash.value),
            ),
          ),
        ),
      ],
    );
  }

  Widget _foodBlob(double w, double h, List<Color> colors) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(50),
        gradient: RadialGradient(colors: colors, stops: const [0.3, 1]),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), offset: Offset(2, 4), blurRadius: 8),
        ],
      ),
    );
  }

  List<Widget> _corners() {
    final positions = [
      const _CornerPos(top: 140, left: 40, isRight: false, isBottom: false),
      const _CornerPos(top: 140, right: 40, isRight: true, isBottom: false),
      const _CornerPos(bottom: 240, left: 40, isRight: false, isBottom: true),
      const _CornerPos(bottom: 240, right: 40, isRight: true, isBottom: true),
    ];
    return positions
        .map((p) => Positioned(
              top: p.top,
              bottom: p.bottom,
              left: p.left,
              right: p.right,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  border: Border(
                    top: !p.isBottom
                        ? const BorderSide(color: Colors.white, width: 3)
                        : BorderSide.none,
                    bottom: p.isBottom
                        ? const BorderSide(color: Colors.white, width: 3)
                        : BorderSide.none,
                    left: !p.isRight
                        ? const BorderSide(color: Colors.white, width: 3)
                        : BorderSide.none,
                    right: p.isRight
                        ? const BorderSide(color: Colors.white, width: 3)
                        : BorderSide.none,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: !p.isRight && !p.isBottom
                        ? const Radius.circular(14)
                        : Radius.zero,
                    topRight: p.isRight && !p.isBottom
                        ? const Radius.circular(14)
                        : Radius.zero,
                    bottomLeft: !p.isRight && p.isBottom
                        ? const Radius.circular(14)
                        : Radius.zero,
                    bottomRight: p.isRight && p.isBottom
                        ? const Radius.circular(14)
                        : Radius.zero,
                  ),
                ),
              ),
            ))
        .toList();
  }

  Widget _glassButton({required Widget child}) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0x80000000),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }

  Widget _modeText(String text, {bool active = false}) {
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: active
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.green, width: 2)),
            )
          : null,
      child: Text(
        text,
        style: AppText.body(
          size: 12,
          weight: FontWeight.w700,
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.6),
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _CornerPos {
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final bool isRight;
  final bool isBottom;

  const _CornerPos({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.isRight,
    required this.isBottom,
  });
}

// ─── Scanning ──────────────────────────────────────────────
class PhotoScanningScreen extends StatefulWidget {
  final VoidCallback onDone;
  const PhotoScanningScreen({super.key, required this.onDone});

  @override
  State<PhotoScanningScreen> createState() => _PhotoScanningScreenState();
}

class _PhotoScanningScreenState extends State<PhotoScanningScreen>
    with TickerProviderStateMixin {
  late AnimationController _scan;
  int _stepIdx = 0;

  static const _steps = [
    'Analyzing image…',
    'Identifying ingredients…',
    'Estimating portions…',
    'Calculating nutrition…',
  ];

  @override
  void initState() {
    super.initState();
    _scan = AnimationController(
        duration: const Duration(milliseconds: 1800), vsync: this)
      ..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _tickStep();
    });

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) widget.onDone();
    });
  }

  void _tickStep() {
    if (!mounted) return;
    setState(() => _stepIdx = (_stepIdx + 1) % _steps.length);
    Future.delayed(const Duration(milliseconds: 600), _tickStep);
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0908),
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 0.9,
                colors: [Color(0x993A2E1E), Color(0xFF0A0908)],
                stops: [0, 0.7],
              ),
            ),
          ),
          Center(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.35),
                BlendMode.darken,
              ),
              child: Container(
                width: 280,
                height: 280,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xFFF5EFE2), Color(0xFFE8DFC8)],
                    stops: [0, 0.8],
                  ),
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _scan,
            builder: (_, __) {
              return Positioned(
                top: 180 + (MediaQuery.of(context).size.height * 0.4 * _scan.value),
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.green,
                        Colors.transparent
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.green,
                          blurRadius: 24,
                          spreadRadius: 1),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xE6000000), Colors.transparent],
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x332F9E44),
                      border: Border.all(color: const Color(0x802F9E44)),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, size: 14, color: AppColors.green),
                        const SizedBox(width: 8),
                        Text(appName.toUpperCase(),
                            style: AppText.body(
                                size: 11,
                                weight: FontWeight.w700,
                                color: AppColors.green,
                                letterSpacing: 0.8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(_steps[_stepIdx],
                      style: AppText.display(
                          size: 24,
                          weight: FontWeight.w600,
                          letterSpacing: -0.4,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Results ──────────────────────────────────────────────
class _DetectedItem {
  final int id;
  final String name;
  final String qty;
  final int kcal;
  final int p;
  final int c;
  final double f;
  final double conf;
  final Color color;
  final String emoji;
  final bool expanded;

  const _DetectedItem({
    required this.id,
    required this.name,
    required this.qty,
    required this.kcal,
    required this.p,
    required this.c,
    required this.f,
    required this.conf,
    required this.color,
    required this.emoji,
    this.expanded = false,
  });
}

class PhotoResultsScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSave;
  final VoidCallback onShare;

  const PhotoResultsScreen({
    super.key,
    required this.onBack,
    required this.onSave,
    required this.onShare,
  });

  @override
  State<PhotoResultsScreen> createState() => _PhotoResultsScreenState();
}

class _PhotoResultsScreenState extends State<PhotoResultsScreen> {
  String _meal = 'dinner';

  static const _items = <_DetectedItem>[
    _DetectedItem(
        id: 1,
        name: 'Grilled Salmon',
        qty: '140g',
        kcal: 292,
        p: 30,
        c: 0,
        f: 17,
        conf: 0.96,
        color: Color(0xFFFFE4D4),
        emoji: '🐟',
        expanded: true),
    _DetectedItem(
        id: 2,
        name: 'Brown Rice',
        qty: '1 cup',
        kcal: 216,
        p: 5,
        c: 45,
        f: 2,
        conf: 0.88,
        color: Color(0xFFF4EBDA),
        emoji: '🍚'),
    _DetectedItem(
        id: 3,
        name: 'Steamed Broccoli',
        qty: '1 cup',
        kcal: 55,
        p: 4,
        c: 11,
        f: 0.6,
        conf: 0.92,
        color: Color(0xFFD6EFC6),
        emoji: '🥦'),
  ];

  @override
  Widget build(BuildContext context) {
    final total = _items.fold<int>(0, (s, i) => s + i.kcal);
    final totalP = _items.fold<int>(0, (s, i) => s + i.p);
    final totalC = _items.fold<int>(0, (s, i) => s + i.c);
    final totalF = _items.fold<double>(0, (s, i) => s + i.f).round();

    return Container(
      color: AppColors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero strip
          SizedBox(
            height: 220,
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.1),
                      radius: 0.9,
                      colors: [
                        Color(0xFFC9BDA0),
                        Color(0xFF4A3E2A),
                        Color(0xFF1B1A17)
                      ],
                      stops: [0, 0.7, 1],
                    ),
                  ),
                ),
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, 40),
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Color(0xFFF5EFE2), Color(0xFFE8DFC8)],
                          stops: [0, 0.8],
                        ),
                        boxShadow: [
                          BoxShadow(
                              color: Color(0x4D000000),
                              offset: Offset(0, 20),
                              blurRadius: 40),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 56,
                  left: 20,
                  child: GestureDetector(
                    onTap: widget.onBack,
                    child: _glassCircle(child: const Icon(Icons.chevron_left, color: Colors.white)),
                  ),
                ),
                Positioned(
                  top: 56,
                  right: 20,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0x26FFFFFF),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit, size: 14, color: Colors.white),
                            const SizedBox(width: 6),
                            Text('Retake',
                                style: AppText.body(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 56,
                  right: 98,
                  child: GestureDetector(
                    onTap: widget.onShare,
                    child: _glassCircle(child: const Icon(Icons.share, color: Colors.white, size: 16)),
                  ),
                ),
                Positioned(
                  top: 110,
                  left: 20,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.green.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.white, size: 12),
                        const SizedBox(width: 6),
                        Text('3 ITEMS DETECTED',
                            style: AppText.body(
                                size: 11,
                                weight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.3)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Summary card overlap
          Transform.translate(
            offset: const Offset(0, -40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppCard(
                tint: true,
                shadows: AppShadows.lg,
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MEAL TOTAL',
                              style: AppText.caption(letterSpacing: 0.8)),
                          const SizedBox(height: 4),
                          RichText(
                            text: TextSpan(
                              style: AppText.display(
                                  size: 44,
                                  weight: FontWeight.w600,
                                  letterSpacing: -1.2,
                                  height: 1,
                                  color: AppColors.greenDeep),
                              children: [
                                TextSpan(text: '$total'),
                                TextSpan(
                                  text: ' kcal',
                                  style: AppText.body(
                                      size: 16,
                                      weight: FontWeight.w500,
                                      color: AppColors.ink3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            MacroPill(color: AppColors.protein, value: totalP, label: 'P'),
                            MacroPill(color: AppColors.carbs, value: totalC, label: 'C'),
                            MacroPill(color: AppColors.fat, value: totalF, label: 'F'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('AI detected',
                            style: AppText.body(size: 15, weight: FontWeight.w700)),
                      ),
                      GestureDetector(
                        onTap: () {},
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add, size: 14, color: AppColors.greenDeep),
                            const SizedBox(width: 3),
                            Text('Add item',
                                style: AppText.body(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: AppColors.greenDeep)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ..._items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DetectedItemCard(item: item),
                    )),
                const SizedBox(height: 16),
                Text('ADD TO MEAL',
                    style: AppText.caption(letterSpacing: 0.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    {'id': 'breakfast', 'emoji': '☀️', 'label': 'Breakfast'},
                    {'id': 'lunch', 'emoji': '🥗', 'label': 'Lunch'},
                    {'id': 'snack', 'emoji': '🍎', 'label': 'Snack'},
                    {'id': 'dinner', 'emoji': '🌙', 'label': 'Dinner'},
                  ]
                      .map((m) => AppChip(
                            active: _meal == m['id'],
                            onTap: () => setState(() => _meal = m['id']!),
                            child: Text('${m['emoji']} ${m['label']}'),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🤔', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: AppText.body(
                                size: 13,
                                weight: FontWeight.w500,
                                color: AppColors.warning,
                                height: 1.4),
                            children: [
                              TextSpan(
                                text: 'Rice portion looks 88% sure.',
                                style: AppText.body(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: AppColors.warning),
                              ),
                              const TextSpan(
                                  text:
                                      ' Tap it to adjust — the more you correct, the smarter $appName gets.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: AppButton(
              variant: ButtonVariant.green,
              size: ButtonSize.lg,
              fullWidth: true,
              onPressed: widget.onSave,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check, size: 20, color: Colors.white),
                  const SizedBox(width: 8),
                  Text('Log $total kcal to $_meal'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCircle({required Widget child}) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0x80000000),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _DetectedItemCard extends StatelessWidget {
  final _DetectedItem item;
  const _DetectedItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration:
                    BoxDecoration(color: item.color, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text(item.emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(item.name,
                              style: AppText.body(size: 15, weight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 6),
                        AppTag(
                          text: '${(item.conf * 100).round()}%',
                          color: item.conf > 0.9 ? TagColor.green : TagColor.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${item.qty} · P ${item.p}g · C ${item.c}g · F ${item.f}g',
                        style: AppText.body(size: 12, color: AppColors.ink3)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${item.kcal}',
                      style: AppText.num(size: 17, weight: FontWeight.w700)),
                  Text('KCAL',
                      style: AppText.caption(
                          size: 10, color: AppColors.ink3, letterSpacing: 0.6)),
                ],
              ),
            ],
          ),
          if (item.expanded) ...[
            const SizedBox(height: 12),
            Container(
              decoration: const BoxDecoration(
                border: Border(
                    top: BorderSide(color: AppColors.line, style: BorderStyle.solid)),
              ),
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Text('Portion',
                      style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.ink3)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.green,
                        inactiveTrackColor: AppColors.bgSoft,
                        thumbColor: AppColors.green,
                      ),
                      child: Slider(
                        min: 0.5,
                        max: 3,
                        divisions: 10,
                        value: 1,
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.bgSoft,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text('1 serving',
                        style: AppText.body(size: 12, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
