import type { NextConfig } from 'next';

const backendUrl = (process.env.BACKEND_URL ?? 'http://127.0.0.1:8080').replace(/\/+$/, '');

const config: NextConfig = {
  async rewrites() {
    return [{
      source: '/api/bus-stops/nearest',
      destination: `${backendUrl}/bus-stops/nearest`,
    }];
  },
};

export default config;
