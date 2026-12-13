export type ThemeMode = 'light' | 'dark' | 'system';

export const ZERVGO_TOKENS = {
  colors: {
    navy: '#072048',
    navy2: '#0E2E66',
    red: '#E8212A',
    redOnDark: '#FF5058',
    bgLight: '#F4F6FB',
    surfaceLight: '#FFFFFF',
    lineLight: '#E3E8F2',
    bgNight: '#060B17',
    bgDark: '#0A1224',
    surfaceDark: '#111C33',
    lineDark: '#1E2B47',
    successLight: '#12A150',
    successDark: '#3DDC84',
    warning: '#F5A524',
    infoLight: '#2563EB',
    infoDark: '#60A5FA',
  },
  radii: {
    card: 18,
    input: 12,
    button: 12,
    chip: 30,
    avatar: 14,
  },
  spacing: {
    xs: 4,
    sm: 8,
    md: 12,
    lg: 16,
    xl: 20,
    xxl: 24,
    adminPad: 30,
  },
  font: {
    family: "'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, sans-serif",
  },
} as const;
