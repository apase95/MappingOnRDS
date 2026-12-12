"use client";

import dynamic from "next/dynamic";

const MapView = dynamic(() => import("../components/MapView"), {
    ssr: false,
    loading: () => <p>Đang tải bản đồ…</p>,
});

export default function Home() {
    return <MapView />;
}
