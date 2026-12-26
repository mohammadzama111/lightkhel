import React from 'react';
import {BRAND} from '../config/brand';

// LightKhel mark: a light beam splitting a ring into four quadrants.
export const BrandLogo: React.FC<{size?: number}> = ({size = 26}) => (
  <svg width={size} height={size} viewBox="0 0 48 48" aria-label={BRAND.name}>
    <defs>
      <linearGradient id="lk-beam" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0%" stopColor={BRAND.colors.mint} />
        <stop offset="100%" stopColor={BRAND.colors.gold} />
      </linearGradient>
    </defs>
    <circle cx="24" cy="24" r="17" fill="none" stroke={BRAND.colors.mint} strokeWidth="2.4" opacity="0.55" />
    <path d="M24 3 L24 12" stroke={BRAND.colors.mint} strokeWidth="3" strokeLinecap="round" />
    <path d="M24 36 L24 45" stroke={BRAND.colors.mint} strokeWidth="3" strokeLinecap="round" />
    <path d="M3 24 L12 24" stroke={BRAND.colors.mint} strokeWidth="3" strokeLinecap="round" />
    <path d="M36 24 L45 24" stroke={BRAND.colors.mint} strokeWidth="3" strokeLinecap="round" />
    <path d="M12 36 L36 12" stroke="url(#lk-beam)" strokeWidth="3.2" strokeLinecap="round" />
    <circle cx="24" cy="24" r="3.2" fill={BRAND.colors.gold} />
  </svg>
);
