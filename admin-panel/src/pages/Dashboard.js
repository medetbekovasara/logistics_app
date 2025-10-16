import React, { useState } from 'react';
import {
  Box,
  Typography,
  Grid,
  Card,
  CardContent,
  Avatar,
  Stack,
  Chip,
  LinearProgress,
  Paper,
} from '@mui/material';
import {
  LocalShipping,
  CheckCircle,
  Schedule,
  TrendingUp,
  Person,
  Star,
  DirectionsCar,
} from '@mui/icons-material';
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
} from 'recharts';
import { tokens } from '../theme';

// Моковые данные
const MOCK_STATS = {
  totalOrders: 847,
  delivered: 723,
  inProgress: 98,
  avgDeliveryTime: 42,
};

const MOCK_TIMELINE = [
  { time: '00:00', orders: 12 },
  { time: '03:00', orders: 8 },
  { time: '06:00', orders: 25 },
  { time: '09:00', orders: 67 },
  { time: '12:00', orders: 89 },
  { time: '15:00', orders: 72 },
  { time: '18:00', orders: 56 },
  { time: '21:00', orders: 34 },
];

const MOCK_COURIERS = [
  {
    id: 1,
    name: 'Алексей Иванов',
    avatar: 'А',
    status: 'online',
    activeOrders: 4,
    completedToday: 23,
    rating: 4.9,
    efficiency: 95,
  },
  {
    id: 2,
    name: 'Мария Петрова',
    avatar: 'М',
    status: 'online',
    activeOrders: 3,
    completedToday: 28,
    rating: 4.8,
    efficiency: 92,
  },
  {
    id: 3,
    name: 'Дмитрий Сидоров',
    avatar: 'Д',
    status: 'online',
    activeOrders: 5,
    completedToday: 19,
    rating: 4.7,
    efficiency: 88,
  },
  {
    id: 4,
    name: 'Елена Козлова',
    avatar: 'Е',
    status: 'offline',
    activeOrders: 0,
    completedToday: 31,
    rating: 4.9,
    efficiency: 97,
  },
  {
    id: 5,
    name: 'Сергей Морозов',
    avatar: 'С',
    status: 'online',
    activeOrders: 2,
    completedToday: 21,
    rating: 4.6,
    efficiency: 85,
  },
];

const MOCK_PERFORMANCE = [
  { day: 'Пн', deliveries: 142 },
  { day: 'Вт', deliveries: 158 },
  { day: 'Ср', deliveries: 135 },
  { day: 'Чт', deliveries: 167 },
  { day: 'Пт', deliveries: 149 },
  { day: 'Сб', deliveries: 98 },
  { day: 'Вс', deliveries: 76 },
];

const StatCard = ({ icon, title, value, subtitle, color, gradient }) => (
  <Card
    sx={{
      height: '100%',
      background: gradient || `linear-gradient(135deg, ${color}15 0%, ${tokens.colors.card} 100%)`,
      borderRadius: 3,
      border: `1px solid ${tokens.colors.border}`,
      transition: 'all 0.3s ease',
      '&:hover': {
        transform: 'translateY(-4px)',
        boxShadow: `0 12px 24px ${color}20`,
      },
    }}
  >
    <CardContent sx={{ p: 4 }}>
      <Stack direction="row" justifyContent="space-between" alignItems="flex-start" spacing={2}>
        <Box sx={{ flex: 1 }}>
          <Typography
            variant="caption"
            sx={{
              color: tokens.colors.textSecondary,
              fontSize: '0.75rem',
              fontWeight: 600,
              textTransform: 'uppercase',
              letterSpacing: '0.5px',
              mb: 1.5,
              display: 'block',
            }}
          >
            {title}
          </Typography>
          <Typography
            variant="h3"
            sx={{
              fontWeight: 800,
              color: tokens.colors.text,
              mb: 1,
              fontSize: '2.5rem',
              lineHeight: 1,
            }}
          >
            {value}
          </Typography>
          {subtitle && (
            <Typography
              variant="body2"
              sx={{
                color: tokens.colors.textSecondary,
                fontSize: '0.875rem',
                mt: 0.5,
              }}
            >
              {subtitle}
            </Typography>
          )}
        </Box>
        <Box
          sx={{
            width: 64,
            height: 64,
            borderRadius: '16px',
            background: `linear-gradient(135deg, ${color} 0%, ${color}dd 100%)`,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            boxShadow: `0 8px 16px ${color}40`,
            flexShrink: 0,
          }}
        >
          {React.cloneElement(icon, { sx: { color: 'white', fontSize: 32 } })}
        </Box>
      </Stack>
    </CardContent>
  </Card>
);

