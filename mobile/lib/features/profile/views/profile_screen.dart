import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/responsive.dart';
import '../../../core/models/user.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/data/auth_controller.dart';
import '../../auth/data/auth_state.dart';
import '../data/account_provider.dart';

/// `You` tab.
///
/// Styled after the Wizzo marketplace account screen: an identity header, an
/// activity row, grouped menu cards and an end drawer for account actions. There
/// is no inbox, so this is the account hub: identity, visits, payments, saved,
/// then settings and the legal documents.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AuthState auth = ref.watch(authControllerProvider);

    if (auth is! AuthSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tabYou)),
        body: AppEmptyState(
          title: l10n.youSignedOutTitle,
          message: l10n.youSignedOutBody,
          icon: Icons.person_outline_rounded,
          actionLabel: l10n.authLogin,
          onAction: () => context.push('/auth/sign-in'),
        ),
      );
    }

    final AppUser user = auth.user;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.tabYou,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        actions: <Widget>[
          Builder(
            builder: (BuildContext context) => IconButton(
              tooltip: l10n.settingsTitle,
              onPressed: () => Scaffold.of(context).openEndDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
        ],
      ),
      endDrawer: _AccountDrawer(user: user),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(accountSummaryProvider),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: <Widget>[
            ResponsiveCenter(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.sm,
                AppSpacing.pageMargin,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _ProfileHeader(user: user),
                  if (user.needsAccountSetup) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    _SetupBanner(onTap: () => context.push('/you/edit')),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  const _AccountCounters(),
                  const SizedBox(height: AppSpacing.xxl),
                  _MenuGroup(
                    title: l10n.settingsAccount,
                    items: <_MenuRow>[
                      _MenuRow(
                        icon: Icons.favorite_border_rounded,
                        label: l10n.tabSaved,
                        onTap: () => context.go('/saved'),
                      ),
                      _MenuRow(
                        icon: Icons.calendar_month_outlined,
                        label: l10n.youMyVisits,
                        onTap: () => context.push('/you/visits'),
                      ),
                      _MenuRow(
                        icon: Icons.account_balance_wallet_outlined,
                        label: l10n.youMyPayments,
                        onTap: () => context.push('/you/payments'),
                      ),
                      _MenuRow(
                        icon: Icons.forum_outlined,
                        label: l10n.enquiriesTitle,
                        onTap: () => context.push('/you/enquiries'),
                      ),
                      _MenuRow(
                        icon: Icons.description_outlined,
                        label: l10n.applicationsTitle,
                        onTap: () => context.push('/you/applications'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _MenuGroup(
                    title: l10n.settingsGeneral,
                    items: <_MenuRow>[
                      _MenuRow(
                        icon: Icons.settings_outlined,
                        label: l10n.settingsTitle,
                        onTap: () => context.push('/you/settings'),
                      ),
                      _MenuRow(
                        icon: Icons.notifications_none_rounded,
                        label: l10n.settingsNotifications,
                        onTap: () =>
                            context.push('/you/settings/notifications'),
                      ),
                      _MenuRow(
                        icon: Icons.language_rounded,
                        label: l10n.settingsLanguage,
                        onTap: () => context.push('/you/settings/language'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _MenuGroup(
                    items: <_MenuRow>[
                      _MenuRow(
                        icon: Icons.info_outline_rounded,
                        label: l10n.aboutTitle,
                        onTap: () => context.push('/you/settings/about'),
                      ),
                      _MenuRow(
                        icon: Icons.gavel_rounded,
                        label: l10n.settingsTerms,
                        onTap: () => context.push('/you/settings/terms'),
                      ),
                      _MenuRow(
                        icon: Icons.privacy_tip_outlined,
                        label: l10n.settingsPrivacy,
                        onTap: () => context.push('/you/settings/privacy'),
                      ),
                      _MenuRow(
                        icon: Icons.cookie_outlined,
                        label: l10n.legalCookiesTitle,
                        onTap: () => context.push('/you/settings/cookies'),
                      ),
                      _MenuRow(
                        icon: Icons.verified_outlined,
                        label: l10n.legalVerificationTitle,
                        onTap: () => context.push('/you/settings/verification'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(l10n.settingsSignOut),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.4),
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

/// Identity row: square avatar, name and contact, and a shortcut to the editor.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final String contact = user.email.isNotEmpty ? user.email : user.phone;

    return Row(
      children: <Widget>[
        _Avatar(user: user),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                user.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                contact,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: p.textSecondary),
              ),
            ],
          ),
        ),
        AppIconButton(
          icon: Icons.edit_outlined,
          tooltip: AppLocalizations.of(context).youEditProfile,
          onPressed: () => context.push('/you/edit'),
        ),
      ],
    );
  }
}

/// The user's photo in a rounded square, falling back to a brand-blue tile with
/// their initial — the same shape the Wizzo account header uses.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    const double size = 64;
    final String? url = user.photoUrl;

    if (url != null && url.isNotEmpty) {
      return AppImage(
        url: url,
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(18),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      child: Text(
        user.initial,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Blue call-to-action shown while an agent's account still needs its password
/// set up. Replaces the Wizzo "deluxe" banner with the one promotion this app
/// can actually deliver on.
class _SetupBanner extends StatelessWidget {
  const _SetupBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;

    return Material(
      color: AppColors.brand,
      borderRadius: AppRadii.brXl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: <Widget>[
              const Icon(Icons.badge_outlined, color: Colors.white, size: 26),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.authSetupRemaining,
                  style: text.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Views, enquiries and favourites counts, so the tab answers "what is going on
/// with my account" without opening three subpages.
class _AccountCounters extends ConsumerWidget {
  const _AccountCounters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final AsyncValue<AccountSummary> summary = ref.watch(
      accountSummaryProvider,
    );

    return summary.maybeWhen(
      data: (AccountSummary data) => Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: AppRadii.brXl,
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: <Widget>[
            _Counter(label: l10n.accountViews, value: data.views),
            const _CounterDivider(),
            _Counter(label: l10n.accountEnquiries, value: data.enquiries),
            const _CounterDivider(),
            _Counter(label: l10n.accountSaved, value: data.saved),
          ],
        ),
      ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            '$value',
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: text.bodySmall?.copyWith(
              color: AppPalette.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterDivider extends StatelessWidget {
  const _CounterDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: AppPalette.of(context).border);
}

class _MenuRow {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// A bordered card of menu rows with an optional section title above it.
class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.items, this.title});

  final String? title;
  final List<_MenuRow> items;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              title!,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: AppRadii.brXl,
            border: Border.all(color: p.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                if (i > 0) Divider(height: 1, indent: 52, color: p.border),
                _MenuTile(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item});

  final _MenuRow item;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: <Widget>[
              Icon(item.icon, size: 20, color: p.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  item.label,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: p.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// End drawer mirroring the Wizzo account drawer: identity plus the account
/// actions that would otherwise crowd the body.
class _AccountDrawer extends ConsumerWidget {
  const _AccountDrawer({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final TextTheme text = Theme.of(context).textTheme;

    return Drawer(
      child: SafeArea(
        child: ListView(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: Row(
                children: <Widget>[
                  _Avatar(user: user),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          user.email.isNotEmpty ? user.email : user.phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            _DrawerItem(
              icon: Icons.edit_outlined,
              label: l10n.youEditProfile,
              onTap: () {
                Navigator.pop(context);
                context.push('/you/edit');
              },
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: l10n.settingsTitle,
              onTap: () {
                Navigator.pop(context);
                context.push('/you/settings');
              },
            ),
            _DrawerItem(
              icon: Icons.notifications_none_rounded,
              label: l10n.settingsNotifications,
              onTap: () {
                Navigator.pop(context);
                context.push('/you/settings/notifications');
              },
            ),
            _DrawerItem(
              icon: Icons.language_rounded,
              label: l10n.settingsLanguage,
              onTap: () {
                Navigator.pop(context);
                context.push('/you/settings/language');
              },
            ),
            Divider(height: 1, color: p.border),
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: l10n.settingsSignOut,
              color: AppColors.danger,
              onTap: () {
                Navigator.pop(context);
                ref.read(authControllerProvider.notifier).signOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    return ListTile(
      leading: Icon(icon, color: color ?? p.textSecondary),
      title: Text(label),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: p.textTertiary,
      ),
      onTap: onTap,
    );
  }
}
