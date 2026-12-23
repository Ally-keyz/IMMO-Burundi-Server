import { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Award,
  Building2,
  Heart,
  MapPin,
  Sparkles,
  Star,
} from 'lucide-react';
import { useLanguage } from '../contexts/LanguageContext';
import { useAuth } from '../contexts/AuthContext';
import { propertiesApi } from '../lib/api';
import { hasSearchedBefore } from '../lib/search';
import { useAsyncData } from '../lib/useAsyncData';
import type { PopularLocation } from '../lib/api';
import type { PropertySummaryDTO } from '@immo/shared-types';
import SearchBar from '../components/SearchBar';
import PropertyCard from '../components/PropertyCard';
import PropertyCardSkeleton from '../components/PropertyCardSkeleton';
import ErrorState from '../components/ErrorState';
import EmptyState from '../components/EmptyState';
import Modal from '../components/Modal';
import HeroSection from '../components/explore/HeroSection';
import CategoryTiles from '../components/explore/CategoryTiles';
import type { CategoryTile } from '../components/explore/CategoryTiles';
import SectionHeader from '../components/explore/SectionHeader';
import { itemListSchema } from '../lib/seo/jsonld';
import { Seo, withGlobalJsonLd } from '../components/seo/Seo';
import { formatNumber } from '../lib/format';

const GRID = 'grid grid-cols-2 gap-4 md:gap-6 desktop:grid-cols-3';

function primaryImage(p: PropertySummaryDTO): string {
  const primary = p.media?.find((m) => m.isPrimary) ?? p.media?.[0];
  return primary?.url ?? primary?.thumbUrl ?? '';
}

function ViewAllLink({ to, label }: { to: string; label: string }): JSX.Element {
  return (
    <Link
      to={to}
      className="inline-flex h-12 items-center gap-2 rounded-full border border-gray-200 px-6 text-ui font-medium text-gray-900 transition-all duration-200 hover:border-gray-300 hover:bg-gray-50"
    >
      {label}
    </Link>
  );
}

function PersonalizedButton({ onClick }: { onClick: () => void }): JSX.Element {
  const { t } = useLanguage();
  return (
    <button
      type="button"
      onClick={onClick}
      className="inline-flex h-12 items-center gap-3 rounded-full border border-gray-300 px-6 text-ui font-medium text-gray-900 transition-all duration-200 hover:border-gray-400 hover:bg-gray-50 desktop:w-[313px] desktop:justify-center"
    >
      <Sparkles className="h-6 w-6 text-accent" aria-hidden="true" />
      {t('feed.personalize')}
    </button>
  );
}

