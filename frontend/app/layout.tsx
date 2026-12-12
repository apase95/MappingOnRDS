import 'leaflet/dist/leaflet.css';
import './globals.css';
import type { ReactNode } from 'react';

export const metadata = { title: 'Mapping on RDS — Trạm xe buýt TP.HCM' };

export default function RootLayout({ children }: { children: ReactNode }) {
  return <html lang="vi" suppressHydrationWarning><body>{children}</body></html>;
}
