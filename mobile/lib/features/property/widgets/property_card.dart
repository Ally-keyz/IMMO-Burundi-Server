import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/models/property.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../saved/data/saved_controller.dart';
import '../../settings/data/preferences_controller.dart';

const double _kGridSpacing = 12;
const double _kCardImageAspect = 3 / 4;
const double _kCardDetailsBudget = 100;
const EdgeInsets _kGridPadding = EdgeInsets.symmetric(
  horizontal: AppSpacing.pageMargin,
);

/// Property card styled after Wizzo's ProductCard: rounded portrait image with
/// a corner badge, save heart and accent action bubble; price, two-line title
/// and agent/views row underneath.
class PropertyCard extends ConsumerWidget {
  const PropertyCard({
    required this.property,
    super.key,
    this.width,
    this.onTap,
    this.showSaveButton = true,
    this.imageAspectRatio = _kCardImageAspect,
  });

  final PropertySummary property;
  final double? width;
  final VoidCallback? onTap;
  final bool showSaveButton;
  final double imageAspectRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final Formatters f = Formatters(l10n.localeName);
    final PreferencesState prefs = ref.watch(preferencesProvider);
    final double rate =
        ref.watch(exchangeRateProvider).valueOrNull?.usdToBif ??
        AppConfig.fallbackUsdToBif;

    final String agentName =
        property.agent?.agencyName.isNotEmpty == true
        ? property.agent!.agencyName
        : (property.agent?.fullName ?? 'IMMO BURUNDI');
    final String price = f.price(
      property.price.amount,
      property.price.currency,
      prefs.currency,
      rate,
    );

    Widget imageStack() => RepaintBoundary(
      child: AspectRatio(
        aspectRatio: imageAspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            AppImage(
              url: property.coverUrl,
              fit: BoxFit.cover,
              borderRadius: AppRadii.brSm,
            ),
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  property.listingType.isRental
                      ? l10n.propertyForRent
                      : l10n.propertyForSale,
                  style: const TextStyle(
                    color: AppColors.onAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (showSaveButton)
              Positioned(
                right: 8,
                top: 8,
                child: SaveButton(
                  propertyId: property.id,
                  isFavorite: property.isFavorite,
                ),
              ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Material(
                color: AppColors.accent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap ?? () => context.push('/property/${property.id}'),
                  child: const SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.onAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final Widget details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          price,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            color: AppColors.accent,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          property.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Flexible(
              child: Text(
                agentName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.textSecondary,
                ),
              ),
            ),
            if (property.agent?.topAgent ?? false) ...<Widget>[
              const SizedBox(width: 4),
              const Icon(Icons.verified, size: 12, color: AppColors.brand),
            ],
            const Spacer(),
            Icon(
              Icons.visibility_outlined,
              size: 11,
              color: p.textSecondary,
            ),
            const SizedBox(width: 2),
            Text(
              f.compactCount(property.stats.views),
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool bounded = constraints.hasBoundedHeight;
        return Semantics(
          container: true,
          button: true,
          label:
              '${property.title}. $price. ${property.location.formatted}. $agentName',
          child: GestureDetector(
            onTap: onTap ?? () => context.push('/property/${property.id}'),
            child: SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
                children: <Widget>[
                  if (bounded) Expanded(child: imageStack()) else imageStack(),
                  const SizedBox(height: 10),
                  details,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

double _cellAspectRatio({
  required double width,
  required int crossAxisCount,
  required double spacing,
  required EdgeInsets padding,
}) {
  final double available = width - padding.horizontal;
  final double cardWidth =
      (available - spacing * (crossAxisCount - 1)) / crossAxisCount;
  if (cardWidth <= 0) return 1;
  final double cellHeight = cardWidth / _kCardImageAspect + _kCardDetailsBudget;
  return cardWidth / cellHeight;
}

/// Two properties per row, like Wizzo's [ProductGrid].
class PropertyGrid extends StatelessWidget {
  const PropertyGrid({
    super.key,
    required this.products,
    this.crossAxisCount = 2,
    this.spacing = _kGridSpacing,
    this.padding = _kGridPadding,
  });

  final List<PropertySummary> products;
  final int crossAxisCount;
  final double spacing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double ratio = _cellAspectRatio(
          width: constraints.maxWidth,
          crossAxisCount: crossAxisCount,
          spacing: spacing,
          padding: padding,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            childAspectRatio: ratio,
          ),
          itemCount: products.length,
          itemBuilder: (BuildContext context, int index) =>
              PropertyCard(property: products[index]),
        );
      },
    );
  }
}

/// Sliver form of [PropertyGrid] for CustomScrollView feeds.
class SliverPropertyGrid extends StatelessWidget {
  const SliverPropertyGrid({
    super.key,
    required this.products,
    this.crossAxisCount = 2,
    this.spacing = _kGridSpacing,
    this.padding = _kGridPadding,
  });

  final List<PropertySummary> products;
  final int crossAxisCount;
  final double spacing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverLayoutBuilder(
      builder: (BuildContext context, SliverConstraints constraints) {
        final double ratio = _cellAspectRatio(
          width: constraints.crossAxisExtent,
          crossAxisCount: crossAxisCount,
          spacing: spacing,
          padding: padding,
        );
        return SliverPadding(
          padding: padding,
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              childAspectRatio: ratio,
            ),
            delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) =>
                  PropertyCard(property: products[index]),
              childCount: products.length,
            ),
          ),
        );
      },
    );
  }
}

