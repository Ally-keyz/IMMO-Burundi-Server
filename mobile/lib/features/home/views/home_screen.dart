import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/models/agent.dart';
import '../../../core/models/paginated.dart';
import '../../../core/models/property.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/endpoints/properties_api.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../property/widgets/property_card.dart';
import '../../settings/data/preferences_controller.dart';

final featuredShelfProvider = FutureProvider<List<PropertySummary>>(
  (Ref ref) => ref.read(apiClientProvider).properties.featured(limit: 8),
);

final recentShelfProvider = FutureProvider<List<PropertySummary>>(
  (Ref ref) => ref.read(apiClientProvider).properties.recent(limit: 8),
);

final allPropertiesProvider = FutureProvider<List<PropertySummary>>(
  (Ref ref) => ref
      .read(apiClientProvider)
      .properties
      .list(const PropertyQuery(page: 1, pageSize: 20))
      .then((Paginated<PropertySummary> page) => page.items),
);

final topAgentsProvider = FutureProvider<List<AgentSummary>>(
  (Ref ref) => ref
      .read(apiClientProvider)
      .agents
      .list(pageSize: 8, topOnly: true)
      .then((Paginated<AgentSummary> page) => page.items),
);

final notificationsUnreadProvider = FutureProvider<int>(
  (Ref ref) => ref.read(apiClientProvider).notifications.unreadCount(),
);

/// Home, laid out after Wizzo Market: compact logo/city/search app bar,
/// category chips, recent rail, featured carousel, 2-column For You grid, top
/// agents rail, CTA and the floating chat button.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final int unread = ref.watch(notificationsUnreadProvider).valueOrNull ?? 0;
    final bool dark = theme.brightness == Brightness.dark;

    final List<PropertySummary> featured =
        ref.watch(featuredShelfProvider).valueOrNull ??
        const <PropertySummary>[];
    final AsyncValue<List<PropertySummary>> recent = ref.watch(
      recentShelfProvider,
    );
    final AsyncValue<List<PropertySummary>> all = ref.watch(
      allPropertiesProvider,
    );
    final List<AgentSummary> agents =
        ref.watch(topAgentsProvider).valueOrNull ?? const <AgentSummary>[];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 104,
        toolbarHeight: 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              dark
                  ? 'assets/images/logo-crop-light.png'
                  : 'assets/images/logo-crop.png',
              height: 40,
              fit: BoxFit.contain,
            ),
          ),
        ),
        titleSpacing: 6,
        title: _HomeSearchField(onTap: () => context.push('/home/search')),
        actions: <Widget>[
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => context.push('/you/settings/notifications'),
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: AppColors.accent,
              textColor: AppColors.onAccent,
              label: Text(
                unread > 99 ? '99+' : '$unread',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Icon(Icons.notifications_none),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => Future.wait<void>(<Future<void>>[
          ref.refresh(featuredShelfProvider.future),
          ref.refresh(recentShelfProvider.future),
          ref.refresh(allPropertiesProvider.future),
          ref.refresh(topAgentsProvider.future),
        ]),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            const SliverToBoxAdapter(child: _HomeCategoriesRail()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  l10n.homeTagline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _RecentRail(recent: recent)),
            SliverToBoxAdapter(child: _FeaturedCarousel(featured: featured)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: _SectionHeader(
                  title: l10n.homeForYou,
                  actionLabel: l10n.commonViewAll,
                  onAction: () => context.push('/home/search'),
                ),
              ),
            ),
            if (all.isLoading && all.valueOrNull == null)
              const SliverToBoxAdapter(child: PropertyGridSkeleton())
            else if (all.hasError && all.valueOrNull == null)
              SliverToBoxAdapter(
                child: AppErrorState(
                  error: all.error!,
                  onRetry: () => ref.invalidate(allPropertiesProvider),
                ),
              )
            else
              SliverPropertyGrid(
                products: all.valueOrNull ?? const <PropertySummary>[],
              ),
            if (agents.isNotEmpty)
              SliverToBoxAdapter(child: _TopAgentsRail(agents: agents)),
            const SliverToBoxAdapter(child: _CommunityCta()),
            const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        ),
      ),
    );
  }
}

class _HomeSearchField extends StatelessWidget {
  const _HomeSearchField({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.heroSearchPlaceholder,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.search, size: 18, color: p.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.heroSearchPlaceholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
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

class _HomeCategoriesRail extends ConsumerWidget {
  const _HomeCategoriesRail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<PropertySummary> featured =
        ref.watch(featuredShelfProvider).valueOrNull ??
        const <PropertySummary>[];
    final List<String> photos = <String>[
      for (final PropertySummary property in featured)
        if (property.coverUrl.isNotEmpty) property.coverUrl,
    ];
    int photoIndex = 0;
    String nextPhoto() {
      if (photos.isEmpty) return '';
      final String url = photos[photoIndex % photos.length];
      photoIndex += 1;
      return url;
    }

    final List<
      ({
        String label,
        IconData icon,
        Color background,
        Color foreground,
        String route,
      })
    >
    tiles =
        <
          ({
            String label,
            IconData icon,
            Color background,
            Color foreground,
            String route,
          })
        >[
          (
            label: l10n.homeForYou,
            icon: Icons.star_outline_rounded,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/home/search',
          ),
          (
            label: l10n.homeSaved,
            icon: Icons.favorite_border_rounded,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/saved',
          ),
          (
            label: l10n.navFeatured,
            icon: Icons.workspace_premium_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/featured',
          ),
          (
            label: l10n.tilesApartments,
            icon: Icons.apartment_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/-apartment',
          ),
          (
            label: l10n.tilesHouses,
            icon: Icons.home_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/-house',
          ),
          (
            label: l10n.tilesVillas,
            icon: Icons.villa_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/-villa',
          ),
          (
            label: l10n.tilesLand,
            icon: Icons.landscape_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/-land',
          ),
          (
            label: l10n.tilesCommercial,
            icon: Icons.storefront_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/-commercial',
          ),
          (
            label: l10n.tilesRentals,
            icon: Icons.key_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/rent',
          ),
          (
            label: l10n.tilesForSale,
            icon: Icons.sell_outlined,
            background: AppColors.tileNavy,
            foreground: Colors.white,
            route: '/explore/category/sale',
          ),
        ];
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final tile = tiles[index];
          final String photo = nextPhoto();
          return _FilterTile(
            label: tile.label,
            icon: tile.icon,
            background: tile.background,
            foreground: tile.foreground,
            imageUrl: photo.isEmpty ? null : photo,
            onTap: () => context.push(tile.route),
          );
        },
      ),
    );
  }
}

