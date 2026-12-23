import { useEffect } from 'react';
import { createPortal } from 'react-dom';
import { motion, AnimatePresence } from 'framer-motion';
import { CalendarDays, CheckCircle2, Clock, Download, MessageCircle, Users } from 'lucide-react';
import type { AgentSummary } from '@immo/shared-types';
import { useLanguage } from '../contexts/LanguageContext';
import { whatsappChatUrl } from '../lib/whatsapp';
import { downloadBookingReceipt } from '../lib/receipt';

interface VisitBookedSuccessModalProps {
  open: boolean;
  reference: string;
  date: string;
  time: string;
  people: number;
  agent?: AgentSummary;
  propertyTitle?: string;
  onClose: () => void;
}

/** Centered confirmation with a downloadable booking receipt. */
export default function VisitBookedSuccessModal({ open, reference, date, time, people, agent, propertyTitle, onClose }: VisitBookedSuccessModalProps): JSX.Element | null {
  const { t } = useLanguage();

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => {
      window.removeEventListener('keydown', onKey);
      document.body.style.overflow = '';
    };
  }, [open, onClose]);

  const chatUrl = whatsappChatUrl(agent?.phone, t('contact.whatsappProperty', { title: propertyTitle ?? '' }));
  const agentName = agent ? `${agent.firstName} ${agent.lastName}`.trim() : '';

  const download = () => {
    downloadBookingReceipt({
      reference,
      propertyTitle: propertyTitle ?? '',
      agentName,
      agentPhones: agent?.phone ? [agent.phone] : [],
      date,
      time,
      people,
    });
  };

  const field = (icon: JSX.Element, label: string, value: string) => (
    <div className="flex items-center gap-3 text-left">
      <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-surface/20 text-white">{icon}</span>
      <span className="min-w-0">
        <span className="block text-[11px] font-medium uppercase tracking-wide text-white/70">{label}</span>
        <span className="block truncate text-sm font-semibold text-white">{value || '—'}</span>
      </span>
    </div>
  );

  return createPortal(
    <AnimatePresence>
      {open ? (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-4">
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            className="absolute inset-0 bg-gray-950/50"
            onClick={onClose}
          />
          <motion.div
            initial={{ opacity: 0, scale: 0.9, y: 16 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.9, y: 16 }}
            transition={{ type: 'spring', damping: 26, stiffness: 300 }}
            role="dialog"
            aria-modal="true"
            aria-label={t('visit.placedTitle')}
            className="relative w-full max-w-sm rounded-2xl bg-verified p-6 text-white shadow-pop"
          >
            <CheckCircle2 className="mx-auto h-12 w-12 text-white" aria-hidden="true" />
            <h3 className="mt-3 text-center text-lg font-bold">{t('visit.placedTitle')}</h3>
            <p className="mt-1 text-center text-sm text-white/90">{t('visit.placedSuccess')}</p>

            <div className="mt-4 space-y-3 rounded-2xl bg-surface/15 p-4">
              <div className="flex items-center justify-between text-sm">
                <span className="text-white/70">{t('visit.reference')}</span>
                <span className="font-mono font-semibold">{reference}</span>
              </div>
              {field(<CalendarDays className="h-4 w-4" aria-hidden="true" />, t('visit.date'), date)}
              {field(<Clock className="h-4 w-4" aria-hidden="true" />, t('visit.time'), time)}
              {field(<Users className="h-4 w-4" aria-hidden="true" />, t('visit.people'), String(people || 1))}
              {agentName ? field(<MessageCircle className="h-4 w-4" aria-hidden="true" />, t('visit.agent'), agentName) : null}
              {agent?.phone ? (
                <div className="flex items-center gap-3 text-left">
                  <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-surface/20 text-white">
                    <MessageCircle className="h-4 w-4" aria-hidden="true" />
                  </span>
                  <span className="min-w-0">
                    <span className="block text-[11px] font-medium uppercase tracking-wide text-white/70">{t('visit.contact')}</span>
                    <a href={`tel:${agent.phone}`} className="block truncate text-sm font-semibold text-white underline-offset-2 hover:underline">
                      {agent.phone}
                    </a>
                  </span>
                </div>
              ) : null}
            </div>

            <button
              type="button"
              onClick={download}
              className="mt-4 flex w-full items-center justify-center gap-2 rounded-full bg-surface px-4 py-2.5 text-sm font-semibold text-verified transition-colors hover:bg-gray-50"
            >
              <Download className="h-4 w-4" aria-hidden="true" />
              {t('visit.downloadReceipt')}
            </button>

            {chatUrl ? (
              <a
                href={chatUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="mt-2 flex w-full items-center justify-center gap-2 rounded-full bg-white/15 px-4 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-white/25"
              >
                <MessageCircle className="h-4 w-4" aria-hidden="true" />
                {t('contact.whatsappCta')}
              </a>
            ) : null}

            <button
              type="button"
              onClick={onClose}
              className="mt-4 w-full text-center text-xs font-medium text-white/70 hover:text-white"
            >
              {t('common.close')}
            </button>
          </motion.div>
        </div>
      ) : null}
    </AnimatePresence>,
    document.body,
  );
}