/// Loading skeleton matching the 2-per-row PropertyGrid geometry.
class PropertyGridSkeleton extends StatelessWidget {
  const PropertyGridSkeleton({
    super.key,
    this.crossAxisCount = 2,
    this.itemCount = 6,
    this.spacing = _kGridSpacing,
    this.padding = _kGridPadding,
  });

  final int crossAxisCount;
  final int itemCount;
  final double spacing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double ratio = _cellAspectRatio(
          width: constraints.maxWidth,
          crossAxisCount: crossAxisCount,
          spacing: spacing,
          padding: padding,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            childAspectRatio: ratio,
          ),
          itemCount: itemCount,
          itemBuilder: (_, _) => const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AspectRatio(aspectRatio: _kCardImageAspect, child: ShimmerBox(radius: 8)),
              SizedBox(height: 10),
              ShimmerBox(width: 110, height: 18),
              SizedBox(height: 6),
              ShimmerBox(height: 14),
              SizedBox(height: 4),
              ShimmerBox(height: 14, width: 80),
            ],
          ),
        );
      },
    );
  }
}

/// Paginated property feed used by Explore, Saved and category pages.
class PropertyFeed extends ConsumerStatefulWidget {
  const PropertyFeed({
    required this.builder,
    super.key,
    this.padding = _kGridPadding,
    this.emptyWidget,
    this.header,
    this.footer,
  });

  final Future<List<PropertySummary>> Function(int page) builder;
  final EdgeInsetsGeometry padding;
  final Widget? emptyWidget;
  final Widget? header;
  final Widget? footer;

  @override
  ConsumerState<PropertyFeed> createState() => _PropertyFeedState();
}

class _PropertyFeedState extends ConsumerState<PropertyFeed> {
  final ScrollController _scroll = ScrollController();
  final List<PropertySummary> _items = <PropertySummary>[];
  int _page = 1;
  bool _loading = false;
  bool _done = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(1);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _loading || _done) return;
    if (_scroll.position.pixels < _scroll.position.maxScrollExtent - 500) {
      return;
    }
    _load(_page + 1);
  }

  Future<void> _load(int page) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<PropertySummary> batch = await widget.builder(page);
      if (!mounted) return;
      setState(() {
        if (page == 1) _items.clear();
        _items.addAll(batch);
        _page = page;
        _done = batch.isEmpty;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasError = _error != null && _items.isEmpty;
    final bool initialLoading = _items.isEmpty && _loading;
    final bool isEmptyState =
        _items.isEmpty && _done && !_loading && !hasError;

    Widget bodySliver;
    if (hasError) {
      bodySliver = SliverFillRemaining(
        hasScrollBody: false,
        child: AppErrorState(error: _error!, onRetry: () => _load(1)),
      );
    } else if (initialLoading) {
      bodySliver = const SliverToBoxAdapter(child: PropertyGridSkeleton());
    } else if (isEmptyState) {
      bodySliver = SliverFillRemaining(
        hasScrollBody: false,
        child: widget.emptyWidget ?? const SizedBox.shrink(),
      );
    } else {
      bodySliver = SliverPadding(
        padding: widget.padding,
        sliver: SliverLayoutBuilder(
          builder: (BuildContext context, SliverConstraints constraints) {
            final double width = constraints.crossAxisExtent;
            final int columns = width >= 840 ? 3 : 2;
            const double gap = _kGridSpacing;
            final double cardWidth = (width - gap * (columns - 1)) / columns;
            final double cardHeight =
                cardWidth / _kCardImageAspect + _kCardDetailsBudget;
            return SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: _kGridSpacing,
                crossAxisSpacing: gap,
                mainAxisExtent: cardHeight,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) {
                  if (index >= _items.length) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return PropertyCard(property: _items[index]);
                },
                childCount: _items.length + (_loading ? 1 : 0),
              ),
            );
          },
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(1),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          if (widget.header != null)
            SliverToBoxAdapter(child: widget.header!),
          bodySliver,
          if (widget.footer != null && !hasError)
            SliverToBoxAdapter(child: widget.footer!),
        ],
      ),
    );
  }
}
