import React, { useState } from 'react';
import {
  Container,
  Paper,
  TextField,
  Button,
  Typography,
  Box,
  Alert,
  CircularProgress,
} from '@mui/material';
import { LocalShipping } from '@mui/icons-material';
import { useAuth } from '../context/AuthContext';
import { useNavigate } from 'react-router-dom';
import { tokens } from '../theme';
import { t } from '../i18n';

const Login = () => {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const { login } = useAuth();
  const navigate = useNavigate();

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      const result = await login(username, password);
      if (result.success) {
        navigate('/');
      } else {
        setError(result.error || 'Неверный логин или пароль');
      }
    } catch (err) {
      console.error('Login error:', err);
      setError('Ошибка подключения к серверу. Проверьте, что бэкенд запущен на http://localhost:8000');
    } finally {
      setLoading(false);
    }
  };

  return (
    <Box
      sx={{
        minHeight: '100vh',
        display: 'flex',
        background: `linear-gradient(135deg, ${tokens.colors.bg} 0%, ${tokens.colors.primaryLight} 100%)`,
        position: 'relative',
        '&::before': {
          content: '""',
          position: 'absolute',
          top: '10%',
          right: '10%',
          width: '400px',
          height: '400px',
          background: `radial-gradient(circle, ${tokens.colors.primaryLight} 0%, transparent 70%)`,
          borderRadius: '50%',
          opacity: 0.4,
          filter: 'blur(60px)',
        },
        '&::after': {
          content: '""',
          position: 'absolute',
          bottom: '10%',
          left: '5%',
          width: '300px',
          height: '300px',
          background: `radial-gradient(circle, ${tokens.colors.accentLight} 0%, transparent 70%)`,
          borderRadius: '50%',
          opacity: 0.3,
          filter: 'blur(50px)',
        },
      }}
    >
      <Container maxWidth="sm" sx={{ position: 'relative', zIndex: 1 }}>
        <Box
          sx={{
            minHeight: '100vh',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Paper
            elevation={0}
            sx={{
              padding: 5,
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              width: '100%',
              borderRadius: `${tokens.borderRadius.large}px`,
              boxShadow: '0 20px 60px rgba(0,0,0,0.08)',
              border: `1px solid ${tokens.colors.border}`,
              backdropFilter: 'blur(10px)',
              bgcolor: 'rgba(255,255,255,0.95)',
            }}
          >
            <Box
              sx={{
                width: 64,
                height: 64,
                borderRadius: `${tokens.borderRadius.element}px`,
                background: `linear-gradient(135deg, ${tokens.colors.primary}, ${tokens.colors.primaryDark})`,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                mb: 3,
                boxShadow: '0 8px 20px rgba(99, 102, 241, 0.3)',
              }}
            >
              <LocalShipping sx={{ fontSize: 36, color: 'white' }} />
            </Box>

            <Typography component="h1" variant="h4" sx={{ fontWeight: 700, mb: 1, color: tokens.colors.text }}>
              {t('auth.welcome')}
            </Typography>
            <Typography variant="body1" sx={{ color: tokens.colors.textMuted, mb: 4 }}>
              {t('auth.subtitle')}
            </Typography>

            {error && (
              <Alert
                severity="error"
                sx={{
                  width: '100%',
                  mb: 3,
                  borderRadius: `${tokens.borderRadius.element}px`,
                }}
              >
                {error}
              </Alert>
            )}

            <Box component="form" onSubmit={handleSubmit} sx={{ width: '100%' }}>
              <TextField
                margin="normal"
                required
                fullWidth
                label={t('common.username')}
                autoFocus
                value={username}
                onChange={(e) => setUsername(e.target.value)}
                disabled={loading}
                sx={{
                  '& .MuiOutlinedInput-root': {
                    borderRadius: `${tokens.borderRadius.element}px`,
                  }
                }}
              />
              <TextField
                margin="normal"
                required
                fullWidth
                label={t('common.password')}
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                disabled={loading}
                sx={{
                  '& .MuiOutlinedInput-root': {
                    borderRadius: `${tokens.borderRadius.element}px`,
                  }
                }}
              />
              <Button
                type="submit"
                fullWidth
                variant="contained"
                disabled={loading}
                sx={{
                  mt: 4,
                  mb: 3,
                  py: 1.5,
                  borderRadius: `${tokens.borderRadius.element}px`,
                  fontSize: '1rem',
                  fontWeight: 600,
                  bgcolor: tokens.colors.primaryYellow,
                  color: tokens.colors.text,
                  boxShadow: 'none',
                  '&:hover': {
                    bgcolor: tokens.colors.primaryYellowHover,
                    boxShadow: 'none',
                  },
                  '&:disabled': {
                    bgcolor: tokens.colors.border,
                    color: tokens.colors.textMuted,
                  }
                }}
              >
                {loading ? <CircularProgress size={24} sx={{ color: tokens.colors.textMuted }} /> : t('auth.login')}
              </Button>

              <Box
                sx={{
                  p: 2.5,
                  bgcolor: tokens.colors.bg,
                  borderRadius: `${tokens.borderRadius.element}px`,
                  border: `1px solid ${tokens.colors.border}`
                }}
              >
                <Typography variant="body2" sx={{ fontWeight: 600, mb: 1, color: tokens.colors.text }}>
                  {t('common.testAccess')}
                </Typography>
                <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                  {t('common.username')}: <strong>admin</strong>
                </Typography>
                <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                  {t('common.password')}: <strong>admin123</strong>
                </Typography>
              </Box>
            </Box>
          </Paper>
        </Box>
      </Container>
    </Box>
  );
};

export default Login;
