// LightKhel design tokens. Every screen and component reads from here, never hardcodes.
export const T = {
  color: {
    bg: '#070a14',
    surface: '#0e1730',
    surface2: '#0b1226',
    line: '#22304d',
    text: '#e8eefb',
    muted: '#93a4c2',
    mint: '#2fe3b6',
    mintSoft: 'rgba(47,227,182,0.14)',
    gold: '#f0b429',
    goldSoft: 'rgba(240,180,41,0.14)',
    danger: '#ff5c5c',
    dangerSoft: 'rgba(255,92,92,0.14)',
    warn: '#f5c451',
  },
  space: {xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32},
  radius: {sm: 8, md: 12, lg: 18, pill: 999},
  font: {xs: 12, sm: 13, md: 15, lg: 20, xl: 28, xxl: 34},
  weight: {regular: 500, bold: 700, black: 800},
  shadow: {
    card: '0 10px 30px rgba(0,0,0,0.38)',
    glow: '0 0 28px rgba(47,227,182,0.22)',
    sheet: '0 -18px 50px rgba(0,0,0,0.55)',
  },
  motion: {fast: 150, base: 200, slow: 250},
  z: {base: 0, hud: 10, overlay: 40, modal: 50, toast: 60},
} as const;

export const prefersReducedMotion = () =>
  typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

// Haptics: fire, hit, reload, level up. Silently skipped when unsupported.
export type HapticKind = 'fire' | 'hit' | 'reload' | 'levelup';
const PATTERNS: Record<HapticKind, number | number[]> = {
  fire: 12,
  hit: [18, 30, 24],
  reload: [10, 40, 10],
  levelup: [20, 40, 20, 40, 60],
};
export function haptic(kind: HapticKind, enabled = true) {
  if (!enabled) return;
  try {
    navigator.vibrate?.(PATTERNS[kind]);
  } catch {
    // no vibration hardware: stay quiet
  }
}