const CourierCard = ({ courier }) => (
  <Paper
    elevation={0}
    sx={{
      p: 2.5,
      borderRadius: 2,
      border: `1px solid ${tokens.colors.border}`,
      bgcolor: tokens.colors.card,
      transition: 'all 0.2s ease',
      '&:hover': {
        boxShadow: '0 4px 12px rgba(0,0,0,0.08)',
        borderColor: tokens.colors.primary,
      },
    }}
  >
    <Stack direction="row" spacing={2} alignItems="center">
      <Box sx={{ position: 'relative' }}>
        <Avatar
          sx={{
            width: 48,
            height: 48,
            bgcolor: tokens.colors.primary,
            fontWeight: 700,
            fontSize: '1.25rem',
          }}
        >
          {courier.avatar}
        </Avatar>
        <Box
          sx={{
            position: 'absolute',
            bottom: 0,
            right: 0,
            width: 14,
            height: 14,
            borderRadius: '50%',
            bgcolor: courier.status === 'online' ? '#10B981' : '#94A3B8',
            border: '2px solid white',
          }}
        />
      </Box>
      <Box sx={{ flex: 1 }}>
        <Typography variant="body1" sx={{ fontWeight: 600, color: tokens.colors.text, mb: 0.5 }}>
          {courier.name}
        </Typography>
        <Stack direction="row" spacing={1} alignItems="center">
          <Chip
            size="small"
            label={courier.status === 'online' ? 'Онлайн' : 'Офлайн'}
            sx={{
              height: 20,
              fontSize: '0.7rem',
              bgcolor: courier.status === 'online' ? '#10B98115' : '#94A3B815',
              color: courier.status === 'online' ? '#10B981' : '#94A3B8',
              fontWeight: 600,
            }}
          />
          <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
            {courier.activeOrders} в пути
          </Typography>
        </Stack>
      </Box>
      <Stack spacing={0.5} alignItems="flex-end">
        <Stack direction="row" spacing={0.5} alignItems="center">
          <Star sx={{ fontSize: 16, color: '#F59E0B' }} />
          <Typography variant="body2" sx={{ fontWeight: 700, color: tokens.colors.text }}>
            {courier.rating}
          </Typography>
        </Stack>
        <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
          {courier.completedToday} доставок
        </Typography>
      </Stack>
    </Stack>
    <Box sx={{ mt: 2 }}>
      <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 0.5 }}>
        <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, fontSize: '0.75rem' }}>
          Эффективность
        </Typography>
        <Typography variant="caption" sx={{ fontWeight: 700, color: tokens.colors.text }}>
          {courier.efficiency}%
        </Typography>
      </Stack>
      <LinearProgress
        variant="determinate"
        value={courier.efficiency}
        sx={{
          height: 6,
          borderRadius: 3,
          bgcolor: tokens.colors.bg,
          '& .MuiLinearProgress-bar': {
            borderRadius: 3,
            background: `linear-gradient(90deg, ${tokens.colors.primary} 0%, ${tokens.colors.accent} 100%)`,
          },
        }}
      />
    </Box>
  </Paper>
);

