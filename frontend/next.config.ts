import type { NextConfig } from 'next';

const config: NextConfig = {
  async rewrites() {
    const backend = (process.env.BACKEND_URL || 'http://127.0.0.1:8080').replace(/\/+$/, '');
    return [{
      source: '/api/bus-stops/:mode(nearest|radius|polygon)',
      destination: `${backend}/bus-stops/:mode`,
    }];
  },
};

export default config;
