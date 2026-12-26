// Device-aware graphics quality. Auto detect + manual override.
export type QualityTier = 'light' | 'medium' | 'high';
export type GraphicsMode = 'auto' | QualityTier;

export interface TierSettings {
  tier: QualityTier;
  label: string;
  pixelRatioCap: number;
  renderScale: number;
  antialias: boolean;
  shadows: boolean;
  maxDrones: number;
  exposure: number;
  particles: number;
}

export const TIERS: Record<QualityTier, TierSettings> = {
  light: {tier: 'light', label: 'Light', pixelRatioCap: 1, renderScale: 0.85, antialias: false, shadows: false, maxDrones: 4, exposure: 1.15, particles: 0.4},
  medium: {tier: 'medium', label: 'Medium', pixelRatioCap: 1.35, renderScale: 1, antialias: true, shadows: false, maxDrones: 6, exposure: 1.3, particles: 0.7},
  high: {tier: 'high', label: 'High', pixelRatioCap: 2, renderScale: 1, antialias: true, shadows: true, maxDrones: 7, exposure: 1.35, particles: 1},
};

export interface DeviceInfo {
  memoryGb: number | null;
  cores: number;
  gpu: string;
  mobile: boolean;
}

function gpuString(): string {
  try {
    const c = document.createElement('canvas');
    const gl = (c.getContext('webgl2') || c.getContext('webgl')) as WebGLRenderingContext | null;
    if (!gl) return 'no-webgl';
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    return ext ? String(gl.getParameter(ext.UNMASKED_RENDERER_WEBGL)) : 'unknown-gpu';
  } catch {
    return 'unknown-gpu';
  }
}

export function detectDevice(): DeviceInfo {
  const nav = navigator as Navigator & {deviceMemory?: number};
  return {
    memoryGb: typeof nav.deviceMemory === 'number' ? nav.deviceMemory : null,
    cores: navigator.hardwareConcurrency || 4,
    gpu: gpuString(),
    mobile: /android|iphone|ipad|mobile/i.test(navigator.userAgent),
  };
}

export function autoTier(dev: DeviceInfo): {tier: QualityTier; reason: string} {
  const mem = dev.memoryGb;
  const g = dev.gpu.toLowerCase();
  const weakGpu = /adreno (3|4|5)\d\d|mali-[tg]?[0-9]{2}\b|powervr|swiftshader|llvmpipe|software/.test(g);
  const strongGpu = /adreno (7|8)\d\d|mali-g(7|8|9)\d|apple gpu/.test(g);
  const facts = `${mem ? mem + ' GB RAM' : 'RAM unknown'}, ${dev.cores} cores, GPU: ${dev.gpu}`;

  if (mem !== null && mem <= 3) return {tier: 'light', reason: `${facts} -> 3 GB ya kam RAM, Light`};
  if (dev.cores <= 4) return {tier: 'light', reason: `${facts} -> 4 ya kam cores, Light`};
  if (weakGpu) return {tier: 'light', reason: `${facts} -> purana GPU, Light`};
  if (dev.mobile) {
    if ((mem !== null && mem >= 8) && dev.cores >= 8 && strongGpu)
      return {tier: 'high', reason: `${facts} -> flagship class, High`};
    return {tier: 'medium', reason: `${facts} -> mobile mid range, Medium`};
  }
  if ((mem === null || mem >= 6) && dev.cores >= 6 && !weakGpu)
    return {tier: 'high', reason: `${facts} -> desktop class, High`};
  return {tier: 'medium', reason: `${facts} -> Medium`};
}

export interface ResolvedQuality {
  tier: QualityTier;
  settings: TierSettings;
  mode: GraphicsMode;
  detected: QualityTier;
  reason: string;
  device: DeviceInfo;
}

export function resolveQuality(mode: GraphicsMode | undefined): ResolvedQuality {
  const device = detectDevice();
  const auto = autoTier(device);
  const chosen: QualityTier = !mode || mode === 'auto' ? auto.tier : mode;
  return {
    tier: chosen,
    settings: TIERS[chosen],
    mode: mode || 'auto',
    detected: auto.tier,
    reason: auto.reason,
    device,
  };
}
