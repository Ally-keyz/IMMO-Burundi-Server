import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { mkdirSync } from 'node:fs';
import path from 'node:path';
import { env } from './config/env.js';
import { requestId } from './middleware/requestId.js';
import { notFound, errorHandler } from './middleware/errorHandler.js';

/* ── Routes ───────────────────────────────────────────────── */
import authRoutes from './modules/auth/auth.routes.js';
import userRoutes from './modules/users/users.routes.js';
import propertyRoutes from './modules/properties/properties.routes.js';
import agentPropertyRoutes from './modules/properties/agentProperties.routes.js';
import favoriteRoutes from './modules/favorites/favorites.routes.js';
import enquiryRoutes from './modules/enquiries/enquiries.routes.js';
import visitRoutes from './modules/visits/visits.routes.js';
import rentalAppRoutes from './modules/rentalApplications/rentalApplications.routes.js';
import geoRoutes from './modules/geo/geo.routes.js';
import notificationRoutes from './modules/notifications/notifications.routes.js';
import messagingRoutes from './modules/messaging/messaging.routes.js';
import reportRoutes from './modules/reports/reports.routes.js';
import auditRoutes from './modules/auditLogs/auditLogs.routes.js';
import verificationRoutes from './modules/verification/verification.routes.js';
import agentRoutes from './modules/agents/agents.routes.js';
import dealsRoutes from './modules/deals/deals.routes.js';
import fileRoutes from './modules/files/files.routes.js';
import adminRoutes from './modules/admin/admin.routes.js';

/**
 * Builds the Express application (middleware + routes + error handling).
 *
 * Deliberately split from `index.ts` so the same app can be served three ways:
 *   - long-running HTTP server (`index.ts`, Render/local)
 *   - a Vercel serverless function (`api/index.js`)
 *
 * This function does NOT open a socket or start Socket.io — those need a
 * persistent process, which a serverless platform cannot provide. Realtime
 * delivery degrades gracefully (see `helpers/notify.ts` and
 * `modules/messaging/messaging.service.ts`, which already tolerate a missing
 * socket layer and still persist the underlying records).
 */
export function createApp(): express.Express {
  const app = express();

  /* ── Global middleware ─────────────────────────────────── */
  // The platform terminates TLS and forwards the real client IP in
  // X-Forwarded-For. Without this every request reports the proxy's address,
  // which is what audit-log IP hashing and any future rate limiting key on.
  app.set('trust proxy', 1);

  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(cors({ origin: env.WEB_ORIGIN.split(','), credentials: true }));
  app.use(express.json({ limit: '10mb' }));
  app.use(requestId);

  /* ── Local file storage (profile photos etc.) ──────────── */
  // Production serves media from Cloudinary; this static mount only matters
  // for the LOCAL storage driver and is harmless otherwise.
  const storageDir = path.resolve(process.cwd(), env.STORAGE_LOCAL_DIR);
  mkdirSync(storageDir, { recursive: true });
  app.use('/uploads', express.static(storageDir));

  /* ── Health check ─────────────────────────────────────── */
  app.get('/api/health', (_req, res) => {
    res.json({ success: true, data: { status: 'ok', uptime: process.uptime() } });
  });

  /* ── Mount routes ─────────────────────────────────────── */
  app.use('/api/auth', authRoutes);
  app.use('/api/users', userRoutes);
  app.use('/api/properties', propertyRoutes);
  app.use('/api/agent/properties', agentPropertyRoutes);
  app.use('/api/favorites', favoriteRoutes);
  app.use('/api/enquiries', enquiryRoutes);
  app.use('/api/visits', visitRoutes);
  app.use('/api/rental-applications', rentalAppRoutes);
  app.use('/api/geo', geoRoutes);
  app.use('/api/notifications', notificationRoutes);
  app.use('/api/messages', messagingRoutes);
  app.use('/api/reports', reportRoutes);
  app.use('/api/audit-logs', auditRoutes);
  app.use('/api/verification', verificationRoutes);
  app.use('/api/agents', agentRoutes);
  app.use('/api/deals', dealsRoutes);
  app.use('/api/files', fileRoutes);
  app.use('/api/admin', adminRoutes);

  /* ── 404 + error handler ──────────────────────────────── */
  app.use(notFound);
  app.use(errorHandler);

  return app;
}
