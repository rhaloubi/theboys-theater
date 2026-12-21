import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../state/library_controller.dart';
import '../../widgets/fields.dart';
import '../../widgets/logo.dart';
import '../../widgets/states.dart';
import '../pin/pin_setup_screen.dart';
import 'history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _colors = [
    '#e50914', '#ff2e63', '#ff8a3d', '#f5c518', '#46d369', '#00bcd4',
    '#0071eb', '#7b2ff7', '#b469ff', '#e91e63',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final a = auth.account;
    if (a == null) return const SizedBox();
    final top = MediaQuery.paddingOf(context).top;

    Widget item(int i, Widget w) => w.animate().fadeIn(delay: (50 * i).ms).slideY(begin: 0.1);

    return ListView(
      padding: EdgeInsets.fromLTRB(20, top + 20, 20, 130),
      physics: const BouncingScrollPhysics(),
      children: [
        Center(
          child: GestureDetector(
            onTap: () => _pickColor(context),
            child: Avatar(initial: a.initial, color: a.avatarColor, size: 96, ring: true),
          ),
        ).animate().scaleXY(begin: 0.7, curve: Curves.easeOutBack, duration: 500.ms),
        const SizedBox(height: 14),
        Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(a.displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.textMuted),
              onPressed: () => _rename(context),
            ),
          ]),
        ),
        Center(child: Text(a.email, style: const TextStyle(color: AppColors.textMuted))),
        if (a.isAdmin) ...[
          const SizedBox(height: 10),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(20)),
              child: const Text('ADMIN', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 11)),
            ),
          ),
        ],
        const SizedBox(height: 28),
        item(1, const _Label('Library')),
        item(2, _Tile(
          icon: Icons.history_rounded,
          title: 'Watch history',
          subtitle: 'Only visible to you',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen())),
        )),
        const SizedBox(height: 20),
        item(3, const _Label('Security')),
        item(4, _Tile(
          icon: a.hasPin ? Icons.lock_rounded : Icons.lock_open_rounded,
          iconColor: a.hasPin ? AppColors.success : null,
          title: a.hasPin ? 'PIN lock is on' : 'Set up a PIN',
          subtitle: a.hasPin ? 'Asked every time the app opens' : 'Lock your account with a 4-digit code',
          onTap: () => a.hasPin ? _pinOptions(context) : _setupPin(context),
        )),
        item(5, _Tile(
          icon: Icons.password_rounded,
          title: 'Change password',
          subtitle: 'Signs you out on other devices',
          onTap: () => _changePassword(context),
        )),
        const SizedBox(height: 20),
        item(6, Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [
              AppColors.success.withValues(alpha: 0.12),
              AppColors.surface,
            ]),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.shield_rounded, color: AppColors.success),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Private by design: your watch history, searches and list belong to this account only. '
                "Other members can't see them, and admins only manage access.",
                style: TextStyle(color: AppColors.textMuted, height: 1.45, fontSize: 13),
              ),
            ),
          ]),
        )),
        const SizedBox(height: 28),
        item(7, _Tile(
          icon: Icons.logout_rounded,
          iconColor: AppColors.pink,
          title: 'Sign out',
          onTap: () async {
            final ok = await _confirm(context, 'Sign out?', 'You will need your password to sign back in.');
            if (ok && context.mounted) {
              context.read<LibraryController>().reset();
              await context.read<AuthController>().logout();
            }
          },
        )),
      ],
    );
  }

  static Future<bool> _confirm(BuildContext context, String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body, style: const TextStyle(color: AppColors.textMuted)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.pink),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes'),
            ),
          ],
        ),
      ) ??
      false;

  static Future<void> _setupPin(BuildContext context) async {
    final pw = await askPassword(context, title: 'Confirm it\'s you', message: 'Enter your password to set a PIN.');
    if (pw == null || pw.isEmpty || !context.mounted) return;
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => PinSetupScreen(password: pw)),
    );
    if (done == true && context.mounted) showToast(context, 'PIN lock is on');
  }

  static Future<void> _pinOptions(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.pin_rounded),
            title: const Text('Change PIN'),
            onTap: () => Navigator.pop(ctx, 'change'),
          ),
          ListTile(
            leading: const Icon(Icons.no_encryption_gmailerrorred_rounded, color: AppColors.pink),
            title: const Text('Turn off PIN lock'),
            onTap: () => Navigator.pop(ctx, 'remove'),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'change') return _setupPin(context);
    if (choice == 'remove') {
      final pw = await askPassword(context, title: 'Turn off PIN', message: 'Enter your password to remove the PIN.');
      if (pw == null || pw.isEmpty || !context.mounted) return;
      try {
        await context.read<AuthController>().removePin(pw);
        if (context.mounted) showToast(context, 'PIN lock turned off');
      } on ApiException catch (e) {
        if (context.mounted) showToast(context, e.message, icon: Icons.error_outline);
      }
    }
  }

  static Future<void> _rename(BuildContext context) async {
    final auth = context.read<AuthController>();
    final ctrl = TextEditingController(text: auth.account?.displayName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Display name'),
        content: AppTextField(controller: ctrl, label: 'Name', icon: Icons.person_rounded, maxLength: 32),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.pink),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
    if (name == null || name.length < 2) return;
    try {
      await auth.updateProfile(displayName: name);
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.message, icon: Icons.error_outline);
    }
  }

  static Future<void> _pickColor(BuildContext context) async {
    final auth = context.read<AuthController>();
    final color = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Avatar colour', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: _colors
                  .map((c) => GestureDetector(
                        onTap: () => Navigator.pop(ctx, c),
                        child: Avatar(initial: auth.account!.initial, color: c, size: 52,
                            ring: c.toLowerCase() == auth.account!.avatarColor.toLowerCase()),
                      ))
                  .toList(),
            ),
          ]),
        ),
      ),
    );
    if (color == null) return;
    try {
      await auth.updateProfile(avatarColor: color);
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.message, icon: Icons.error_outline);
    }
  }

  static Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(controller: current, label: 'Current password', icon: Icons.lock_rounded, obscure: true),
          const SizedBox(height: 12),
          AppTextField(controller: next, label: 'New password (8+ chars)', icon: Icons.lock_reset_rounded, obscure: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    final cur = current.text;
    final nxt = next.text;
    current.dispose();
    next.dispose();
    if (ok != true || !context.mounted) return;
    if (nxt.length < 8) {
      showToast(context, 'New password must be at least 8 characters', icon: Icons.error_outline);
      return;
    }
    try {
      await context.read<AuthController>().changePassword(cur, nxt);
      if (context.mounted) showToast(context, 'Password updated');
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.message, icon: Icons.error_outline);
    }
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(text.toUpperCase(),
            style: const TextStyle(color: AppColors.textFaint, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.subtitle, this.onTap, this.iconColor});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.stroke)),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (iconColor ?? Colors.white).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor ?? Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(color: AppColors.textFaint, fontSize: 12.5)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textFaint),
            ]),
          ),
        ),
      ),
    );
  }
}
