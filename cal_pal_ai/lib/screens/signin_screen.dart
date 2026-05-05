import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../branding.dart';
import '../services/api_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/primitives.dart';

class SignInScreen extends StatefulWidget {
  final VoidCallback onClose;
  const SignInScreen({super.key, required this.onClose});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  bool _busy = false;
  String? _error;

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // ignore: avoid_print
      print('[SIGNIN] calling signInWithOAuth, redirectTo=$oauthRedirectUrl');
      final ok = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: oauthRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      // ignore: avoid_print
      print('[SIGNIN] signInWithOAuth returned: $ok');
    } catch (e, st) {
      // ignore: avoid_print
      print('[SIGNIN] signInWithOAuth threw: $e\n$st');
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF8EA), AppColors.bg],
          stops: [0, 0.55],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: widget.onClose,
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.chevron_left,
                          size: 26, color: AppColors.ink2),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 12, 28, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _BrandHero(animation: _bob),
                    const SizedBox(height: 32),
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: AppText.display(
                            size: 38,
                            weight: FontWeight.w600,
                            letterSpacing: -1,
                            height: 1.1),
                        children: [
                          const TextSpan(text: 'Welcome back to\n'),
                          TextSpan(
                            text: appName,
                            style: AppText.display(
                                size: 38,
                                weight: FontWeight.w700,
                                color: AppColors.greenDeep,
                                height: 1.1),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        'Pick up your streak right where you left off.',
                        textAlign: TextAlign.center,
                        style: AppText.body(
                            size: 15, color: AppColors.ink2, height: 1.5),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.fire.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                              color: AppColors.fire.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('⚠️', style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_error!,
                                  style: AppText.body(
                                      size: 13, color: AppColors.fire)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                children: [
                  AppButton(
                    variant: ButtonVariant.green,
                    size: ButtonSize.lg,
                    fullWidth: true,
                    onPressed: _busy ? null : _signInWithGoogle,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_busy)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        else
                          const Icon(Icons.login,
                              size: 18, color: Colors.white),
                        const SizedBox(width: 10),
                        Text(_busy
                            ? 'Opening Google…'
                            : 'Continue with Google'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'By continuing, you agree to our Terms & Privacy.',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.ink3,
                        height: 1.4),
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

/// The brand hero — green tile with the avocado mascot, a tilted sparkle tag,
/// and a tiny floating ring of food emojis bobbing around it. Same shape
/// language as the onboarding welcome step so signing in feels like coming
/// home rather than landing in a different app.
class _BrandHero extends StatelessWidget {
  final Animation<double> animation;
  const _BrandHero({required this.animation});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) {
          final t = animation.value; // 0..1..0
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Soft halo
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.greenSoft.withValues(alpha: 0.55),
                ),
              ),
              // Floating snack emojis (subtle parallax)
              _FloatingEmoji(
                  emoji: '🥕', dx: 80, dy: -70, t: t, phase: 0.0),
              _FloatingEmoji(
                  emoji: '🍎', dx: -82, dy: -60, t: t, phase: 0.5),
              _FloatingEmoji(
                  emoji: '🥦', dx: -70, dy: 70, t: t, phase: 0.2),
              _FloatingEmoji(
                  emoji: '🍙', dx: 78, dy: 70, t: t, phase: 0.8),
              // Brand tile
              Transform.rotate(
                angle: -6 * math.pi / 180,
                child: Container(
                  width: 124,
                  height: 124,
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 30,
                          offset: Offset(0, 16)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text('🥑', style: TextStyle(fontSize: 64)),
                ),
              ),
              // Sparkle accent
              Positioned(
                top: 18,
                right: 24,
                child: Transform.rotate(
                  angle: (12 + 4 * t) * math.pi / 180,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.fire,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 10,
                            offset: Offset(0, 6)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text('✨', style: TextStyle(fontSize: 20)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingEmoji extends StatelessWidget {
  final String emoji;
  final double dx;
  final double dy;
  final double t;
  final double phase;

  const _FloatingEmoji({
    required this.emoji,
    required this.dx,
    required this.dy,
    required this.t,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    // Each emoji bobs around its anchor point on its own phase, offset 6px
    // vertically by a sine wave so the cluster feels alive.
    final offset = 6 * math.sin((t + phase) * 2 * math.pi);
    return Positioned(
      left: 100 + dx,
      top: 100 + dy + offset,
      child: Opacity(
        opacity: 0.85,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.card,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 8,
                  offset: Offset(0, 4)),
            ],
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }
}
