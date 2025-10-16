import { createTheme } from '@mui/material/styles';

// Modern design tokens
const tokens = {
  colors: {
    // Primary brand colors
    primary: '#6366F1', // Indigo
    primaryHover: '#4F46E5',
    primaryLight: '#E0E7FF',
    primaryDark: '#4338CA',

    // Accent color
    accent: '#10B981', // Emerald
    accentHover: '#059669',
    accentLight: '#D1FAE5',

    // Background colors
    bg: '#F8FAFC',
    card: '#FFFFFF',
    border: '#E2E8F0',
    borderLight: '#F1F5F9',

    // Navbar colors
    navbar: '#FFFFFF',
    navbarBorder: '#E2E8F0',
    navbarText: '#1E293B',
    navbarHover: '#F1F5F9',
    navbarActive: '#E0E7FF',

    // Text colors
    text: '#1E293B',
    textSecondary: '#64748B',
    textMuted: '#94A3B8',
    textLight: '#CBD5E1',

    // Status colors
    success: '#10B981',
    warning: '#F59E0B',
    danger: '#EF4444',
    info: '#3B82F6',

    // Status badge colors
    statusUpcoming: { bg: '#E0E7FF', text: '#4338CA', border: '#6366F1' },
    statusInTransit: { bg: '#DBEAFE', text: '#1E40AF', border: '#3B82F6' },
    statusDelivered: { bg: '#D1FAE5', text: '#065F46', border: '#10B981' },
    statusPending: { bg: '#F1F5F9', text: '#475569', border: '#CBD5E1' },
    statusDelayed: { bg: '#FEE2E2', text: '#991B1B', border: '#EF4444' },

    // Map colors
    mapRoute: '#6366F1',
    mapMarker: '#1E293B',
  },
  borderRadius: {
    card: 12,
    element: 8,
    small: 6,
    large: 16,
  },
  shadows: {
    card: '0 1px 3px 0 rgb(0 0 0 / 0.05)',
    cardHover: '0 4px 6px -1px rgb(0 0 0 / 0.08)',
    panel: '0 0 15px 0 rgb(0 0 0 / 0.1)',
  }
};

const theme = createTheme({
  palette: {
    primary: {
      main: tokens.colors.primary,
      dark: tokens.colors.primaryHover,
      contrastText: '#FFFFFF',
    },
    success: {
      main: tokens.colors.success,
    },
    warning: {
      main: tokens.colors.warning,
    },
    error: {
      main: tokens.colors.danger,
    },
    background: {
      default: tokens.colors.bg,
      paper: tokens.colors.card,
    },
    text: {
      primary: tokens.colors.text,
      secondary: tokens.colors.textMuted,
    },
  },
  typography: {
    fontFamily: [
      'Inter',
      '-apple-system',
      'BlinkMacSystemFont',
      '"Segoe UI"',
      'Roboto',
      '"Helvetica Neue"',
      'Arial',
      'sans-serif',
    ].join(','),
    h1: {
      fontWeight: 700,
      fontSize: '2.25rem',
      lineHeight: 1.2,
    },
    h2: {
      fontWeight: 600,
      fontSize: '1.875rem',
      lineHeight: 1.3,
    },
    h3: {
      fontWeight: 600,
      fontSize: '1.5rem',
      lineHeight: 1.4,
    },
    h4: {
      fontWeight: 600,
      fontSize: '1.25rem',
      lineHeight: 1.4,
    },
    h5: {
      fontWeight: 600,
      fontSize: '1.125rem',
      lineHeight: 1.5,
    },
    h6: {
      fontWeight: 600,
      fontSize: '1rem',
      lineHeight: 1.5,
    },
    body1: {
      fontWeight: 400,
      fontSize: '1rem',
      lineHeight: 1.5,
    },
    body2: {
      fontWeight: 400,
      fontSize: '0.875rem',
      lineHeight: 1.5,
    },
  },
  shape: {
    borderRadius: tokens.borderRadius.element,
  },
  components: {
    MuiCard: {
      styleOverrides: {
        root: {
          borderRadius: tokens.borderRadius.card,
          boxShadow: tokens.shadows.card,
          border: `1px solid ${tokens.colors.border}`,
          '&:hover': {
            boxShadow: tokens.shadows.cardHover,
          },
        },
      },
    },
    MuiPaper: {
      styleOverrides: {
        root: {
          borderRadius: tokens.borderRadius.card,
        },
      },
    },
    MuiButton: {
      styleOverrides: {
        root: {
          borderRadius: tokens.borderRadius.small,
          textTransform: 'none',
          fontWeight: 500,
          padding: '8px 16px',
        },
        contained: {
          boxShadow: 'none',
          '&:hover': {
            boxShadow: 'none',
          },
        },
      },
    },
    MuiChip: {
      styleOverrides: {
        root: {
          borderRadius: tokens.borderRadius.small,
          fontWeight: 500,
        },
      },
    },
  },
});

export { theme, tokens };
