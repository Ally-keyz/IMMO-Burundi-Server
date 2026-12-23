import mongoose from 'mongoose';
import { env } from './env.js';

let isConnected = false;

/** Never log the credentials embedded in a mongodb+srv:// URI. */
function redact(uri: string): string {
  return uri.replace(/\/\/([^@/]+)@/, '//***:***@');
}

const DEFAULT_DB_NAME = 'immo-burundi';

/**
 * A `mongodb+srv://host` URI with no database path silently connects to the
 * database named `test`, so the API boots healthy and serves an empty database.
 * Append the app database name when the URI has no path, preserving the query.
 */
export function withDatabase(uri: string): string {
  const queryIndex = uri.indexOf('?');
  const base = queryIndex >= 0 ? uri.slice(0, queryIndex) : uri;
  const query = queryIndex >= 0 ? uri.slice(queryIndex) : '';
  const schemeEnd = base.indexOf('://');
  const authEnd = base.lastIndexOf('@');
  const hostStart = schemeEnd >= 0 ? schemeEnd + 3 : 0;
  const pathStart = base.indexOf('/', Math.max(hostStart, authEnd + 1));

  if (pathStart === -1) return `${base}/${DEFAULT_DB_NAME}${query}`;
  if (pathStart === base.length - 1) return `${base}${DEFAULT_DB_NAME}${query}`;
  return uri;
}

export async function connectDB(): Promise<void> {
  if (isConnected) return;
  const uri = withDatabase(env.MONGODB_URI);
  await mongoose.connect(uri);
  isConnected = true;
  console.log(`[DB] Connected to ${redact(uri)}`);
}

export async function disconnectDB(): Promise<void> {
  if (!isConnected) return;
  await mongoose.disconnect();
  isConnected = false;
  console.log('[DB] Disconnected');
}
