import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../branding.dart';
import '../models/meal_record.dart';
import '../services/coach_service.dart';
import '../services/meal_service.dart';
import '../services/profile_service.dart';
import '../services/water_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'mascot.dart';
import 'primitives.dart';

/// Full-height modal sheet ("Ask Cal Pal"). Holds an in-memory chat transcript
/// for the lifetime of the sheet — closing it clears history by design.
class CoachChatSheet extends ConsumerStatefulWidget {
  /// If non-null, the input is pre-filled with this text on open. The user
  /// can edit or just tap send.
  final String? initialPrompt;

  const CoachChatSheet({super.key, this.initialPrompt});

  @override
  ConsumerState<CoachChatSheet> createState() => _CoachChatSheetState();
}

enum _Role { user, assistant, error }

class _ChatMessage {
  final _Role role;
  final String text;
  final List<String> suggestions;
  const _ChatMessage({
    required this.role,
    required this.text,
    this.suggestions = const [],
  });
}

class _CoachChatSheetState extends ConsumerState<CoachChatSheet> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focus = FocusNode();
  final List<_ChatMessage> _messages = [];
  bool _inFlight = false;
  String? _lastQuestion; // for retry

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      _controller.text = widget.initialPrompt!;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    // Defer to next frame so the new bubble is laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? overrideText]) async {
    if (_inFlight) return;
    final text = (overrideText ?? _controller.text).trim();
    if (text.isEmpty) return;

    _controller.clear();
    setState(() {
      _messages.add(_ChatMessage(role: _Role.user, text: text));
      _inFlight = true;
      _lastQuestion = text;
    });
    _scrollToEnd();

    try {
      final svc = ref.read(coachServiceProvider);

      // Pull current daily context from existing providers; default gracefully
      // when something hasn't loaded yet.
      final meals = ref.read(todayMealsProvider).maybeWhen(
            data: (d) => d,
            orElse: () => const <MealRecord>[],
          );
      final waterMl = ref.read(todayWaterProvider).maybeWhen(
            data: (d) => d.totalMl,
            orElse: () => 0,
          );
      final user = ref.read(currentUserProvider).maybeWhen(
            data: (u) => u,
            orElse: () => null,
          );

      final todayCalories = meals.fold<int>(0, (s, m) => s + m.caloriesKcal);
      final todayProtein = meals.fold<double>(0, (s, m) => s + m.proteinG);
      final todayCarbs = meals.fold<double>(0, (s, m) => s + m.carbsG);
      final todayFat = meals.fold<double>(0, (s, m) => s + m.fatG);

      final recent = meals
          .take(10)
          .map((m) => CoachMealContext(
                mealType: m.mealType,
                dishName: m.dishName,
                caloriesKcal: m.caloriesKcal,
                proteinG: m.proteinG,
                carbsG: m.carbsG,
                fatG: m.fatG,
              ))
          .toList(growable: false);

      final answer = await svc.ask(
        question: text,
        todayCalories: todayCalories,
        todayProteinG: todayProtein,
        todayCarbsG: todayCarbs,
        todayFatG: todayFat,
        todayWaterMl: waterMl,
        targetCalories: user?.targetCaloriesKcal,
        targetProteinG: user?.targetProteinG,
        targetCarbsG: user?.targetCarbsG,
        targetFatG: user?.targetFatG,
        targetWaterMl: user?.targetWaterMl,
        recentMeals: recent,
      );

      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(
          role: _Role.assistant,
          text: answer.answer,
          suggestions: answer.suggestions,
        ));
        _inFlight = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(role: _Role.error, text: e.toString()));
        _inFlight = false;
      });
      _scrollToEnd();
    }
  }

  void _retry() {
    if (_lastQuestion == null) return;
    // Drop the trailing error bubble so the retry doesn't visually pile up.
    if (_messages.isNotEmpty && _messages.last.role == _Role.error) {
      setState(() => _messages.removeLast());
    }
    _send(_lastQuestion);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final height = mq.size.height * 0.9;

    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(
          children: [
            _Header(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: _messages.isEmpty
                  ? const _EmptyState()
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: _messages.length + (_inFlight ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _messages.length && _inFlight) {
                          return const _ThinkingBubble();
                        }
                        final msg = _messages[i];
                        final isLast = i == _messages.length - 1;
                        return _MessageBubble(
                          message: msg,
                          showSuggestions: isLast && !_inFlight,
                          onSuggestionTap: (s) => _send(s),
                          onRetry: _retry,
                        );
                      },
                    ),
            ),
            _InputRow(
              controller: _controller,
              focusNode: _focus,
              enabled: !_inFlight,
              onSend: () => _send(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.lineStrong,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.greenSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text('🥑', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ask $appName',
                        style: AppText.display(
                            size: 18,
                            weight: FontWeight.w700,
                            letterSpacing: -0.3)),
                    Text('Your nutrition buddy',
                        style: AppText.body(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AppColors.ink3)),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 22, color: AppColors.ink2),
                splashRadius: 22,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final samples = const [
      'How can I hit my protein goal today?',
      'Suggest a 400 kcal dinner',
      'Am I on track this week?',
      "What's a healthy Vietnamese snack?",
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Mascot(size: 80, mood: MascotMood.curious),
          const SizedBox(height: 14),
          Text('What can I help with?',
              style: AppText.display(
                  size: 22, weight: FontWeight.w700, letterSpacing: -0.4)),
          const SizedBox(height: 4),
          Text(
            'I know your day — calories, macros, meals, water — and can suggest what to eat next.',
            style: AppText.body(
                size: 14,
                weight: FontWeight.w500,
                color: AppColors.ink3,
                height: 1.4),
          ),
          const SizedBox(height: 18),
          Text('Quick prompts',
              style: AppText.caption(letterSpacing: 0.8)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: samples
                .map((s) => _QuickPrompt(text: s))
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _QuickPrompt extends StatelessWidget {
  final String text;
  const _QuickPrompt({required this.text});

  @override
  Widget build(BuildContext context) {
    final state =
        context.findAncestorStateOfType<_CoachChatSheetState>();
    return AppChip(
      onTap: () => state?._send(text),
      child: Text(text),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;
  final bool showSuggestions;
  final ValueChanged<String> onSuggestionTap;
  final VoidCallback onRetry;

  const _MessageBubble({
    required this.message,
    required this.showSuggestions,
    required this.onSuggestionTap,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    switch (message.role) {
      case _Role.user:
        return Padding(
          padding: const EdgeInsets.only(top: 10, left: 40),
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(4),
                ),
                boxShadow: AppShadows.xs,
              ),
              child: Text(
                message.text,
                style: AppText.body(
                    size: 14,
                    weight: FontWeight.w500,
                    color: Colors.white,
                    height: 1.35),
              ),
            ),
          ),
        );

      case _Role.assistant:
        return Padding(
          padding: const EdgeInsets.only(top: 10, right: 30),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(top: 2),
                decoration: const BoxDecoration(
                  color: AppColors.greenSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text('🥑', style: TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(18),
                        ),
                        border: Border.all(color: AppColors.line),
                        boxShadow: AppShadows.xs,
                      ),
                      child: Text(
                        message.text,
                        style: AppText.body(
                            size: 14,
                            weight: FontWeight.w500,
                            color: AppColors.ink,
                            height: 1.4),
                      ),
                    ),
                    if (showSuggestions && message.suggestions.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      // Suggestions can be long sentences; render them as a
                      // vertical stack of full-width chips with wrappable text
                      // so a long Vietnamese-dishes question doesn't overflow.
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: message.suggestions
                            .map((s) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: AppChip(
                                    onTap: () => onSuggestionTap(s),
                                    child: Text(
                                      s,
                                      softWrap: true,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ))
                            .toList(growable: false),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );

      case _Role.error:
        return Padding(
          padding: const EdgeInsets.only(top: 10, right: 30),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(top: 2),
                decoration: const BoxDecoration(
                  color: AppColors.dangerSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.error_outline,
                    size: 16, color: AppColors.danger),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(18),
                        ),
                        border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        "Couldn't get an answer.\n${message.text}",
                        style: AppText.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: AppColors.danger,
                            height: 1.35),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppChip(
                      onTap: onRetry,
                      icon: const Icon(Icons.refresh,
                          size: 14, color: AppColors.ink2),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// "Cal Pal is thinking…" placeholder. Three dots fade in/out on a 1.2s loop.
class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble();

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble> {
  Timer? _t;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (!mounted) return;
      setState(() => _step = (_step + 1) % 3);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, right: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: AppColors.greenSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('🥑', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: AppColors.line),
              boxShadow: AppShadows.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$appName is thinking',
                    style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.ink3)),
                const SizedBox(width: 4),
                for (int i = 0; i < 3; i++)
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 280),
                    opacity: _step == i ? 1.0 : 0.25,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Text('•',
                          style: AppText.body(
                              size: 16,
                              weight: FontWeight.w700,
                              color: AppColors.ink3)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final VoidCallback onSend;

  const _InputRow({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.line),
            boxShadow: AppShadows.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: AppColors.ink),
                  decoration: InputDecoration(
                    hintText: 'Ask anything…',
                    hintStyle: AppText.body(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.ink3),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: enabled ? onSend : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: enabled ? AppColors.green : AppColors.lineStrong,
                    shape: BoxShape.circle,
                    boxShadow: enabled ? AppShadows.pop : const [],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.arrow_upward_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
