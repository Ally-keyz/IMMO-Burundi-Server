import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/models/agent.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/property.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/property_map.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/data/auth_controller.dart';
import '../../saved/data/saved_controller.dart';
import '../../settings/data/preferences_controller.dart';
import '../widgets/property_actions.dart';
import '../widgets/property_card.dart';

final FutureProviderFamily<PropertyDetail, String> propertyDetailProvider =
    FutureProvider.family<PropertyDetail, String>(
      (Ref ref, String id) => ref.read(apiClientProvider).properties.detail(id),
    );

final FutureProviderFamily<List<PropertySummary>, String>
relatedPropertiesProvider =
    FutureProvider.family<List<PropertySummary>, String>(
      (Ref ref, String id) =>
          ref.read(apiClientProvider).properties.related(id),
    );

/// Property detail laid out after Wizzo Market's ProductDetailScreen:
/// full-bleed image carousel, floating round back/share buttons, badge row,
/// accent price, seller card, feature/location blocks, segmented info tabs,
/// related rail and a pinned full-width primary action bar.
class PropertyDetailScreen extends ConsumerStatefulWidget {
  const PropertyDetailScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState
    extends ConsumerState<PropertyDetailScreen> {
  final PageController _pageController = PageController();
  int _imageIndex = 0;
  bool _showQuestions = false;
  final List<({String author, String text})> _comments =
      <({String author, String text})>[];
  final TextEditingController _questionController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PropertyDetail> value = ref.watch(
      propertyDetailProvider(widget.id),
    );
    return Scaffold(
      body: value.when(
        loading: () => const _DetailSkeleton(),
        error: (Object error, _) => AppErrorState(
          error: error,
          onRetry: () => ref.invalidate(propertyDetailProvider(widget.id)),
        ),
        data: (PropertyDetail property) => _buildProperty(context, property),
      ),
    );
  }