export default function HomePage(): JSX.Element {
  const { t } = useLanguage();
  const { isAuthenticated } = useAuth();
  const navigate = useNavigate();
  const [advancedOpen, setAdvancedOpen] = useState(false);
  const [searched] = useState(() => hasSearchedBefore());
  const showRecommended = isAuthenticated || searched;

  const featured = useAsyncData(() => propertiesApi.getFeatured(8), []);
  const recent = useAsyncData(() => propertiesApi.getRecent(8), []);
  const allProperties = useAsyncData(() => propertiesApi.search({ page: 1, pageSize: 8 }), []);
  const locations = useAsyncData(() => propertiesApi.getPopularLocations(8), []);

  const tiles = useMemo(() => {
    const photos = (featured.data ?? []).map(primaryImage).filter(Boolean);
    const pick = (() => {
      let i = 0;
      return () => photos[i++ % Math.max(photos.length, 1)];
    })();
    const result: CategoryTile[] = [
    {
      id: 'for-you',
      label: t('home.forYou'),
      icon: <Star className="h-6 w-6 desktop:h-7 desktop:w-7" />,
      hero: 'accent',
      onClick: () => navigate('/search'),
    },
    {
      id: 'saved',
      label: t('home.saved'),
      icon: <Heart className="h-6 w-6 desktop:h-7 desktop:w-7" />,
      hero: 'ink',
      onClick: () => navigate(isAuthenticated ? '/dashboard?tab=favorites' : '/login'),
    },
    {
      id: 'featured',
      label: t('nav.featured'),
      icon: <Award className="h-6 w-6 desktop:h-7 desktop:w-7" />,
      hero: 'navy',
      onClick: () => navigate('/featured'),
    },
  ];
  const photoTiles = [
    { id: 'apartments', label: t('tiles.apartments'), to: '/search?propertyType=APARTMENT' },
    { id: 'houses', label: t('tiles.houses'), to: '/search?propertyType=HOUSE' },
    { id: 'villas', label: t('tiles.villas'), to: '/search?propertyType=VILLA' },
    { id: 'land', label: t('tiles.land'), to: '/search?propertyType=LAND' },
    { id: 'commercial', label: t('tiles.commercial'), to: '/search?propertyType=COMMERCIAL' },
    { id: 'rentals', label: t('tiles.rentals'), to: '/search?listingType=RENT' },
    { id: 'for-sale', label: t('tiles.forSale'), to: '/search?listingType=SALE' },
  ];
  photoTiles.forEach((p) => {
    result.push({ id: p.id, label: p.label, imageUrl: pick(), onClick: () => navigate(p.to) });
  });
  return result;
}, [featured.data, isAuthenticated, navigate, t]);

  const homeJsonLd = withGlobalJsonLd(
    featured.data && featured.data.length
      ? itemListSchema(
          'Propriétés en vedette au Burundi',
          featured.data.map((p) => ({ name: p.title, path: `/property/${p._id}` })),
        )
      : null,
  );

  return (
    <div>
      <Seo
        title="Achat et location immobilière au Burundi"
        description="IMMO BURUNDI : trouvez votre maison, villa, appartement ou terrain à Bujumbura et dans les 18 provinces. Achat, location et vente de propriétés au Burundi, prix en BIF, annonces vérifiées."
        path="/"
        keywords="immobilier Burundi, achat immobilier Bujumbura, location maison Burundi, maison à vendre Burundi, terrain à vendre Burundi, property for sale Burundi, real estate Burundi"
        jsonLd={homeJsonLd}
      />
      <span className="sr-only">{t('home.tagline')}</span>

      {/* ── Hero: video card with headline ── */}
      <HeroSection />

      {/* ── Category tiles (32px below the hero) ── */}
      <section className="container-page mt-8" aria-label={t('tiles.explore')}>
        <CategoryTiles tiles={tiles} activeId="for-you" ariaLabel={t('tiles.explore')} />
      </section>

      {/* ── Popular locations: filter pills directly under the category filters ── */}
      <section className="container-page pt-10">
        <SectionHeadingInline
          title={t('home.popularLocations')}
          desc={t('home.popularLocationsDesc')}
          action={<ViewAllLink to="/search" label={t('common.viewAll')} />}
        />
        {locations.loading ? (
          <div className="scrollbar-hide flex gap-3 overflow-x-auto pb-1 md:flex-wrap md:justify-center md:overflow-visible">
            {Array.from({ length: 8 }).map((_, i) => (
              <div key={i} className="h-10 w-32 shrink-0 animate-pulse rounded-full bg-gray-200 md:shrink" />
            ))}
          </div>
        ) : locations.error ? (
          <ErrorState title={t('error.loadFailed')} message={locations.error} onRetry={locations.reload} />
        ) : locations.data && locations.data.length > 0 ? (
          <div className="scrollbar-hide flex gap-3 overflow-x-auto pb-1 md:flex-wrap md:justify-center md:overflow-visible">
            {locations.data.map((loc: PopularLocation) => (
              <Link
                key={loc.provinceId}
                to={`/search?province=${encodeURIComponent(loc.provinceId)}`}
                className="inline-flex h-10 shrink-0 items-center gap-2 whitespace-nowrap rounded-full border border-gray-200 bg-surface px-4 text-ui font-medium text-gray-900 transition-all duration-200 hover:border-gray-300 hover:bg-gray-50 md:shrink"
              >
                <MapPin className="h-4 w-4 text-gray-500" aria-hidden="true" />
                <span>{loc.name}</span>
                <span className="text-meta text-gray-500">{formatNumber(loc.count)}</span>
              </Link>
            ))}
          </div>
        ) : (
          <EmptyState title={t('empty.noResults')} icon={<Building2 className="h-10 w-10" />} />
        )}
      </section>

      {/* ── Recommended for you (only after auth or a search) ── */}
      {showRecommended ? (
        <section className="container-page pt-10">
          <SectionHeader
            title={t('feed.title')}
            desc={t('feed.desc')}
            action={<PersonalizedButton onClick={() => setAdvancedOpen(true)} />}
          />
          {featured.loading ? (
            <div className={GRID}>
              <PropertyCardSkeleton count={8} />
            </div>
          ) : featured.error ? (
            <ErrorState title={t('error.loadFailed')} message={featured.error} onRetry={featured.reload} />
          ) : featured.data && featured.data.length > 0 ? (
            <div className={GRID}>
              {featured.data.map((p) => (
                <PropertyCard key={p._id} property={p} />
              ))}
            </div>
          ) : (
            <EmptyState title={t('empty.noProperties')} description={t('empty.noPropertiesDesc')} icon={<Building2 className="h-10 w-10" />} />
          )}
        </section>
      ) : null}

      {/* ── Recently added (only shown when new listings exist) ── */}
      {recent.loading || (recent.data && recent.data.length > 0) ? (
        <section className="container-page pt-14">
          <SectionHeadingInline
            title={t('home.recent')}
            desc={t('home.recentDesc')}
            action={<ViewAllLink to="/search?sort=newest" label={t('common.viewAll')} />}
          />
          {recent.loading ? (
            <div className={GRID}><PropertyCardSkeleton count={8} /></div>
          ) : recent.data && recent.data.length > 0 ? (
            <div className={GRID}>
              {recent.data.map((p) => (
                <PropertyCard key={p._id} property={p} />
              ))}
            </div>
          ) : null}
        </section>
      ) : null}

      {/* ── All properties ─────────────────────────────────── */}
      <section className="container-page pt-14">
        <SectionHeadingInline
          title={t('home.allProperties')}
          desc={t('home.allPropertiesDesc')}
          action={<ViewAllLink to="/search" label={t('common.viewAll')} />}
        />
        {allProperties.loading ? (
          <div className={GRID}><PropertyCardSkeleton count={8} /></div>
        ) : allProperties.error ? (
          <ErrorState title={t('error.loadFailed')} message={allProperties.error} onRetry={allProperties.reload} />
        ) : allProperties.data && allProperties.data.items.length > 0 ? (
          <div className={GRID}>
            {allProperties.data.items.map((p) => (
              <PropertyCard key={p._id} property={p} />
            ))}
          </div>
        ) : (
          <EmptyState title={t('empty.noProperties')} description={t('empty.noPropertiesDesc')} />
        )}
      </section>

      {/* ── Advanced search modal (keeps existing SearchBar feature) ── */}
      <Modal open={advancedOpen} onClose={() => setAdvancedOpen(false)} title={t('search.advancedTitle')} size="lg">
        <p className="-mt-2 mb-4 text-sm text-gray-500">{t('search.advancedDesc')}</p>
        <SearchBar className="" />
      </Modal>
    </div>
  );
}

function SectionHeadingInline({
  title,
  desc,
  action,
}: {
  title: string;
  desc?: string;
  action?: JSX.Element;
}): JSX.Element {
  return (
    <div className="mb-8 flex flex-col items-center gap-4 text-center">
      <div>
        <h2 className="text-3xl font-bold text-gray-900">{title}</h2>
        {desc ? <p className="mt-1 text-meta text-gray-500">{desc}</p> : null}
      </div>
      {action ? <div className="shrink-0">{action}</div> : null}
    </div>
  );
}