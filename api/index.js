/**
 * Vercel serverless entry point for the IMMO BURUNDI API.
 *
 * Vercel runs this as a stateless function, so it cannot host the Socket.io
 * realtime channel or the long-running BullMQ/keep-warm workers. Everything
 * the HTTP layer needs (REST, auth, listings, media URLs, health) works here:
 * the app is compiled to `apps/api/dist` during `vercel build`, and this
 * function imports the shared Express app and forwards each request to it.
 *
 * MongoDB is connected lazily once per warm instance; `connectDB()` is a no-op
 * after the first successful connect within that instance.
 */
import { createApp } from '../apps/api/dist/app.js';
import { connectDB } from '../apps/api/dist/config/db.js';

let cachedApp;

async function getApp() {
  if (!cachedApp) {
    await connectDB();
    cachedApp = createApp();
  }
  return cachedApp;
}

export default async function handler(req, res) {
  try {
    const app = await getApp();
    app(req, res);
  } catch (err) {
    console.error('[api] request failed:', err);
    if (!res.headersSent) {
      res.statusCode = 500;
      res.setHeader('Content-Type', 'application/json; charset=utf-8');
      res.end(
        JSON.stringify({
          success: false,
          error: { code: 'INTERNAL', message: 'An unexpected error occurred' },
        }),
      );
    } else {
      res.end();
    }
  }
}
