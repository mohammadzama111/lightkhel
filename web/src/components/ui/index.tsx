import React from 'react';
import {T, prefersReducedMotion} from '../../theme/tokens';
import {IconX} from './icons';

/* ---------- Button ---------- */
type BtnVariant = 'primary' | 'secondary' | 'ghost' | 'danger';
type BtnSize = 'sm' | 'md' | 'lg';

const BTN_BG: Record<BtnVariant, React.CSSProperties> = {
  primary: {background: T.color.mint, color: '#04120e', border: `1px solid ${T.color.mint}`, boxShadow: T.shadow.glow},
  secondary: {background: T.color.surface, color: T.color.text, border: `1px solid ${T.color.line}`},
  ghost: {background: 'transparent', color: T.color.muted, border: '1px solid transparent'},
  danger: {background: T.color.dangerSoft, color: T.color.danger, border: `1px solid rgba(255,92,92,0.45)`},
};
const BTN_SIZE: Record<BtnSize, React.CSSProperties> = {
  sm: {padding: '7px 12px', fontSize: T.font.xs, gap: 6},
  md: {padding: '10px 16px', fontSize: T.font.sm, gap: 8},
  lg: {padding: '14px 20px', fontSize: T.font.md, gap: 10},
};

export const Button: React.FC<
  React.ButtonHTMLAttributes<HTMLButtonElement> & {variant?: BtnVariant; size?: BtnSize; block?: boolean; icon?: React.ReactNode}
> = ({variant = 'secondary', size = 'md', block, icon, children, style, className, ...rest}) => (
  <button
    {...rest}
    className={`lk-btn ${className ?? ''}`}
    style={{
      display: 'inline-flex',
      alignItems: 'center',
      justifyContent: 'center',
      fontWeight: T.weight.bold,
      borderRadius: T.radius.md,
      cursor: rest.disabled ? 'not-allowed' : 'pointer',
      opacity: rest.disabled ? 0.5 : 1,
      width: block ? '100%' : undefined,
      transition: `transform ${T.motion.fast}ms ease, background ${T.motion.fast}ms ease`,
      ...BTN_SIZE[size],
      ...BTN_BG[variant],
      ...style,
    }}
  >
    {icon}
    {children}
  </button>
);

/* ---------- Card ---------- */
export const Card: React.FC<{children: React.ReactNode; style?: React.CSSProperties; tone?: 'default' | 'mint' | 'gold'}> = ({children, style, tone = 'default'}) => (
  <div
    style={{
      background: tone === 'mint' ? 'linear-gradient(140deg, rgba(47,227,182,0.12), #0e1730 60%)' : tone === 'gold' ? 'linear-gradient(140deg, rgba(240,180,41,0.12), #0e1730 60%)' : T.color.surface,
      border: `1px solid ${T.color.line}`,
      borderRadius: T.radius.lg,
      padding: T.space.lg,
      boxShadow: T.shadow.card,
      ...style,
    }}
  >
    {children}
  </div>
);

/* ---------- Chip ---------- */
export const Chip: React.FC<{children: React.ReactNode; tone?: 'mint' | 'gold' | 'danger' | 'muted'; style?: React.CSSProperties}> = ({children, tone = 'muted', style}) => {
  const map = {
    mint: {bg: T.color.mintSoft, fg: T.color.mint, br: 'rgba(47,227,182,0.45)'},
    gold: {bg: T.color.goldSoft, fg: T.color.gold, br: 'rgba(240,180,41,0.45)'},
    danger: {bg: T.color.dangerSoft, fg: T.color.danger, br: 'rgba(255,92,92,0.45)'},
    muted: {bg: 'rgba(147,164,194,0.12)', fg: T.color.muted, br: T.color.line},
  }[tone];
  return (
    <span style={{display: 'inline-flex', alignItems: 'center', gap: 6, padding: '5px 10px', borderRadius: T.radius.pill, background: map.bg, color: map.fg, border: `1px solid ${map.br}`, fontSize: T.font.xs, fontWeight: T.weight.black, letterSpacing: 0.6, ...style}}>
      {children}
    </span>
  );
};

