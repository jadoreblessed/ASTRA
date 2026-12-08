import path from "node:path";
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Pin the workspace root to this project. A stray lockfile in a parent
  // directory otherwise makes Next infer the wrong root and warn on every build.
  turbopack: {
    root: path.resolve(import.meta.dirname),
  },

  // Drop the `X-Powered-By: Next.js` response header.
  poweredByHeader: false,

  env: process.env.ASTRA_RENDER_PREVIEW === "1"
    ? { NEXT_PUBLIC_API_URL: "" }
    : undefined,

  async rewrites() {
    if (process.env.ASTRA_RENDER_PREVIEW !== "1") return [];
    return {
      fallback: ["/health", "/api/:path*"].map((source) => ({
        source,
        destination: `http://127.0.0.1:8080${source}`,
      })),
    };
  },

  compiler: {
    // Strip `console.*` from production bundles, keeping error/warn for
    // monitoring. Left on in dev so logs stay available.
    removeConsole:
      process.env.NODE_ENV === "production"
        ? { exclude: ["error", "warn"] }
        : false,
  },

  images: {
    // Modern formats — smaller than JPEG/PNG; the browser picks what it supports.
    formats: ["image/avif", "image/webp"],
    // Breakpoints `next/image` uses to build `srcset`. `deviceSizes` covers
    // full-width images (aligned with the adaptive-grid breakpoints + retina);
    // `imageSizes` covers smaller, fixed-width images and icons.
    deviceSizes: [360, 640, 768, 1024, 1280, 1440, 1920, 2560],
    imageSizes: [16, 32, 48, 64, 96, 128, 256, 384],
  },

  // React Compiler (automatic memoisation) is an opt-in performance win.
  // It requires the `babel-plugin-react-compiler` dev dependency and routes
  // the build through Babel — enable once installed:
  // reactCompiler: true,
};

export default nextConfig;
