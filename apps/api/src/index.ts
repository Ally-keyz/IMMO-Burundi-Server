import { createServer } from 'http';
import { Server as SocketIOServer } from 'socket.io';
import { env } from './config/env.js';
import { connectDB, disconnectDB } from './config/db.js';
import { initSocket } from './config/socket.js';
import { createApp } from './app.js';

let io: SocketIOServer;
let httpServer: ReturnType<typeof createServer>;

async function bootstrap(): Promise<void> {
  await connectDB();

  const app = createApp();
  httpServer = createServer(app);
  io = initSocket(httpServer);

  httpServer.listen(env.PORT, () => {
    console.log(`[API] Running on http://localhost:${env.PORT} (${env.NODE_ENV})`);
  });
}

bootstrap().catch((err) => {
  console.error('[FATAL]', err);
  process.exit(1);
});

/**
 * Render sends SIGTERM before every deploy and restart. Without a handler the
 * process dies mid-request and in-flight socket connections are severed with
 * no log, so drain explicitly and give the work a bounded window to finish.
 */
for (const signal of ['SIGTERM', 'SIGINT'] as const) {
  process.on(signal, () => {
    console.log(`[API] ${signal} received — draining connections`);
    const force = setTimeout(() => {
      console.warn('[API] Drain timed out — forcing exit');
      process.exit(1);
    }, 10_000);
    force.unref();

    httpServer.close((err) => {
      if (err) console.error('[API] Error while closing HTTP server:', err);
      void disconnectDB()
        .catch((dbErr) => console.error('[API] Error while closing DB:', dbErr))
        .finally(() => process.exit(err ? 1 : 0));
    });
  });
}

export { io };
