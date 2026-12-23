# Deploying the API to Vercel

The API is a Node/Express service. It has two entry points:

- `apps/api/src/index.ts` — the long-running HTTP + Socket.io server (used
  locally and on Render). This is the **full-featured** deployment and remains
  the recommended target, because it supports realtime notifications, the
  messaging socket, and future BullMQ/keep-warm workers.
- `api/index.js` — the **Vercel serverless** entry point. It reuses the exact
  same Express app (`apps/api/src/app.ts`), compiled to `apps/api/dist` during
  the build, and serves every request through a single function.

## What works on Vercel

- All REST routes (`/api/*`), authentication (email + Google), properties,
  favorites, enquiries, visits, geo, agents, admin, files, health (`/api/health`).
- MongoDB via the same Mongoose models. `connectDB()` is called once per warm
  function instance.
- Cloudinary-backed media (`STORAGE_DRIVER=CLOUDINARY`) — recommended, because
  the serverless filesystem is ephemeral.

## What does **not** work on Vercel

- **Socket.io realtime** — Vercel functions are stateless and cannot hold a
  WebSocket. Notifications/messages are still persisted to the database and are
  available on the next poll/refresh; the live push is simply absent. The code
  already degrades gracefully when the socket layer is unavailable.
- **BullMQ workers / keep-warm** — no long-running processes. (Both are already
  disabled by default; `BULLMQ_ENABLED=false`.)

If you need realtime and background jobs, keep using Render (see `render.yaml`).

## One-time setup

1. Create a new Vercel project pointing at this repository.
   - Framework preset: **Other**
   - Root directory: **the repository root** (leave as `.`)
   - Build command and install command are already set in `vercel.json`
     (`pnpm --filter @immo/shared-types build && pnpm --filter @immo/api build`).
   - Node version: `20` (see `.node-version`).

2. Add these environment variables in **Settings → Environment Variables**
   (production). The API refuses to boot in production without the first three:

   | Variable | Required | Notes |
   | --- | --- | --- |
   | `MONGODB_URI` | ✅ | Atlas `mongodb+srv://.../immo-burundi` (must end in a DB name) |
   | `JWT_SECRET` | ✅ | long random string, ≥16 chars |
   | `REFRESH_TOKEN_SECRET` | ✅ | long random string, ≥16 chars |
   | `WEB_ORIGIN` | ✅ | your web frontend origin(s), comma-separated (CORS) |
   | `NODE_ENV` | ✅ | `production` |
   | `GOOGLE_CLIENT_ID` | ⬜ | only for Sign in with Google |
   | `GOOGLE_CLIENT_SECRET` | ⬜ | only for Google OAuth |
   | `STORAGE_DRIVER` | ⬜ | `CLOUDINARY` (recommended) |
   | `CLOUDINARY_CLOUD_NAME` / `_API_KEY` / `_API_SECRET` | ⬜ | required when `STORAGE_DRIVER=CLOUDINARY` |
   | `SMTP_*` | ⬜ | optional outgoing mail |

3. Deploy. Test `https://<project>.vercel.app/api/health` — it should return
   `{"success":true,"data":{"status":"ok",...}}`.

## Pointing the web frontend at the Vercel API

The web app is configured for a same-origin proxy (Netlify `netlify.toml`).
To call the Vercel API cross-origin instead, set in the web build:

```
VITE_API_BASE_URL=https://<project>.vercel.app
```

and make sure that origin is listed in the API's `WEB_ORIGIN`.

## Why it previously failed

The app was written as a single long-running server (`index.ts` called
`bootstrap()` at import time, opened a socket, and listened on a port). Vercel
serverless has no port to listen on and no persistent process, so that entry
point cannot boot there. The refactor splits the reusable app
(`apps/api/src/app.ts`) from the server (`apps/api/src/index.ts`) and adds a
thin serverless adapter (`api/index.js`) so the same routes deploy on Vercel
without touching the Render/local behaviour.
