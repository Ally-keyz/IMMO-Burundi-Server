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
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/data/preferences_controller.dart';

/// `GET /api/agents/:id`.
///
/// Public: the channel page is reachable from a listing, from the Explore
/// directory and from Home, all of which a signed-out visitor can see.
final FutureProviderFamily<AgentSummary, String> agentDetailProvider =
    FutureProvider.family<AgentSummary, String>(
      (Ref ref, String id) => ref.read(apiClientProvider).agents.detail(id),
    );

/// The channel's listings — `GET /properties?agentId=…`.
///
/// `getAgent()` returns the agent alone, so their listings are fetched
/// separately and shown as a grid, the way a channel shows its videos.
final FutureProviderFamily<List<PropertySummary>, String>
agentPropertiesProvider = FutureProvider.family<List<PropertySummary>, String>(
  (Ref ref, String id) async {
    final Paginated<PropertySummary> page = await ref
        .read(apiClientProvider)
        .properties
        .list(PropertyQuery(agentId: id, pageSize: 24));
    return page.items;
  },
);

/// An agent's public channel page — the mobile equivalent of the site's
/// `/agents/:id` route, laid out like a YouTube channel: cover, avatar, name
/// and counts, then Listings / About tabs over the agent's work.
///
/// Call and WhatsApp are the *only* actions: the product has no follow,
/// subscribe or review endpoint, so nothing else is offered here.
class AgentDetailScreen extends ConsumerWidget {
  const AgentDetailScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AgentSummary> value = ref.watch(agentDetailProvider(id));

    return value.when(
      loading: () => const Scaffold(body: AppSkeletonList()),
      error: (Object error, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          error: error,
          onRetry: () => ref.invalidate(agentDetailProvider(id)),
        ),
      ),
      data: (AgentSummary agent) => _Channel(agent: agent),
    );
  }
}

class _Channel extends StatefulWidget {
  const _Channel({required this.agent});

  final AgentSummary agent;

  @override
  State<_Channel> createState() => _ChannelState();
}

class _ChannelState extends State<_Channel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_syncTab);
  }

  void _syncTab() {
    if (_tabs.index != _index) setState(() => _index = _tabs.index);
  }

  @override
  void dispose() {
    _tabs.removeListener(_syncTab);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    final AgentSummary agent = widget.agent;

    return Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 200,
            backgroundColor: AppColors.brand,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              titlePadding: const EdgeInsetsDirectional.only(
                start: AppSpacing.pageMargin,
                bottom: AppSpacing.md,
              ),
              title: Text(
                agent.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              background: const _Banner(),
            ),
          ),
          SliverToBoxAdapter(child: _ChannelHeader(agent: agent)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsDelegate(controller: _tabs, color: p.surface),
          ),
          if (_index == 0)
            _ListingsGrid(agentId: agent.id)
          else
            _AboutSliver(agent: agent),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.huge)),
        ],
      ),
    );
  }
}

/// The channel banner: a brand wash, since the product has no per-agent cover
/// image, with a scrim so the collapsed title stays legible.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF0066FF), Color(0xFF0A2F7A)],
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.center,
          end: Alignment.bottomCenter,
          colors: <Color>[Colors.transparent, Color(0x80000000)],
        ),
      ),
    ),
  );
}

/// Avatar, name, handle, headline stats, blurb and the call / WhatsApp actions —
/// the block that sits between the banner and the tabs.
class _ChannelHeader extends StatelessWidget {
  const _ChannelHeader({required this.agent});

  final AgentSummary agent;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final Formatters f = Formatters(l10n.localeName);
    final String? whatsapp = agent.whatsappNumber;
    final String handle = agent.agentCode.isNotEmpty ? '@${agent.agentCode}' : '';
    final String bio = agent.bio?.trim() ?? '';

