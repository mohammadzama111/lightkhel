import React from 'react';

type P = {size?: number; color?: string; strokeWidth?: number};
const S: React.FC<P & {children: React.ReactNode; fill?: boolean}> = ({size = 18, color = 'currentColor', strokeWidth = 1.9, children, fill}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill={fill ? color : 'none'} stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    {children}
  </svg>
);

export const IconPlay = (p: P) => <S {...p}><path d="M8 5.5v13l11-6.5z" /></S>;
export const IconGun = (p: P) => <S {...p}><path d="M3 14h9l2-3h5l2 3v3h-4l-1 3H9l-1-3H3z" /><path d="M14 11V8h3" /></S>;
export const IconBox = (p: P) => <S {...p}><path d="M12 3l8 4.5v9L12 21l-8-4.5v-9z" /><path d="M4 7.5l8 4.5 8-4.5M12 12v9" /></S>;
export const IconTrophy = (p: P) => <S {...p}><path d="M8 4h8v4a4 4 0 0 1-8 0z" /><path d="M8 5H5v2a3 3 0 0 0 3 3M16 5h3v2a3 3 0 0 1-3 3" /><path d="M10 12h4l1 4H9z" /><path d="M8 20h8" /></S>;
export const IconGear = (p: P) => <S {...p}><circle cx="12" cy="12" r="3.2" /><path d="M12 2.8v3M12 18.2v3M4.5 7.5l2.6 1.5M16.9 15l2.6 1.5M4.5 16.5l2.6-1.5M16.9 9l2.6-1.5" /></S>;
export const IconCrosshair = (p: P) => <S {...p}><circle cx="12" cy="12" r="7" /><path d="M12 2v4M12 18v4M2 12h4M18 12h4" /><circle cx="12" cy="12" r="1.4" fill="currentColor" /></S>;
export const IconPause = (p: P) => <S {...p}><path d="M9 5v14M15 5v14" strokeWidth={2.6} /></S>;
export const IconHome = (p: P) => <S {...p}><path d="M4 11l8-7 8 7v9H4z" /><path d="M9.5 20v-6h5v6" /></S>;
export const IconReload = (p: P) => <S {...p}><path d="M20 12a8 8 0 1 1-2.6-5.9" /><path d="M20 4v4h-4" /></S>;
export const IconBolt = (p: P) => <S {...p}><path d="M13 2L4 14h6l-1 8 9-12h-6z" /></S>;
export const IconCoin = (p: P) => <S {...p}><circle cx="12" cy="12" r="8" /><path d="M12 8v8M9.5 10h5M9.5 14h5" /></S>;
export const IconStar = (p: P) => <S {...p}><path d="M12 3.5l2.7 5.6 6.1.8-4.5 4.2 1.1 6-5.4-3-5.4 3 1.1-6L3.2 9.9l6.1-.8z" /></S>;
export const IconLock = (p: P) => <S {...p}><rect x="5" y="10.5" width="14" height="9.5" rx="2" /><path d="M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5" /></S>;
export const IconCheck = (p: P) => <S {...p}><path d="M4.5 12.5l5 5 10-11" strokeWidth={2.4} /></S>;
export const IconX = (p: P) => <S {...p}><path d="M6 6l12 12M18 6L6 18" strokeWidth={2.2} /></S>;
export const IconChevron = (p: P & {dir?: 'left' | 'right' | 'up' | 'down'}) => {
  const d = p.dir ?? 'right';
  const rot = {right: 0, down: 90, left: 180, up: 270}[d];
  return <S {...p}><g transform={`rotate(${rot} 12 12)`}><path d="M9 5l7 7-7 7" strokeWidth={2.2} /></g></S>;
};
export const IconUser = (p: P) => <S {...p}><circle cx="12" cy="8.5" r="3.6" /><path d="M4.5 20a7.5 7.5 0 0 1 15 0" /></S>;
export const IconWifi = (p: P) => <S {...p}><path d="M3 9a14 14 0 0 1 18 0M6.5 12.5a9 9 0 0 1 11 0M10 16a4.5 4.5 0 0 1 4 0" /><circle cx="12" cy="19" r="1.1" fill="currentColor" /></S>;
export const IconShield = (p: P) => <S {...p}><path d="M12 3l7 3v6c0 4.2-2.9 7.4-7 9-4.1-1.6-7-4.8-7-9V6z" /><path d="M8.8 12.2l2.3 2.3 4.1-4.6" /></S>;