/* ---------- StatBar ---------- */
export const StatBar: React.FC<{label: string; value: number; max: number; color?: string; suffix?: string; compact?: boolean}> = ({label, value, max, color = T.color.mint, suffix, compact}) => {
  const pct = Math.max(0, Math.min(100, (value / Math.max(1, max)) * 100));
  return (
    <div style={{display: 'flex', flexDirection: 'column', gap: compact ? 4 : 6}}>
      <div style={{display: 'flex', justifyContent: 'space-between', fontSize: compact ? T.font.xs : T.font.sm, color: T.color.muted}}>
        <span>{label}</span>
        <strong style={{color: T.color.text}}>{Math.round(value)}{suffix ?? ''}</strong>
      </div>
      <div style={{height: compact ? 6 : 9, borderRadius: T.radius.pill, background: '#16223c', overflow: 'hidden'}}>
        <div style={{width: `${pct}%`, height: '100%', background: color, borderRadius: T.radius.pill, transition: `width ${T.motion.base}ms ease`}} />
      </div>
    </div>
  );
};

/* ---------- Select ---------- */
export const Select: React.FC<{label?: string; value: string; onChange: (v: string) => void; options: {value: string; label: string}[]; hint?: string}> = ({label, value, onChange, options, hint}) => (
  <label style={{display: 'flex', flexDirection: 'column', gap: 6}}>
    {label && <span style={{fontSize: T.font.xs, color: T.color.muted}}>{label}</span>}
    <select
      value={value}
      onChange={(e) => onChange(e.target.value)}
      style={{padding: '10px 12px', borderRadius: T.radius.md, background: T.color.surface2, color: T.color.text, border: `1px solid ${T.color.line}`, fontSize: T.font.sm, fontWeight: T.weight.bold}}
    >
      {options.map((o) => (
        <option key={o.value} value={o.value} style={{background: '#0e1730', color: T.color.text}}>
          {o.label}
        </option>
      ))}
    </select>
    {hint && <span style={{fontSize: T.font.xs, color: T.color.muted}}>{hint}</span>}
  </label>
);

/* ---------- ListRow ---------- */
export const ListRow: React.FC<{left: React.ReactNode; title: React.ReactNode; subtitle?: React.ReactNode; right?: React.ReactNode; onClick?: () => void}> = ({left, title, subtitle, right, onClick}) => (
  <div
    onClick={onClick}
    style={{display: 'flex', alignItems: 'center', gap: T.space.md, padding: `${T.space.md}px ${T.space.lg}px`, borderRadius: T.radius.md, background: T.color.surface2, border: `1px solid ${T.color.line}`, cursor: onClick ? 'pointer' : 'default'}}
  >
    {left}
    <div style={{flex: 1, minWidth: 0}}>
      <div style={{fontSize: T.font.sm, fontWeight: T.weight.bold, color: T.color.text, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis'}}>{title}</div>
      {subtitle && <div style={{fontSize: T.font.xs, color: T.color.muted}}>{subtitle}</div>}
    </div>
    {right}
  </div>
);

/* ---------- Modal / Sheet ---------- */
export const Modal: React.FC<{open: boolean; title: string; onClose: () => void; children: React.ReactNode; footer?: React.ReactNode}> = ({open, title, onClose, children, footer}) => {
  if (!open) return null;
  const reduce = prefersReducedMotion();
  return (
    <div style={{position: 'fixed', inset: 0, zIndex: T.z.modal, display: 'flex', alignItems: 'flex-end', justifyContent: 'center', background: 'rgba(3,6,14,0.72)', animation: reduce ? undefined : `lk-fade ${T.motion.base}ms ease`}}>
      <div style={{width: '100%', maxWidth: 520, background: T.color.surface, borderTopLeftRadius: 22, borderTopRightRadius: 22, border: `1px solid ${T.color.line}`, boxShadow: T.shadow.sheet, padding: T.space.lg, animation: reduce ? undefined : `lk-rise ${T.motion.slow}ms cubic-bezier(.2,.9,.2,1)`}}>
        <div style={{display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: T.space.md}}>
          <strong style={{fontSize: T.font.lg, color: T.color.text}}>{title}</strong>
          <Button variant="ghost" size="sm" onClick={onClose} aria-label="Close" icon={<IconX size={18} />} />
        </div>
        <div>{children}</div>
        {footer && <div style={{marginTop: T.space.lg}}>{footer}</div>}
      </div>
    </div>
  );
};

/* ---------- Toast ---------- */
export const Toast: React.FC<{text: string | null}> = ({text}) => {
  if (!text) return null;
  return (
    <div style={{position: 'fixed', left: '50%', transform: 'translateX(-50%)', bottom: 96, zIndex: T.z.toast, padding: '10px 16px', borderRadius: T.radius.pill, background: 'rgba(14,23,48,0.96)', border: `1px solid ${T.color.line}`, color: T.color.text, fontSize: T.font.sm, fontWeight: T.weight.bold, boxShadow: T.shadow.card, animation: prefersReducedMotion() ? undefined : `lk-fade ${T.motion.base}ms ease`}}>
      {text}
    </div>
  );
};
