import { useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { motion, useScroll, useTransform } from 'framer-motion';
import { Search } from 'lucide-react';
import { useLanguage } from '../../contexts/LanguageContext';

const HERO_IMAGE_URL =
  'https://images.unsplash.com/photo-1757356657991-c3fd6e2e812e?w=2400&q=80&auto=format&fit=crop';

const HERO_VIDEO_URL =
  '/assets/videos/vid-v2.mp4';

export default function HeroSection(): JSX.Element {
  const { t } = useLanguage();
  const navigate = useNavigate();
  const [locationQuery, setLocationQuery] = useState('');

  const cardRef = useRef<HTMLDivElement | null>(null);
  const { scrollYProgress } = useScroll({ target: cardRef, offset: ['start start', 'end start'] });
  const contentOpacity = useTransform(scrollYProgress, [0, 0.9], [1, 0]);
  const contentY = useTransform(scrollYProgress, [0, 0.9], [0, -36]);

  return (
    <section className="relative">
      <div ref={cardRef} className="hero-height relative flex flex-col overflow-hidden bg-slate-900">
        <video
          src={HERO_VIDEO_URL}
          autoPlay
          muted
          loop
          playsInline
          preload="metadata"
          poster={HERO_IMAGE_URL}
          controlsList="nodownload"
          disablePictureInPicture
          onContextMenu={(e) => e.preventDefault()}
          onDragStart={(e) => e.preventDefault()}
          aria-hidden="true"
          className="absolute inset-0 h-full w-full object-cover"
        />
        <div
          className="absolute inset-0 bg-gradient-to-r from-slate-950/60 via-slate-950/40 to-slate-950/60"
          aria-hidden="true"
        />
        <div
          className="absolute inset-0 bg-gradient-to-t from-slate-950/70 via-transparent to-transparent"
          aria-hidden="true"
        />

        <motion.div
          className="relative z-10 flex flex-1 flex-col items-center justify-center gap-6 p-6 pb-[5.5rem] text-center sm:p-10 sm:pb-24 md:pb-[7.5rem] desktop:gap-8 desktop:pb-10 desktop:pt-9"
          style={{ opacity: contentOpacity, y: contentY }}
        >
          {/* Headline */}
          <div className="max-w-3xl text-center">
            <motion.h1
              className="font-extrabold uppercase leading-[0.93] tracking-tight text-white"
              style={{ fontSize: 'clamp(1.5rem, 3.4vw, 3rem)' }}
              initial="hidden"
              animate="visible"
              variants={{ visible: { transition: { staggerChildren: 0.12, delayChildren: 0.3 } } }}
            >
              <motion.span
                variants={{
                  hidden: { opacity: 0, y: 34 },
                  visible: { opacity: 1, y: 0, transition: { duration: 0.6, ease: 'easeOut' } },
                }}
                className="block"
              >
                {t('hero.line1')}
              </motion.span>
              <motion.span
                variants={{
                  hidden: { opacity: 0, y: 34 },
                  visible: { opacity: 1, y: 0, transition: { duration: 0.6, ease: 'easeOut' } },
                }}
                className="block"
              >
                {t('hero.line2')}
              </motion.span>
              <motion.span
                variants={{
                  hidden: { opacity: 0, y: 34 },
                  visible: { opacity: 1, y: 0, transition: { duration: 0.6, ease: 'easeOut' } },
                }}
                className="block"
              >
                {t('hero.line3')}
              </motion.span>
            </motion.h1>
          </div>

          {/* Search by location */}
          <motion.form
            onSubmit={(e) => {
              e.preventDefault();
              const q = locationQuery.trim();
              navigate(q ? `/search?q=${encodeURIComponent(q)}` : '/search');
            }}
            className="flex w-full max-w-xl items-center gap-2 rounded-2xl border border-white/30 bg-white/95 p-1.5 shadow-xl backdrop-blur-sm"
          >
            <Search className="ml-2 h-5 w-5 shrink-0 text-gray-500" aria-hidden="true" />
            <input
              type="text"
              value={locationQuery}
              onChange={(e) => setLocationQuery(e.target.value)}
              placeholder={t('hero.searchPlaceholder')}
              aria-label={t('hero.searchPlaceholder')}
              className="h-11 min-w-0 flex-1 bg-transparent px-1 text-base text-gray-950 outline-none placeholder:text-gray-500"
            />
            <button
              type="submit"
              aria-label={t('common.search')}
              className="flex h-11 shrink-0 items-center justify-center gap-2 rounded-xl bg-accent px-5 text-sm font-semibold text-ink transition-all duration-200 hover:bg-accent-strong"
            >
              <Search className="h-4 w-4 sm:hidden" aria-hidden="true" />
              <span className="hidden sm:inline">{t('common.search')}</span>
            </button>
          </motion.form>

          {/* Listing type shortcuts */}
          <div className="flex flex-wrap items-center justify-center gap-3">
            <Link
              to="/search?listingType=SALE"
              className="inline-flex h-12 items-center rounded-full bg-white px-6 text-sm font-semibold text-gray-950 shadow-lg transition-all duration-200 hover:scale-[1.02] hover:bg-white/90"
            >
              {t('hero.forSale')}
            </Link>
            <Link
              to="/search?listingType=RENT"
              className="inline-flex h-12 items-center rounded-full border border-white/70 px-6 text-sm font-semibold text-white backdrop-blur-sm transition-all duration-200 hover:scale-[1.02] hover:bg-white/10"
            >
              {t('hero.forRent')}
            </Link>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
