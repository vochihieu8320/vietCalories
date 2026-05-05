import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/api_user.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/mascot_loader.dart';
import '../widgets/primitives.dart';

const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _formatJoined(DateTime dt) {
  final local = dt.toLocal();
  final month = _monthsShort[local.month - 1];
  return 'Joined $month ${local.day}, ${local.year}';
}

String _initialsFor(ApiUser user) {
  final source = (user.displayName != null && user.displayName!.trim().isNotEmpty)
      ? user.displayName!.trim()
      : user.email;
  if (source.isEmpty) return '?';
  return source.characters.first.toUpperCase();
}

String _truncateId(String id) {
  if (id.length <= 8) return id;
  return '${id.substring(0, 8)}…';
}

class AccountScreen extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  const AccountScreen({super.key, required this.onClose});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        top: false,
        child: userAsync.when(
          loading: () => MascotLoader.center(label: 'Loading account…'),
          error: (err, _) => _ErrorView(
            message: '$err',
            onRetry: () => ref.invalidate(currentUserProvider),
            onClose: widget.onClose,
          ),
          data: (user) => _content(context, user),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ApiUser user) {
    final displayName =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : user.email.split('@').first;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _Header(onClose: widget.onClose),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: AppCard(
            child: Row(children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                    color: AppColors.green, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(_initialsFor(user),
                    style: AppText.display(
                        size: 26,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName,
                        style:
                            AppText.body(size: 18, weight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(user.email,
                        style:
                            AppText.body(size: 13, color: AppColors.ink3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ]),
          ),
        ),
        const _SectionLabel('ACCOUNT'),
        _GroupedList(rows: [
          _GroupedRow(label: 'Email', value: user.email),
          _GroupedRow(label: 'Joined', value: _formatJoined(user.createdAt)),
          _GroupedRow(
            label: 'Member ID',
            value: _truncateId(user.id),
            tappable: true,
            onTap: () => _copyId(user.id),
          ),
        ]),
        const _SectionLabel('PREFERENCES'),
        _GroupedList(rows: [
          _GroupedRow(
            label: 'Notifications',
            trailing: Switch(
              value: _notifications,
              activeThumbColor: AppColors.green,
              onChanged: (v) => setState(() => _notifications = v),
            ),
          ),
          _GroupedRow(
              label: 'Language',
              value: 'English',
              tappable: true,
              onTap: () {}),
          _GroupedRow(
              label: 'Theme', value: 'Auto', tappable: true, onTap: () {}),
        ]),
        const _SectionLabel('DANGER ZONE'),
        _GroupedList(rows: [
          _GroupedRow(
            label: 'Sign out',
            icon: Icons.logout,
            danger: true,
            tappable: true,
            onTap: _confirmSignOut,
          ),
          _GroupedRow(
            label: 'Delete account',
            icon: Icons.delete_outline,
            danger: true,
            tappable: true,
            onTap: _confirmDelete,
          ),
        ]),
      ],
    );
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('ID copied',
          style: AppText.body(
              size: 14, weight: FontWeight.w600, color: Colors.white)),
      backgroundColor: AppColors.greenDeep,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  Future<bool> _confirm({
    required String title,
    String? body,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(title,
            style: AppText.body(size: 17, weight: FontWeight.w700)),
        content: body == null
            ? null
            : Text(body, style: AppText.body(size: 14, color: AppColors.ink2)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: AppText.body(
                    size: 14, weight: FontWeight.w600, color: AppColors.ink2)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel,
                style: AppText.body(
                    size: 14, weight: FontWeight.w600, color: confirmColor)),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<void> _confirmSignOut() async {
    final ok = await _confirm(
      title: 'Sign out?',
      confirmLabel: 'Sign out',
      confirmColor: AppColors.greenDeep,
    );
    if (!ok) return;
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    ref.invalidate(currentUserProvider);
    widget.onClose();
  }

  Future<void> _confirmDelete() async {
    final ok = await _confirm(
      title: 'Delete account?',
      body: 'This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (!ok) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Coming soon — please email support',
            style: AppText.body(
                size: 14, weight: FontWeight.w600, color: Colors.white)),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, topPad + 8, 20, 8),
      child: Row(children: [
        GestureDetector(
          onTap: onClose,
          behavior: HitTestBehavior.opaque,
          child: const Padding(
            padding: EdgeInsets.all(8),
            child:
                Icon(Icons.chevron_left, size: 28, color: AppColors.ink),
          ),
        ),
        const SizedBox(width: 4),
        Text('Account',
            style: AppText.display(size: 28, weight: FontWeight.w600)),
      ]),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
        child: Text(text,
            style: AppText.caption(
                size: 11, letterSpacing: 1, color: AppColors.ink3)),
      );
}

class _GroupedList extends StatelessWidget {
  final List<_GroupedRow> rows;
  const _GroupedList({required this.rows});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              _RowFrame(
                  row: rows[i],
                  isFirst: i == 0,
                  isLast: i == rows.length - 1),
          ],
        ),
      );
}

