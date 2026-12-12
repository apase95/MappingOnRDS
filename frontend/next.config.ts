import type { NextConfig } from 'next';

const config: NextConfig = {
  async rewrites() {
    return [{
      source: '/api/bus-stops/nearest',
      destination: 'http://127.0.0.1:8080/bus-stops/nearest',
    }];
  },
};

export default config;
