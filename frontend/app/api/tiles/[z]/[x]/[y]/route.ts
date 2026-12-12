import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { parseEnv } from 'node:util';

function cartoKey() {
  const key = process.env.CARTO_API_KEY?.trim();
  if (key) return key;
  try {
    return parseEnv(readFileSync(resolve(process.cwd(), '../.env'), 'utf8')).CARTO_API_KEY?.trim();
  } catch {
    return undefined;
  }
}

export async function GET(_: Request, { params }: RouteContext<'/api/tiles/[z]/[x]/[y]'>) {
  const { z, x, y } = await params;
  if (![z, x, y].every(value => /^\d{1,7}$/.test(value)) ||
      Number(z) > 20 || [x, y].some(value => Number(value) >= 2 ** Number(z))) {
    return new Response(null, { status: 404 });
  }

  const key = cartoKey();
  if (!key) return new Response('CARTO_API_KEY is not configured', { status: 503 });

  const url = new URL(`https://basemaps.cartocdn.com/rastertiles/voyager/${z}/${x}/${y}.png`);
  url.searchParams.set('key', key);
  const tile = await fetch(url, { redirect: 'error', signal: AbortSignal.timeout(8000) })
    .catch(() => null);
  if (!tile?.ok || !tile.headers.get('content-type')?.startsWith('image/png')) {
    return new Response('Map tile unavailable', { status: 502 });
  }
  return new Response(tile.body, {
    headers: { 'Content-Type': 'image/png', 'Cache-Control': 'private, max-age=300' },
  });
}
