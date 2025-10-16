import React, { useState } from 'react';
import {
  Box,
  AppBar,
  Toolbar,
  Typography,
  IconButton,
  Avatar,
  Menu,
  MenuItem,
  ListItemIcon,
  ListItemText,
  Button,
  Container,
} from '@mui/material';
import {
  Dashboard,
  Assignment,
  LocalShipping,
  ExitToApp,
  Notifications,
  Settings,
  ReportProblem,
  QrCode2,
  Inventory,
} from '@mui/icons-material';
import { useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import { tokens } from '../theme';
import { t } from '../i18n';

const Layout = ({ children }) => {
  const [anchorEl, setAnchorEl] = useState(null);
  const navigate = useNavigate();
  const location = useLocation();
  const { user, logout } = useAuth();

  const handleMenuOpen = (event) => {
    setAnchorEl(event.currentTarget);
  };

  const handleMenuClose = () => {
    setAnchorEl(null);
  };

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const menuItems = [
    { text: t('nav.dashboard'), icon: <Dashboard />, path: '/' },
    { text: t('nav.orders'), icon: <Assignment />, path: '/orders' },
    { text: t('nav.inTransit'), icon: <LocalShipping />, path: '/in-transit' },
    { text: t('nav.couriers'), icon: <LocalShipping />, path: '/couriers' },
    { text: 'Назначение посылок', icon: <Inventory />, path: '/assign-packages' },
    { text: t('nav.issues'), icon: <ReportProblem />, path: '/issues' },
  ];

  return (
    <Box sx={{ display: 'flex', flexDirection: 'column', bgcolor: tokens.colors.bg, minHeight: '100vh' }}>
      {/* Top Navbar */}
      <AppBar
        position="fixed"
        elevation={0}
        sx={{
          bgcolor: tokens.colors.navbar,
          borderBottom: `1px solid ${tokens.colors.navbarBorder}`,
          boxShadow: '0 1px 3px 0 rgb(0 0 0 / 0.05)',
        }}
      >
        <Container maxWidth="xl">
          <Toolbar sx={{ px: { xs: 0, sm: 2 }, minHeight: { xs: 64, sm: 70 } }}>
            {/* Logo */}
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mr: 4 }}>
              <Box
                sx={{
                  width: 40,
                  height: 40,
                  borderRadius: '10px',
                  background: `linear-gradient(135deg, ${tokens.colors.primary}, ${tokens.colors.primaryDark})`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  boxShadow: '0 4px 12px rgba(99, 102, 241, 0.25)',
                }}
              >
                <LocalShipping sx={{ fontSize: 22, color: 'white' }} />
              </Box>
              <Typography variant="h6" sx={{ fontWeight: 700, color: tokens.colors.navbarText, fontSize: '1.25rem' }}>
                {t('app.brand')}
              </Typography>
            </Box>

            {/* Navigation Links */}
            <Box sx={{ display: { xs: 'none', md: 'flex' }, gap: 1, flexGrow: 1 }}>
              {menuItems.map((item) => {
                const isActive = location.pathname === item.path;
                return (
                  <Button
                    key={item.path}
                    onClick={() => navigate(item.path)}
                    startIcon={item.icon}
                    sx={{
                      px: 2.5,
                      py: 1.25,
                      color: isActive ? tokens.colors.primary : tokens.colors.navbarText,
                      bgcolor: isActive ? tokens.colors.navbarActive : 'transparent',
                      borderRadius: `${tokens.borderRadius.element}px`,
                      fontWeight: isActive ? 600 : 500,
                      fontSize: '0.9375rem',
                      textTransform: 'none',
                      transition: 'all 0.2s',
                      '&:hover': {
                        bgcolor: isActive ? tokens.colors.navbarActive : tokens.colors.navbarHover,
                      },
                    }}
                  >
                    {item.text}
                  </Button>
                );
              })}
            </Box>

            {/* Right Section */}
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
              {/* Notifications */}
              <IconButton
                sx={{
                  color: tokens.colors.navbarText,
                  '&:hover': { bgcolor: tokens.colors.navbarHover },
                }}
              >
                <Notifications />
              </IconButton>

              {/* Settings */}
              <IconButton
                sx={{
                  color: tokens.colors.navbarText,
                  '&:hover': { bgcolor: tokens.colors.navbarHover },
                }}
              >
                <Settings />
              </IconButton>

              {/* User Info & Avatar */}
              <Box sx={{ display: { xs: 'none', sm: 'flex' }, alignItems: 'center', gap: 1.5, ml: 1 }}>
                <Box sx={{ textAlign: 'right' }}>
                  <Typography variant="body2" sx={{ fontWeight: 600, color: tokens.colors.navbarText, fontSize: '0.875rem', lineHeight: 1.2 }}>
                    {user?.firstName} {user?.lastName}
                  </Typography>
                  <Typography variant="caption" sx={{ color: tokens.colors.textMuted, fontSize: '0.75rem' }}>
                    {user?.role === 'admin' ? t('nav.role.admin') : t('nav.role.user')}
                  </Typography>
                </Box>
                <IconButton onClick={handleMenuOpen} sx={{ p: 0 }}>
                  <Avatar
                    sx={{
                      width: 38,
                      height: 38,
                      background: `linear-gradient(135deg, ${tokens.colors.primary}, ${tokens.colors.primaryDark})`,
                      color: 'white',
                      fontWeight: 600,
                      fontSize: '0.875rem',
                    }}
                  >
                    {user?.firstName?.charAt(0) || 'A'}
                  </Avatar>
                </IconButton>
              </Box>
            </Box>

            {/* User Menu */}
            <Menu
              anchorEl={anchorEl}
              open={Boolean(anchorEl)}
              onClose={handleMenuClose}
              PaperProps={{
                elevation: 3,
                sx: {
                  mt: 1.5,
                  borderRadius: `${tokens.borderRadius.element}px`,
                  minWidth: 200,
                  border: `1px solid ${tokens.colors.border}`,
                },
              }}
            >
              <MenuItem onClick={handleLogout}>
                <ListItemIcon>
                  <ExitToApp fontSize="small" />
                </ListItemIcon>
                <ListItemText>{t('nav.logout')}</ListItemText>
              </MenuItem>
            </Menu>
          </Toolbar>
        </Container>
      </AppBar>

      {/* Main Content */}
      <Box
        component="main"
        sx={{
          flexGrow: 1,
          pt: { xs: 10, sm: 11 },
          pb: 0,
          px: 0,
        }}
      >
        <Container maxWidth="xl" sx={{ px: { xs: 2, sm: 3 }, height: '100%' }}>
          {children}
        </Container>
      </Box>
    </Box>
  );
};

export default Layout;