class _GroupedRow {
  final String label;
  final String? value;
  final IconData? icon;
  final Widget? trailing;
  final bool tappable;
  final bool danger;
  final VoidCallback? onTap;

  const _GroupedRow({
    required this.label,
    this.value,
    this.icon,
    this.trailing,
    this.tappable = false,
    this.danger = false,
    this.onTap,
  });
}

class _RowFrame extends StatelessWidget {
  final _GroupedRow row;
  final bool isFirst;
  final bool isLast;
  const _RowFrame(
      {required this.row, required this.isFirst, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: Radius.circular(isFirst ? AppRadius.md : 0),
      bottom: Radius.circular(isLast ? AppRadius.md : 0),
    );
    final bgColor = row.danger ? AppColors.dangerSoft : AppColors.card;
    final labelColor = row.danger ? AppColors.danger : AppColors.ink;
    final valueColor = row.danger ? AppColors.danger : AppColors.ink3;
    final iconColor = row.danger ? AppColors.danger : AppColors.ink2;

    Widget rowContent = Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: radius,
        border: Border(
          top: BorderSide(
              color: isFirst ? AppColors.line : Colors.transparent, width: 1),
          left: const BorderSide(color: AppColors.line, width: 1),
          right: const BorderSide(color: AppColors.line, width: 1),
          bottom: const BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      child: Row(children: [
        if (row.icon != null) ...[
          Icon(row.icon, size: 20, color: iconColor),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(row.label,
              style: AppText.body(
                  size: 15, weight: FontWeight.w600, color: labelColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
        if (row.trailing != null)
          row.trailing!
        else if (row.value != null) ...[
          Flexible(
            child: Text(row.value!,
                style: AppText.body(size: 14, color: valueColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right),
          ),
          if (row.tappable) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, size: 20, color: iconColor),
          ],
        ] else if (row.tappable)
          Icon(Icons.chevron_right, size: 20, color: iconColor),
      ]),
    );

    if (row.tappable && row.onTap != null) {
      rowContent = Material(
        color: Colors.transparent,
        child: InkWell(
            onTap: row.onTap, borderRadius: radius, child: rowContent),
      );
    }
    return rowContent;
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;
  const _ErrorView(
      {required this.message,
      required this.onRetry,
      required this.onClose});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Could not load account',
                textAlign: TextAlign.center,
                style: AppText.body(size: 17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.body(size: 13, color: AppColors.ink3)),
            const SizedBox(height: 16),
            AppButton(
                variant: ButtonVariant.green,
                size: ButtonSize.md,
                onPressed: onRetry,
                child: const Text('Retry')),
            const SizedBox(height: 8),
            AppButton(
                variant: ButtonVariant.ghost,
                size: ButtonSize.md,
                onPressed: onClose,
                child: const Text('Close')),
          ],
        ),
      );
}
