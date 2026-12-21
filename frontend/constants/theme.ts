/** Theme global PhishGuard : couleurs, espacements, rayons, breakpoints. */
export const colors = {
  bg: '#060E1F', // bleu marine profond
  bgTop: '#0C2048',
  surface: '#0F1E3D',
  surfaceAlt: '#152A55',
  border: '#22386A',
  primary: '#3B82F6',
  primaryLight: '#7FB0FF',
  accent: '#22D3EE',
  text: '#E8EFFF',
  textMuted: '#A5B6D6',
  textFaint: '#8296BC',
  safe: '#22C55E',
  safeBg: 'rgba(34, 197, 94, 0.12)',
  danger: '#EF4444',
  dangerBg: 'rgba(239, 68, 68, 0.12)',
  warning: '#F59E0B',
  white: '#FFFFFF',
} as const;

export const spacing = { xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 56 } as const;

export const radii = { sm: 8, md: 14, lg: 20, pill: 999 } as const;

export const breakpoints = { tablet: 768, desktop: 1100 } as const;

export const layout = { maxWidth: 1100, minTouch: 48 } as const;