    final List<String> facts = <String>[
      '${f.count(agent.totalProperties)} ${l10n.agentListings}',
      if (agent.totalSales != null)
        '${f.count(agent.totalSales!)} ${l10n.agentSold}',
      if (agent.rating != null)
        '★ ${f.count(agent.rating!)}${agent.reviewsCount == null ? '' : ' · ${l10n.agentReviews} ${f.count(agent.reviewsCount!)}'}',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.lg,
        AppSpacing.pageMargin,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppImage(
                url: agent.photoUrl,
                height: 72,
                width: 72,
                borderRadius: AppRadii.brPill,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            agent.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (agent.topAgent) ...<Widget>[
                          const SizedBox(width: AppSpacing.xs),
                          Tooltip(
                            message: l10n.propertyTopAgent,
                            child: const Icon(
                              Icons.verified_rounded,
                              size: 18,
                              color: AppColors.brand,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (agent.agencyName.isNotEmpty)
                      Text(
                        agent.agencyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: p.textSecondary),
                      ),
                    if (handle.isNotEmpty)
                      Text(
                        handle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.textTertiary,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      facts.join('  ·  '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (bio.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (agent.phone != null && agent.phone!.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: AppButton.primary(
                    label: l10n.agentCall,
                    icon: Icons.phone_outlined,
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: agent.phone)),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton.secondary(
                    label: l10n.agentWhatsapp,
                    icon: Icons.chat_bubble_outline_rounded,
                    onPressed: whatsapp == null
                        ? null
                        : () => launchUrl(
                            Uri(
                              scheme: 'https',
                              host: 'wa.me',
                              path: whatsapp,
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Pins the channel's two tabs under the header, the way YouTube pins its
/// channel tabs under the banner.
class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate({required this.controller, required this.color});

  final TabController controller;
  final Color color;

  static const double _height = 48;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    return Material(
      color: color,
      child: TabBar(
        controller: controller,
        indicatorColor: AppColors.brand,
        labelColor: AppColors.brand,
        unselectedLabelColor: p.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        tabs: <Widget>[
          Tab(text: l10n.agentListings),
          Tab(text: l10n.agentAbout),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsDelegate oldDelegate) =>
      controller != oldDelegate.controller || color != oldDelegate.color;
}

/// The agent's active listings as a two-column grid of rounded photo tiles.
class _ListingsGrid extends ConsumerWidget {
  const _ListingsGrid({required this.agentId});

  final String agentId;

  static SliverGridDelegate _delegate(BuildContext context) =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: Breakpoints.isDesktop(context) ? 3 : 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.72,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<PropertySummary>> value = ref.watch(
      agentPropertiesProvider(agentId),
    );

    return value.when(
      loading: () => SliverPadding(
        padding: AppSpacing.page,
        sliver: SliverGrid.builder(
          gridDelegate: _delegate(context),
          itemCount: 4,
          itemBuilder: (_, _) => const ShimmerBox(
            width: double.infinity,
            height: double.infinity,
            radius: AppRadii.xl,
          ),
        ),
      ),
      error: (Object error, _) => SliverFillRemaining(
        hasScrollBody: false,
        child: AppErrorState(
          error: error,
          onRetry: () => ref.invalidate(agentPropertiesProvider(agentId)),
        ),
      ),
      data: (List<PropertySummary> items) {
        if (items.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: AppEmptyState(
              title: l10n.agentEmpty,
              message: l10n.agentEmptyDesc,
              icon: Icons.home_work_outlined,
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.md,
            AppSpacing.pageMargin,
            AppSpacing.md,
          ),
          sliver: SliverGrid.builder(
            gridDelegate: _delegate(context),
            itemCount: items.length,
            itemBuilder: (BuildContext context, int i) =>
                _ListingTile(property: items[i]),
          ),
        );
      },
    );
  }
}

/// One listing thumbnail on the channel grid: a rounded photo with the price
/// and title over a scrim.
class _ListingTile extends ConsumerWidget {
  const _ListingTile({required this.property});

  final PropertySummary property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final Formatters f = Formatters(l10n.localeName);
    final PreferencesState prefs = ref.watch(preferencesProvider);
    final double rate =
        ref.watch(exchangeRateProvider).valueOrNull?.usdToBif ??
        AppConfig.fallbackUsdToBif;
    final String price = f.price(
      property.price.amount,
      property.price.currency,
      prefs.currency,
      rate,
    );

    return Semantics(
      container: true,
      button: true,
      label: '${property.title}. $price. ${property.location.formatted}',
      child: Material(
        color: p.field,
        borderRadius: AppRadii.brXl,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/property/${property.id}'),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ExcludeSemantics(
                child: AppImage(
                  url: property.coverUrl,
                  fit: BoxFit.cover,
                  borderRadius: AppRadii.brXl,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadii.brXl,
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Colors.transparent, Color(0xE6000000)],
                  ),
                ),
              ),
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: property.badges.isNew
                    ? AppBadge.semantic(
                        'orange',
                        label: l10n.badgeNew,
                        filled: true,
                      )
                    : const SizedBox.shrink(),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      price,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      property.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The About tab: the agent's details, one labelled block at a time.
class _AboutSliver extends StatelessWidget {
  const _AboutSliver({required this.agent});

  final AgentSummary agent;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final String province = agent.province?.name ?? '';
    final String bio = agent.bio?.trim() ?? '';

    final List<Widget> rows = <Widget>[
      _Info(
        label: l10n.agentAbout,
        value: bio.isEmpty ? l10n.agentNoBio : bio,
      ),
      if (agent.agencyName.isNotEmpty)
        _Info(label: l10n.agentAgency, value: agent.agencyName),
      if (province.isNotEmpty)
        _Info(label: l10n.filterProvince, value: province),
      if (agent.licenseNumber != null && agent.licenseNumber!.isNotEmpty)
        _Info(label: l10n.agentLicense, value: agent.licenseNumber!),
      if (agent.phone != null && agent.phone!.isNotEmpty)
        _Info(label: l10n.contactPhoneLabel, value: agent.phone!),
      if (agent.email != null && agent.email!.isNotEmpty)
        _Info(label: l10n.contactEmailLabel, value: agent.email!),
    ];

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.lg,
        AppSpacing.pageMargin,
        AppSpacing.md,
      ),
      sliver: SliverList.separated(
        itemCount: rows.length,
        separatorBuilder: (_, _) => Divider(height: AppSpacing.xxl, color: p.border),
        itemBuilder: (_, int i) => rows[i],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: p.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