const Dashboard = () => {
  const [period] = useState('today');

  const onlineCouriers = MOCK_COURIERS.filter(c => c.status === 'online').length;
  const successRate = ((MOCK_STATS.delivered / MOCK_STATS.totalOrders) * 100).toFixed(1);

  return (
    <Box sx={{ pb: 4 }}>
      {/* Header */}
      <Box sx={{ mb: 4 }}>
        <Typography
          variant="h4"
          sx={{
            fontWeight: 800,
            color: tokens.colors.text,
            mb: 1,
            fontSize: '2rem',
          }}
        >
          Панель мониторинга
        </Typography>
        <Typography variant="body1" sx={{ color: tokens.colors.textSecondary }}>
          Отслеживайте работу курьеров и статистику доставок в реальном времени
        </Typography>
      </Box>

      {/* Stats Cards */}
      <Grid container spacing={3} sx={{ mb: 4 }}>
        <Grid item xs={12} sm={6} md={3}>
          <StatCard
            icon={<LocalShipping />}
            title="Всего заказов"
            value={MOCK_STATS.totalOrders}
            subtitle="за сегодня"
            color="#6366F1"
          />
        </Grid>
        <Grid item xs={12} sm={6} md={3}>
          <StatCard
            icon={<CheckCircle />}
            title="Доставлено"
            value={MOCK_STATS.delivered}
            subtitle={`${successRate}% успешно`}
            color="#10B981"
          />
        </Grid>
        <Grid item xs={12} sm={6} md={3}>
          <StatCard
            icon={<Schedule />}
            title="В пути"
            value={MOCK_STATS.inProgress}
            subtitle="активных доставок"
            color="#F59E0B"
          />
        </Grid>
        <Grid item xs={12} sm={6} md={3}>
          <StatCard
            icon={<DirectionsCar />}
            title="Курьеры онлайн"
            value={onlineCouriers}
            subtitle={`из ${MOCK_COURIERS.length} курьеров`}
            color="#8B5CF6"
          />
        </Grid>
      </Grid>

      {/* Charts Section */}
      <Grid container spacing={3} sx={{ mb: 4 }}>
        <Grid item xs={12} md={6}>
          <Card
            sx={{
              borderRadius: 3,
              border: `1px solid ${tokens.colors.border}`,
              width: 540,
              height: 540,
              display: 'flex',
              flexDirection: 'column',
            }}
          >
            <CardContent sx={{ p: 2, flex: 1, display: 'flex', flexDirection: 'column' }}>
              <Box sx={{ mb: 1.5 }}>
                <Typography variant="h6" sx={{ fontWeight: 700, mb: 0.5, color: tokens.colors.text }}>
                  Активность доставок
                </Typography>
                <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                  Количество заказов по часам
                </Typography>
              </Box>
              <Box sx={{ flex: 1, width: '100%', minHeight: 0 }}>
                <ResponsiveContainer width="100%" height="100%">
                  <AreaChart data={MOCK_TIMELINE} margin={{ top: 10, right: 30, left: 0, bottom: 0 }}>
                    <defs>
                      <linearGradient id="colorOrders" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="#6366F1" stopOpacity={0.3} />
                        <stop offset="95%" stopColor="#6366F1" stopOpacity={0} />
                      </linearGradient>
                    </defs>
                    <CartesianGrid strokeDasharray="3 3" stroke={tokens.colors.border} />
                    <XAxis
                      dataKey="time"
                      tick={{ fontSize: 13, fill: tokens.colors.textSecondary }}
                      stroke={tokens.colors.border}
                    />
                    <YAxis
                      tick={{ fontSize: 13, fill: tokens.colors.textSecondary }}
                      stroke={tokens.colors.border}
                    />
                    <Tooltip
                      contentStyle={{
                        borderRadius: 8,
                        border: `1px solid ${tokens.colors.border}`,
                        fontSize: 12,
                      }}
                    />
                    <Area
                      type="monotone"
                      dataKey="orders"
                      stroke="#6366F1"
                      strokeWidth={3}
                      fill="url(#colorOrders)"
                    />
                  </AreaChart>
                </ResponsiveContainer>
              </Box>
            </CardContent>
          </Card>
        </Grid>

        <Grid item xs={12} md={6}>
          <Card
            sx={{
              borderRadius: 3,
              border: `1px solid ${tokens.colors.border}`,
              width: 540,
              height: 540,
              display: 'flex',
              flexDirection: 'column',
            }}
          >
            <CardContent sx={{ p: 2, flex: 1, display: 'flex', flexDirection: 'column' }}>
              <Box sx={{ mb: 1.5 }}>
                <Typography variant="h6" sx={{ fontWeight: 700, mb: 0.5, color: tokens.colors.text }}>
                  Недельная статистика
                </Typography>
                <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                  Доставки за последние 7 дней
                </Typography>
              </Box>
              <Box sx={{ flex: 1, width: '100%', minHeight: 0 }}>
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={MOCK_PERFORMANCE} margin={{ top: 10, right: 30, left: 0, bottom: 0 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke={tokens.colors.border} />
                    <XAxis
                      dataKey="day"
                      tick={{ fontSize: 13, fill: tokens.colors.textSecondary }}
                      stroke={tokens.colors.border}
                    />
                    <YAxis
                      tick={{ fontSize: 13, fill: tokens.colors.textSecondary }}
                      stroke={tokens.colors.border}
                    />
                    <Tooltip
                      contentStyle={{
                        borderRadius: 8,
                        border: `1px solid ${tokens.colors.border}`,
                        fontSize: 12,
                      }}
                    />
                    <Bar dataKey="deliveries" fill="#10B981" radius={[8, 8, 0, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              </Box>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Couriers Section */}
      <Card
        sx={{
          borderRadius: 3,
          border: `1px solid ${tokens.colors.border}`,
        }}
      >
        <CardContent sx={{ p: 3 }}>
          <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 3 }}>
            <Box>
              <Typography variant="h6" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 0.5 }}>
                Активные курьеры
              </Typography>
              <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                {onlineCouriers} курьеров сейчас на связи
              </Typography>
            </Box>
            <Chip
              icon={<Person />}
              label={`${MOCK_COURIERS.length} всего`}
              sx={{
                bgcolor: tokens.colors.primaryLight,
                color: tokens.colors.primary,
                fontWeight: 600,
              }}
            />
          </Stack>
          <Grid container spacing={2}>
            {MOCK_COURIERS.map((courier) => (
              <Grid item xs={12} md={6} lg={4} key={courier.id}>
                <CourierCard courier={courier} />
              </Grid>
            ))}
          </Grid>
        </CardContent>
      </Card>
    </Box>
  );
};

export default Dashboard;