class _FilterTile extends StatelessWidget {
  const _FilterTile({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.imageUrl,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return SizedBox(
      width: 148,
      child: Material(
        color: background,
        borderRadius: AppRadii.brSm,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (hasImage)
                ExcludeSemantics(
                  child: AppImage(url: imageUrl, fit: BoxFit.cover),
                ),
              if (hasImage)
                ColoredBox(color: background.withValues(alpha: 0.58)),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(icon, size: 16, color: foreground),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  actionLabel!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: p.textSecondary),
              ],
            ),
          ),
      ],
    );
  }
}

class _RecentRail extends StatelessWidget {
  const _RecentRail({required this.recent});

  final AsyncValue<List<PropertySummary>> recent;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<PropertySummary> items =
        recent.valueOrNull ?? const <PropertySummary>[];
    if (items.isEmpty && !recent.isLoading) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.homeRecent,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => context.push('/home/search'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.commonViewAll,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 320,
            child: items.isEmpty
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, _) => const SizedBox(
                      width: 156,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          AspectRatio(
                            aspectRatio: 3 / 4,
                            child: ShimmerBox(radius: 8),
                          ),
                          SizedBox(height: 10),
                          ShimmerBox(width: 100, height: 16),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (BuildContext context, int i) => SizedBox(
                      width: 156,
                      child: PropertyCard(property: items[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Auto-advancing featured carousel, matching Wizzo's deals banner.
class _FeaturedCarousel extends ConsumerStatefulWidget {
  const _FeaturedCarousel({required this.featured});

  final List<PropertySummary> featured;

  @override
  ConsumerState<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends ConsumerState<_FeaturedCarousel> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _advance());
  }

  void _advance() {
    if (!mounted || !_controller.hasClients) return;
    final int count = widget.featured.length;
    if (count <= 1) return;
    _controller.animateToPage(
      (_current + 1) % count,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<PropertySummary> items = widget.featured;
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _SectionHeader(
              title: l10n.homeFeatured,
              actionLabel: l10n.commonViewAll,
              onAction: () => context.push('/explore/category/featured'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: PageView.builder(
              controller: _controller,
              itemCount: items.length,
              onPageChanged: (int i) {
                setState(() => _current = i);
                _restart();
              },
              itemBuilder: (BuildContext context, int i) {
                final PropertySummary p = items[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () => context.push('/property/${p.id}'),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          AppImage(url: p.coverUrl, fit: BoxFit.cover),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  Colors.black.withValues(alpha: 0.05),
                                  Colors.black.withValues(alpha: 0.72),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    l10n.navFeatured,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.onAccent,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  p.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.location_on,
                                      size: 13,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: Text(
                                        p.location.formatted,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: Colors.white70),
                                      ),
                                    ),
                                    Text(
                                      Formatters(l10n.localeName).price(
                                        p.price.amount,
                                        p.price.currency,
                                        ref.watch(preferencesProvider).currency,
                                        AppConfig.fallbackUsdToBif,
                                      ),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (items.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                children: List<Widget>.generate(items.length, (int i) {
                  final bool active = i == _current;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: active ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.accent
                          : AppPalette.of(context).border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopAgentsRail extends StatelessWidget {
  const _TopAgentsRail({required this.agents});

  final List<AgentSummary> agents;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: _SectionHeader(title: l10n.navAgents),
        ),
        SizedBox(
          height: 118,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: agents.length,
            itemBuilder: (BuildContext context, int i) {
              final AgentSummary agent = agents[i];
              return Padding(
                padding: const EdgeInsets.only(right: 18),
                child: GestureDetector(
                  onTap: () => context.push('/agent/${agent.id}'),
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: p.field,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AppImage(url: agent.photoUrl, fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (agent.topAgent) ...<Widget>[
                            const Icon(
                              Icons.verified,
                              size: 12,
                              color: AppColors.brand,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            agent.displayName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CommunityCta extends StatelessWidget {
  const _CommunityCta();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Material(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => launchUrl(
            AppConfig.sitePath('agents'),
            mode: LaunchMode.externalApplication,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.support_agent_outlined,
                  color: AppColors.onAccent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.propertyContactAgent,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.onAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l10n.homeStep4Desc,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.onAccent.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.navigate_next, color: AppColors.onAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