  Widget _buildProperty(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<MediaItem> images = property.images;
    if (_imageIndex >= images.length && images.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _imageIndex < images.length) return;
        setState(() => _imageIndex = 0);
        if (_pageController.hasClients) _pageController.jumpToPage(0);
      });
    }

    return Stack(
      children: <Widget>[
        ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _imageCarousel(property, images),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 16),
                  _badgeRow(context, property),
                  const SizedBox(height: 12),
                  _priceRow(context, property),
                  const SizedBox(height: 8),
                  Text(
                    property.localizedTitle(l10n.localeName),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _metaRow(context, property),
                  const SizedBox(height: 20),
                  if (property.agent != null) _agentCard(context, property.agent!),
                  const SizedBox(height: 20),
                  _featuresBlock(context, property),
                  const SizedBox(height: 20),
                  _contactRow(context, property),
                  const SizedBox(height: 20),
                  _locationBlock(context, property),
                  const SizedBox(height: 24),
                  _infoTabs(context, property),
                  const SizedBox(height: 24),
                  Text(
                    l10n.propertySimilar,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _relatedSection(property.id),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ],
        ),
        _floatingBar(context, property),
        _bottomBar(context, property),
      ],
    );
  }

  Widget _imageCarousel(PropertyDetail property, List<MediaItem> images) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (images.isEmpty)
            AppImage(url: property.coverUrl, fit: BoxFit.cover)
          else
            PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (int i) => setState(() => _imageIndex = i),
              itemBuilder: (BuildContext context, int i) => AppImage(
                url: images[i].url,
                fit: BoxFit.cover,
              ),
            ),
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(images.length, (int i) {
                  final bool active = i == _imageIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active ? AppColors.accent : Colors.white70,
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

  Widget _badgeRow(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final bool saved = ref.watch(
      savedProvider.select((SavedState s) => s.contains(property.id)),
    );
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: p.field,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            property.listingType.isRental
                ? l10n.propertyForRent.toUpperCase()
                : l10n.propertyForSale.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (property.verification.status.isVerified)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              l10n.verificationVerified.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.onAccent,
              ),
            ),
          ),
        const Spacer(),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => _toggleFavorite(context, property, saved),
          icon: Icon(
            saved ? Icons.favorite : Icons.favorite_border,
            color: saved ? const Color(0xFFEF4444) : null,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => _share(context, property),
          icon: const Icon(Icons.share_outlined),
        ),
      ],
    );
  }

  Widget _priceRow(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PreferencesState prefs = ref.watch(preferencesProvider);
    final double rate =
        ref.watch(exchangeRateProvider).valueOrNull?.usdToBif ??
        AppConfig.fallbackUsdToBif;
    final String price = Formatters(l10n.localeName).price(
      property.price.amount,
      property.price.currency,
      prefs.currency,
      rate,
    );
    return Text(
      price,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: AppColors.accent,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _metaRow(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.bodySmall?.copyWith(
      color: p.textSecondary,
    );
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text('${property.stats.views} ${l10n.propertyViews}', style: style),
        Text('${property.stats.favorites} ${l10n.propertyFavorites}', style: style),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.location_on,
              size: 13,
              color: AppColors.brand,
            ),
            const SizedBox(width: 2),
            Text(
              property.location.formatted,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.brand,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _agentCard(BuildContext context, AgentSummary agent) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/agent/${agent.id}'),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: p.field,
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: agent.photoUrl != null
                  ? AppImage(url: agent.photoUrl, fit: BoxFit.cover)
                  : Icon(Icons.person, color: p.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          agent.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (agent.topAgent) ...<Widget>[
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.verified,
                          size: 14,
                          color: AppColors.brand,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    agent.agencyName.isNotEmpty
                        ? agent.agencyName
                        : l10n.propertyAgent,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  if (agent.rating != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          agent.rating!.toStringAsFixed(1),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                l10n.propertyContactAgent,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featuresBlock(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final Formatters f = Formatters(l10n.localeName);
    final List<({IconData icon, String label, String value})> items =
        <({IconData icon, String label, String value})>[
          if (property.features.bedrooms != null)
            (
              icon: Icons.bed_outlined,
              label: l10n.propertyBedrooms,
              value: f.count(property.features.bedrooms!),
            ),
          if (property.features.bathrooms != null)
            (
              icon: Icons.bathtub_outlined,
              label: l10n.propertyBathrooms,
              value: f.count(property.features.bathrooms!),
            ),
          if (property.features.surfaceArea != null)
            (
              icon: Icons.square_foot_rounded,
              label: l10n.propertySurface,
              value: f.surface(property.features.surfaceArea),
            ),
          if (property.features.floors != null)
            (
              icon: Icons.stairs_outlined,
              label: l10n.propertyFloors,
              value: f.count(property.features.floors!),
            ),
          if (property.features.parkingSpaces != null)
            (
              icon: Icons.local_parking_rounded,
              label: l10n.propertyParking,
              value: f.count(property.features.parkingSpaces!),
            ),
          if (property.features.yearBuilt != null)
            (
              icon: Icons.calendar_today_outlined,
              label: l10n.propertyYearBuilt,
              value: f.count(property.features.yearBuilt!),
            ),
        ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.propertyFeatures,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final item in items)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: p.field,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(item.icon, size: 16, color: AppColors.brand),
                    const SizedBox(width: 6),
                    Text(
                      '${item.value} ${item.label}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _contactRow(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AgentSummary? agent = property.agent;
    final String? phone = agent?.phone;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          if (phone != null) ...<Widget>[
            _pillAction(
              context,
              Icons.phone_outlined,
              l10n.propertyCall,
              () => launchUrl(Uri(scheme: 'tel', path: phone)),
            ),
            const SizedBox(width: 8),
            _pillAction(
              context,
              Icons.chat_bubble_outline_rounded,
              l10n.propertyWhatsapp,
              () {
                final String bare = phone.replaceAll(RegExp(r'[^\d]'), '');
                final String number = bare.startsWith('257')
                    ? bare.substring(3)
                    : bare;
                launchUrl(
                  Uri(scheme: 'https', host: 'wa.me', path: number),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
            const SizedBox(width: 8),
          ],
          _pillAction(
            context,
            Icons.calendar_month_outlined,
            l10n.propertyBookVisit,
            () async {
              final String? reference = await showVisitSheet(
                context,
                property,
              );
              if (reference != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(reference)),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _pillAction(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final AppPalette p = AppPalette.of(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.border),
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }

  Widget _locationBlock(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final PropertyLocation loc = property.location;
    final bool hasCoords =
        loc.hasCoordinates && loc.latitude != null && loc.longitude != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.field,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.location_on_outlined, color: AppColors.brand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.propertyLocation,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [loc.address, loc.formatted]
                        .whereType<String>()
                        .where((String s) => s.isNotEmpty)
                        .join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (hasCoords) ...<Widget>[
          const SizedBox(height: 12),
          PropertyLocationMap(
            latitude: loc.latitude!,
            longitude: loc.longitude!,
            exact: loc.locationPrecision == LocationPrecision.exact,
          ),
        ] else ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l10n.propertyCoordinatesHidden,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textTertiary),
          ),
        ],
      ],
    );
  }

  Widget _infoTabs(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppPalette p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.field,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              _tabButton(
                context,
                label: l10n.propertyOverview,
                active: !_showQuestions,
                onTap: () => setState(() => _showQuestions = false),
              ),
              _tabButton(
                context,
                label:
                    '${l10n.propertyQuestions} (${_comments.length})',
                active: _showQuestions,
                onTap: () => setState(() => _showQuestions = true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_showQuestions)
          _questionsBody(context)
        else
          _overviewBody(context, property),
      ],
    );
  }

  Widget _tabButton(
    BuildContext context, {
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? p.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? p.text : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _overviewBody(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.propertyAboutThis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          property.description.trim().isEmpty
              ? l10n.propertyDescriptionEmpty
              : property.description,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
        if (property.verification.status.isVerified) ...<Widget>[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.verified.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.verified_rounded,
                  size: 18,
                  color: AppColors.verified,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    property.verificationDisclaimer ??
                        l10n.propertyVerificationNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _questionsBody(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.propertyAsk,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _questionController,
                maxLines: 3,
                minLines: 2,
                decoration: InputDecoration(
                  hintText: l10n.propertyAskPlaceholder,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                  ),
                  onPressed: () {
                    final String text = _questionController.text.trim();
                    if (text.isEmpty) return;
                    setState(() {
                      _comments.insert(
                        0,
                        (author: l10n.commonYou, text: text),
                      );
                      _questionController.clear();
                    });
                  },
                  child: Text(l10n.commonSubmit),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_comments.isEmpty)
          Text(
            l10n.propertyNoQuestionsYet,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: p.textSecondary,
            ),
          )
        else
          for (final comment in _comments)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: p.field,
                    child: Text(
                      comment.author.isEmpty
                          ? '?'
                          : comment.author.substring(0, 1).toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          comment.author,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          comment.text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _relatedSection(String propertyId) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, _) {
        final AsyncValue<List<PropertySummary>> related = ref.watch(
          relatedPropertiesProvider(propertyId),
        );
        return related.maybeWhen(
          data: (List<PropertySummary> list) {
            if (list.isEmpty) return const SizedBox.shrink();
            return SizedBox(
              height: 330,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (BuildContext context, int i) => SizedBox(
                  width: 170,
                  child: PropertyCard(property: list[i]),
                ),
              ),
            );
          },
          loading: () => const SizedBox(height: 330),
          orElse: () => const SizedBox.shrink(),
        );
      },
    );
  }

  Widget _floatingBar(BuildContext context, PropertyDetail property) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: <Widget>[
              _roundButton(
                context,
                Icons.arrow_back,
                () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              _roundButton(
                context,
                Icons.share_outlined,
                () => _share(context, property),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundButton(BuildContext context, IconData icon, VoidCallback onTap) {
    final AppPalette p = AppPalette.of(context);
    return Material(
      color: p.surface.withValues(alpha: 0.9),
      elevation: 1,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _bottomBar(BuildContext context, PropertyDetail property) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppPalette p = AppPalette.of(context);
    final bool signedIn = ref.watch(authControllerProvider).isSignedIn;
    final bool isRental = property.listingType.isRental;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                minimumSize: const Size(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                if (isRental) {
                  if (signedIn) {
                    context.push('/property/${property.id}/apply');
                  } else {
                    context.push('/auth/sign-in');
                  }
                  return;
                }
                if (!signedIn) {
                  context.push('/auth/sign-in');
                  return;
                }
                showEnquirySheet(context, property).then((bool sent) {
                  if (sent && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.enquirySent)),
                    );
                  }
                });
              },
              icon: Icon(
                isRental
                    ? Icons.key_outlined
                    : Icons.mail_outline_rounded,
                size: 18,
              ),
              label: Text(
                isRental ? l10n.propertyApplyRent : l10n.propertyEnquire,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    PropertyDetail property,
    bool saved,
  ) async {
    if (!ref.read(authControllerProvider).isSignedIn) {
      context.push('/auth/sign-in');
      return;
    }
    final bool ok = await ref.read(savedProvider.notifier).toggle(property.id);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).savedUpdateFailed),
        ),
      );
    }
  }

  Future<void> _share(BuildContext context, PropertyDetail property) async {
    try {
      await Share.share(
        '${property.title}\n${AppConfig.siteUrl}/property/${property.id}',
        subject: AppLocalizations.of(context).propertyShareTitle,
      );
    } catch (_) {
      /* user cancelled */
    }
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = AppPalette.of(context);
    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ColoredBox(color: p.field),
        ),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(height: 12),
              ShimmerBox(width: 120, height: 22),
              SizedBox(height: 12),
              ShimmerBox(width: 200, height: 28),
              SizedBox(height: 10),
              ShimmerBox(width: 80, height: 16),
              SizedBox(height: 24),
              ShimmerBox(height: 48),
              SizedBox(height: 24),
              ShimmerBox(width: 100, height: 18),
            ],
          ),
        ),
      ],
    );
  }
}
