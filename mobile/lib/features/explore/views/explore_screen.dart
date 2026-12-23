import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/paginated.dart';
import '../../../core/models/property.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/endpoints/properties_api.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/enum_labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../property/widgets/property_card.dart';

/// Explore, styled after Wizzo's Browse screen: title + item count app bar,
/// category chips, Sort/Filter controls, expandable price filter and the full
/// two-column property grid.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  ListingType? _listing;
  PropertyType? _type;
  SortOption _sort = SortOption.newest;
  bool _showFilters = false;
  num? _minPrice;
  num? _maxPrice;
  int? _total;

  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  int get _filterKey =>
      Object.hash(_listing, _type, _sort, _minPrice, _maxPrice);

  void _setCategory({ListingType? listing, PropertyType? type}) {
    setState(() {
      _listing = listing;
      _type = type;
    });
  }

  void _applyPriceFilters() {
    setState(() {
      _minPrice = num.tryParse(_minController.text.trim());
      _maxPrice = num.tryParse(_maxController.text.trim());
    });
  }

  void _clearFilters() {
    _minController.clear();
    _maxController.clear();
    setState(() {
      _minPrice = null;
      _maxPrice = null;
      _listing = null;
      _type = null;
    });
  }

  void _pickSort() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              title: Text(
                AppLocalizations.of(context).searchSortBy,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            for (final SortOption option in SortOption.values)
              RadioListTile<SortOption>(
                value: option,
                groupValue: _sort,
                activeColor: AppColors.accent,
                title: Text(option.label(AppLocalizations.of(context))),
                onChanged: (SortOption? value) {
                  setState(() => _sort = value ?? SortOption.newest);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.navExplore,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            Text(
              _total == null
                  ? l10n.homeAllProperties
                  : l10n.searchResultsCount(_total!),
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              children: <Widget>[
                _CategoryChip(
                  label: l10n.commonAll,
                  selected: _listing == null && _type == null,
                  onTap: () => _setCategory(),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.propertyForSale,
                    selected: _listing == ListingType.sale && _type == null,
                    onTap: () => _setCategory(listing: ListingType.sale),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.propertyForRent,
                    selected: _listing == ListingType.rent && _type == null,
                    onTap: () => _setCategory(listing: ListingType.rent),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.tilesLand,
                    selected: _type == PropertyType.land,
                    onTap: () => _setCategory(type: PropertyType.land),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.tilesCommercial,
                    selected: _type == PropertyType.commercial,
                    onTap: () => _setCategory(type: PropertyType.commercial),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.tilesApartments,
                    selected: _type == PropertyType.apartment,
                    onTap: () => _setCategory(type: PropertyType.apartment),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.tilesVillas,
                    selected: _type == PropertyType.villa,
                    onTap: () => _setCategory(type: PropertyType.villa),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: l10n.tilesHouses,
                    selected: _type == PropertyType.house,
                    onTap: () => _setCategory(type: PropertyType.house),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: <Widget>[
                _SortChip(
                  label: l10n.searchSortBy,
                  icon: Icons.swap_vert,
                  onTap: _pickSort,
                ),
                const SizedBox(width: 10),
                _SortChip(
                  label: l10n.filterTitle,
                  icon: Icons.tune,
                  onTap: () => setState(() => _showFilters = !_showFilters),
                ),
                const Spacer(),
                Text(
                  _sort.label(l10n),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (_showFilters)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                  color: p.field,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.filterPriceRange,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _minController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.filterMinPrice,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('–'),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _maxController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.filterMaxPrice,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        TextButton(
                          onPressed: _clearFilters,
                          child: Text(l10n.filterClearAll),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.onAccent,
                          ),
                          onPressed: _applyPriceFilters,
                          child: Text(l10n.commonApply),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: PropertyFeed(
              key: ValueKey<int>(_filterKey),
              emptyWidget: AppEmptyState(
                icon: Icons.search_off_rounded,
                title: l10n.searchNoResults,
                actionLabel: l10n.filterClearAll,
                onAction: _clearFilters,
              ),
              builder: (int page) async {
                final Paginated<PropertySummary> result = await ref
                    .read(apiClientProvider)
                    .properties
                    .list(
                      PropertyQuery(
                        listingType: _listing,
                        propertyType: _type,
                        sort: _sort,
                        minPrice: _minPrice,
                        maxPrice: _maxPrice,
                        page: page,
                      ),
                    );
                if (page == 1) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _total = result.meta.total);
                  });
                }
                return result.items;
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.tileNavy,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.22),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.85),
            fontSize: 11,
            height: 1.15,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.tileNavy,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
