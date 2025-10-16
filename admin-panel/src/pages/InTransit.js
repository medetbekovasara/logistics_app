import React, { useEffect, useState } from 'react';
import {
  Box,
  Typography,
  Paper,
  Grid,
  Card,
  CardContent,
  Stack,
  CircularProgress,
  Chip,
  Avatar,
  Divider,
  Alert,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button,
  IconButton,
} from '@mui/material';
import {
  PersonOutline,
  LocalShipping,
  CheckCircle,
  AccessTime,
  Phone,
  Close,
  LocationOn,
} from '@mui/icons-material';
import { ordersAPI } from '../services/api';
import { tokens } from '../theme';
import StatusBadge from '../components/StatusBadge';

const REFRESH_INTERVAL = 15000; // 15 секунд

const STATUS_LABELS = {
  created: 'Создан',
  at_warehouse: 'На складе',
  sorted: 'Отсортирован',
  assigned_to_courier: 'Назначен',
  with_courier: 'У курьера',
  in_delivery: 'В доставке',
  delivered: 'Доставлен',
  cancelled: 'Отменён',
};

const InTransit = () => {
  const [couriers, setCouriers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [dialogOpen, setDialogOpen] = useState(false);

  const handleOrderClick = (order) => {
    setSelectedOrder(order);
    setDialogOpen(true);
  };

  const handleCloseDialog = () => {
    setDialogOpen(false);
    setTimeout(() => setSelectedOrder(null), 200);
  };

  const fetchData = async ({ silent = false } = {}) => {
    if (!silent) setLoading(true);
    setError(null);

    try {
      // Получаем все заказы
      const ordersResponse = await ordersAPI.getAll();
      const allOrders = ordersResponse.data || [];

      // Группируем заказы по курьерам (только онлайн курьеры с активными заказами)
      const courierMap = {};

      allOrders.forEach((order) => {
        if (order.courier && order.status !== 'delivered' && order.status !== 'cancelled') {
          const courierId = order.courier;
          const courierName = order.courier_name || `Курьер #${courierId}`;

          // Пропускаем админов (обычно имеют имя "Админ" или содержат "admin")
          if (courierName.toLowerCase().includes('админ') || courierName.toLowerCase().includes('admin')) {
            return;
          }

          if (!courierMap[courierId]) {
            courierMap[courierId] = {
              id: courierId,
              name: courierName,
              orders: [],
              activeCount: 0,
              deliveredToday: 0,
              isOnline: false, // По умолчанию оффлайн
            };
          }

          courierMap[courierId].orders.push(order);
          courierMap[courierId].activeCount++;

          // Берем статус онлайн из API (courier_is_online) - все заказы одного курьера имеют одинаковый статус
          if (order.courier_is_online) {
            courierMap[courierId].isOnline = true;
          }
        }
      });

      // Фильтруем только онлайн курьеров и сортируем по количеству заказов
      const couriersArray = Object.values(courierMap)
        .filter(courier => courier.isOnline) // Показываем только онлайн курьеров
        .sort((a, b) => b.activeCount - a.activeCount);

      setCouriers(couriersArray);
    } catch (err) {
      console.error('Failed to load couriers data', err);
      setError('Не удалось загрузить данные. Попробуйте позже.');
    } finally {
      if (!silent) setLoading(false);
    }
  };

  useEffect(() => {
    let intervalId;
    fetchData();

    intervalId = setInterval(() => {
      fetchData({ silent: true });
    }, REFRESH_INTERVAL);

    return () => {
      if (intervalId) clearInterval(intervalId);
    };
  }, []);

  const totalOnlineCouriers = couriers.length;
  const totalActiveOrders = couriers.reduce((sum, c) => sum + c.activeCount, 0);

  if (loading) {
    return (
      <Box display="flex" justifyContent="center" alignItems="center" minHeight="70vh">
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box sx={{ p: { xs: 2, sm: 3, md: 4 }, pb: 5 }}>
      {/* Заголовок */}
      <Box sx={{ mb: 4 }}>
        <Typography
          variant="h4"
          sx={{
            fontWeight: 700,
            color: tokens.colors.text,
            mb: 1,
            fontSize: { xs: '1.5rem', sm: '2rem' },
          }}
        >
          В работе
        </Typography>
        <Typography
          variant="body1"
          sx={{
            color: tokens.colors.textSecondary,
            fontSize: { xs: '0.875rem', sm: '1rem' },
          }}
        >
          Мониторинг активных курьеров и их заказов в режиме реального времени
        </Typography>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 3 }}>
          {error}
        </Alert>
      )}

      {/* Статистика */}
      <Grid container spacing={2.5} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={6} md={4}>
          <Paper
            elevation={0}
            sx={{
              p: 2.5,
              borderRadius: `${tokens.borderRadius.card}px`,
              border: `1px solid ${tokens.colors.border}`,
              background: tokens.colors.card,
            }}
          >
            <Stack direction="row" alignItems="center" spacing={2}>
              <Box
                sx={{
                  width: 48,
                  height: 48,
                  borderRadius: '50%',
                  background: `linear-gradient(135deg, ${tokens.colors.primary}, ${tokens.colors.primaryDark})`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <PersonOutline sx={{ color: 'white', fontSize: 24 }} />
              </Box>
              <Box>
                <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, mb: 0.5 }}>
                  Курьеров онлайн
                </Typography>
                <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text }}>
                  {totalOnlineCouriers}
                </Typography>
              </Box>
            </Stack>
          </Paper>
        </Grid>

        <Grid item xs={12} sm={6} md={4}>
          <Paper
            elevation={0}
            sx={{
              p: 2.5,
              borderRadius: `${tokens.borderRadius.card}px`,
              border: `1px solid ${tokens.colors.border}`,
              background: tokens.colors.card,
            }}
          >
            <Stack direction="row" alignItems="center" spacing={2}>
              <Box
                sx={{
                  width: 48,
                  height: 48,
                  borderRadius: '50%',
                  background: 'linear-gradient(135deg, #F59E0B, #D97706)',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <LocalShipping sx={{ color: 'white', fontSize: 24 }} />
              </Box>
              <Box>
                <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, mb: 0.5 }}>
                  Активных заказов
                </Typography>
                <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text }}>
                  {totalActiveOrders}
                </Typography>
              </Box>
            </Stack>
          </Paper>
        </Grid>

        <Grid item xs={12} sm={6} md={4}>
          <Paper
            elevation={0}
            sx={{
              p: 2.5,
              borderRadius: `${tokens.borderRadius.card}px`,
              border: `1px solid ${tokens.colors.border}`,
              background: tokens.colors.card,
            }}
          >
            <Stack direction="row" alignItems="center" spacing={2}>
              <Box
                sx={{
                  width: 48,
                  height: 48,
                  borderRadius: '50%',
                  background: `linear-gradient(135deg, ${tokens.colors.accent}, #059669)`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <AccessTime sx={{ color: 'white', fontSize: 24 }} />
              </Box>
              <Box>
                <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, mb: 0.5 }}>
                  Среднее время
                </Typography>
                <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text }}>
                  {totalOnlineCouriers > 0 ? Math.round(totalActiveOrders / totalOnlineCouriers) : 0} заказов
                </Typography>
              </Box>
            </Stack>
          </Paper>
        </Grid>
      </Grid>

      {/* Список курьеров */}
      {couriers.length === 0 ? (
        <Paper
          elevation={0}
          sx={{
            p: 4,
            borderRadius: `${tokens.borderRadius.card}px`,
            border: `1px solid ${tokens.colors.border}`,
            background: tokens.colors.card,
            textAlign: 'center',
          }}
        >
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary }}>
            Нет активных курьеров с заказами
          </Typography>
        </Paper>
      ) : (
        <Grid container spacing={2.5}>
          {couriers.map((courier) => (
            <Grid key={courier.id} item xs={12} lg={6} xl={4}>
              <Card
                elevation={0}
                sx={{
                  borderRadius: `${tokens.borderRadius.card}px`,
                  border: `1px solid ${tokens.colors.border}`,
                  background: tokens.colors.card,
                  height: '100%',
                }}
              >
                <CardContent sx={{ p: 2.5 }}>
                  {/* Заголовок курьера */}
                  <Stack direction="row" alignItems="center" spacing={2} sx={{ mb: 2 }}>
                    <Avatar
                      sx={{
                        width: 40,
                        height: 40,
                        bgcolor: tokens.colors.primary,
                        fontSize: '1rem',
                        fontWeight: 600,
                      }}
                    >
                      {courier.name.charAt(0)}
                    </Avatar>
                    <Box sx={{ flex: 1 }}>
                      <Typography variant="h6" sx={{ fontWeight: 600, fontSize: '1rem', mb: 0.5 }}>
                        {courier.name}
                      </Typography>
                      <Stack direction="row" spacing={1} alignItems="center">
                        <Chip
                          label="Онлайн"
                          size="small"
                          sx={{
                            height: 20,
                            fontSize: '0.75rem',
                            bgcolor: tokens.colors.accentLight,
                            color: tokens.colors.accent,
                            fontWeight: 600,
                          }}
                        />
                        <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
                          {courier.activeCount} {courier.activeCount === 1 ? 'заказ' : 'заказа'}
                        </Typography>
                      </Stack>
                    </Box>
                  </Stack>

                  <Divider sx={{ mb: 2 }} />

                  {/* Список заказов */}
                  <Stack spacing={1.5} sx={{ maxHeight: 300, overflowY: 'auto' }}>
                    {courier.orders.slice(0, 10).map((order) => (
                      <Paper
                        key={order.id}
                        elevation={0}
                        sx={{
                          p: 1.5,
                          borderRadius: `${tokens.borderRadius.element}px`,
                          border: `1px solid ${tokens.colors.borderLight}`,
                          background: tokens.colors.bg,
                          cursor: 'pointer',
                          transition: 'all 0.2s',
                          '&:hover': {
                            borderColor: tokens.colors.primary,
                            boxShadow: `0 2px 8px rgba(99, 102, 241, 0.15)`,
                          },
                        }}
                        onClick={() => handleOrderClick(order)}
                      >
                        <Stack direction="row" justifyContent="space-between" alignItems="flex-start" sx={{ mb: 1 }}>
                          <Typography
                            variant="body2"
                            sx={{ fontWeight: 600, color: tokens.colors.text, fontSize: '0.875rem' }}
                          >
                            Заказ #{order.id}
                          </Typography>
                          <StatusBadge status={order.status} />
                        </Stack>

                        <Typography
                          variant="caption"
                          sx={{
                            color: tokens.colors.textSecondary,
                            display: 'block',
                            mb: 0.5,
                            fontSize: '0.75rem',
                          }}
                        >
                          {order.dropoff_address || 'Адрес не указан'}
                        </Typography>

                        {order.recipient_name && (
                          <Stack direction="row" spacing={0.5} alignItems="center">
                            <PersonOutline sx={{ fontSize: 14, color: tokens.colors.textMuted }} />
                            <Typography variant="caption" sx={{ color: tokens.colors.textMuted, fontSize: '0.75rem' }}>
                              {order.recipient_name}
                            </Typography>
                          </Stack>
                        )}
                      </Paper>
                    ))}

                    {courier.orders.length > 10 && (
                      <Typography
                        variant="caption"
                        sx={{ color: tokens.colors.textSecondary, textAlign: 'center', pt: 1 }}
                      >
                        + ещё {courier.orders.length - 10} заказов
                      </Typography>
                    )}
                  </Stack>
                </CardContent>
              </Card>
            </Grid>
          ))}
        </Grid>
      )}

      {/* Модальное окно с деталями заказа */}
      <Dialog
        open={dialogOpen}
        onClose={handleCloseDialog}
        maxWidth="sm"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
            border: `1px solid ${tokens.colors.border}`,
          },
        }}
      >
        <DialogTitle
          sx={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            pb: 2,
            borderBottom: `1px solid ${tokens.colors.border}`,
          }}
        >
          <Box>
            <Typography variant="h6" sx={{ fontWeight: 600, mb: 0.5 }}>
              Заказ #{selectedOrder?.id}
            </Typography>
            {selectedOrder && (
              <StatusBadge status={selectedOrder.status} />
            )}
          </Box>
          <IconButton
            onClick={handleCloseDialog}
            sx={{
              color: tokens.colors.textSecondary,
              '&:hover': { bgcolor: tokens.colors.borderLight },
            }}
          >
            <Close />
          </IconButton>
        </DialogTitle>

        <DialogContent sx={{ pt: 3 }}>
          {selectedOrder && (
            <Stack spacing={2.5}>
              {/* Статус */}
              <Box>
                <Typography
                  variant="caption"
                  sx={{
                    color: tokens.colors.textSecondary,
                    textTransform: 'uppercase',
                    fontWeight: 600,
                    letterSpacing: '0.5px',
                    mb: 1,
                    display: 'block',
                  }}
                >
                  Статус
                </Typography>
                <Typography variant="body1" sx={{ fontWeight: 500, color: tokens.colors.text }}>
                  {STATUS_LABELS[selectedOrder.status] || selectedOrder.status}
                </Typography>
              </Box>

              <Divider />

              {/* Адрес доставки */}
              <Box>
                <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 1 }}>
                  <LocationOn sx={{ fontSize: 18, color: tokens.colors.primary }} />
                  <Typography
                    variant="caption"
                    sx={{
                      color: tokens.colors.textSecondary,
                      textTransform: 'uppercase',
                      fontWeight: 600,
                      letterSpacing: '0.5px',
                    }}
                  >
                    Адрес доставки
                  </Typography>
                </Stack>
                <Typography variant="body1" sx={{ color: tokens.colors.text, pl: 3.5 }}>
                  {selectedOrder.dropoff_address || 'Не указан'}
                </Typography>
              </Box>

              <Divider />

              {/* Получатель */}
              <Box>
                <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 1 }}>
                  <PersonOutline sx={{ fontSize: 18, color: tokens.colors.primary }} />
                  <Typography
                    variant="caption"
                    sx={{
                      color: tokens.colors.textSecondary,
                      textTransform: 'uppercase',
                      fontWeight: 600,
                      letterSpacing: '0.5px',
                    }}
                  >
                    Получатель
                  </Typography>
                </Stack>
                <Typography variant="body1" sx={{ color: tokens.colors.text, pl: 3.5 }}>
                  {selectedOrder.recipient_name || 'Не указан'}
                </Typography>
              </Box>

              <Divider />

              {/* Телефон */}
              <Box>
                <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 1 }}>
                  <Phone sx={{ fontSize: 18, color: tokens.colors.primary }} />
                  <Typography
                    variant="caption"
                    sx={{
                      color: tokens.colors.textSecondary,
                      textTransform: 'uppercase',
                      fontWeight: 600,
                      letterSpacing: '0.5px',
                    }}
                  >
                    Телефон
                  </Typography>
                </Stack>
                <Typography variant="body1" sx={{ color: tokens.colors.text, pl: 3.5 }}>
                  {selectedOrder.recipient_phone || 'Не указан'}
                </Typography>
              </Box>

              {/* Дополнительная информация */}
              {selectedOrder.package_description && (
                <>
                  <Divider />
                  <Box>
                    <Typography
                      variant="caption"
                      sx={{
                        color: tokens.colors.textSecondary,
                        textTransform: 'uppercase',
                        fontWeight: 600,
                        letterSpacing: '0.5px',
                        mb: 1,
                        display: 'block',
                      }}
                    >
                      Описание посылки
                    </Typography>
                    <Typography variant="body2" sx={{ color: tokens.colors.text }}>
                      {selectedOrder.package_description}
                    </Typography>
                  </Box>
                </>
              )}

              {selectedOrder.weight && (
                <>
                  <Divider />
                  <Box>
                    <Typography
                      variant="caption"
                      sx={{
                        color: tokens.colors.textSecondary,
                        textTransform: 'uppercase',
                        fontWeight: 600,
                        letterSpacing: '0.5px',
                        mb: 1,
                        display: 'block',
                      }}
                    >
                      Вес
                    </Typography>
                    <Typography variant="body1" sx={{ color: tokens.colors.text }}>
                      {selectedOrder.weight} кг
                    </Typography>
                  </Box>
                </>
              )}
            </Stack>
          )}
        </DialogContent>

        <DialogActions
          sx={{
            px: 3,
            py: 2,
            borderTop: `1px solid ${tokens.colors.border}`,
          }}
        >
          <Button
            onClick={handleCloseDialog}
            variant="contained"
            sx={{
              bgcolor: tokens.colors.primary,
              color: 'white',
              textTransform: 'none',
              fontWeight: 600,
              px: 3,
              '&:hover': {
                bgcolor: tokens.colors.primaryDark,
              },
            }}
          >
            Закрыть
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
};

export default InTransit;
