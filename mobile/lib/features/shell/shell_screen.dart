import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import '../settings/data/preferences_controller.dart';

/// Bottom navigation shell modeled on Wizzo Market's five-item bar: four tab
/// destinations plus an elevated circular centre action.
class ShellScreen extends ConsumerWidget {
  const ShellScreen({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = AppPalette.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int index = shell.currentIndex;

    return Scaffold(
      body: Column(
        children: <Widget>[
          const OfflineBanner(),
          Expanded(child: shell),
        ],
      ),
      bottomNavigationBar: Container(
        color: p.surface,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: <Widget>[
                _NavItem(
                  label: l10n.navHome,
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  selected: index == 0,
                  onTap: () => shell.goBranch(0, initialLocation: index == 0),
                ),
                _CentreButton(
                  label: l10n.navExplore,
                  icon: Icons.grid_view_rounded,
                  selected: index == 1,
                  onTap: () => shell.goBranch(1, initialLocation: index == 1),
                ),
                _NavItem(
                  label: l10n.dashboardProfile,
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  selected: index == 3,
                  onTap: () => shell.goBranch(3, initialLocation: index == 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final Color color = selected ? AppColors.accent : p.textSecondary;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(selected ? activeIcon : icon, size: 24, color: color),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CentreButton extends StatelessWidget {
  const _CentreButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final Color labelColor = selected ? AppColors.accent : p.textSecondary;
    return SizedBox(
      width: 64,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: <Widget>[
          Positioned(
            top: -12,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(icon, size: 22, color: AppColors.onAccent),
              ),
            ),
          ),
          Positioned(
            bottom: 4,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: labelColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Persistent banner shown when the device has no network path.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool offline = ref.watch(isOfflineProvider).valueOrNull ?? false;
    if (!offline) return const SizedBox.shrink();

    final AppPalette p = AppPalette.of(context);
    return Material(
      color: p.field,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 16, color: p.textSecondary),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).offlineBanner,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
