import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Grid,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  TextField,
  InputAdornment,
} from '@mui/material';
import { Search } from '@mui/icons-material';
import { ordersAPI } from '../services/api';
import { tokens } from '../theme';

const statusColors = {
  'created': { bg: '#F3F4F6', color: '#6B7280', label: 'Создан' },
  'at_warehouse': { bg: '#DBEAFE', color: '#3B82F6', label: 'На складе' },
  'sorted': { bg: '#E0E7FF', color: '#6366F1', label: 'Отсортирован' },
  'assigned_to_courier': { bg: '#FEF3C7', color: '#F59E0B', label: 'Назначен курьеру' },
  'with_courier': { bg: '#FED7AA', color: '#EA580C', label: 'У курьера' },
  'in_delivery': { bg: '#DBEAFE', color: '#2563EB', label: 'В доставке' },
  'delivered': { bg: '#D1FAE5', color: '#10B981', label: 'Доставлен' },
  'cancelled': { bg: '#FEE2E2', color: '#EF4444', label: 'Отменен' },
};

const Orders = () => {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  useEffect(() => {
    fetchOrders();
  }, []);

  const fetchOrders = async () => {
    try {
      const response = await ordersAPI.getAll();
      console.log('Orders:', response.data);
      setOrders(response.data);
    } catch (error) {
      console.error('Error fetching orders:', error);
    } finally {
      setLoading(false);
    }
  };

  const filteredOrders = orders.filter((order) =>
    searchQuery === '' ||
    order.tracking_number?.toLowerCase().includes(searchQuery.toLowerCase()) ||
    order.recipient_name?.toLowerCase().includes(searchQuery.toLowerCase()) ||
    order.dropoff_address?.toLowerCase().includes(searchQuery.toLowerCase())
  );

  if (loading) {
    return (
      <Box display="flex" justifyContent="center" alignItems="center" minHeight="80vh">
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box>
      {/* Header */}
      <Box sx={{ mb: 4, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Box>
          <Typography variant="h3" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 0.5, fontSize: '1.875rem' }}>
            Заказы
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, fontSize: '0.9375rem' }}>
            Управление заказами и посылками
          </Typography>
        </Box>
      </Box>

      {/* Search */}
      <Box sx={{ mb: 3 }}>
        <TextField
          fullWidth
          placeholder="Поиск по номеру отслеживания, получателю или адресу..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          InputProps={{
            startAdornment: (
              <InputAdornment position="start">
                <Search sx={{ color: tokens.colors.textMuted, fontSize: 20 }} />
              </InputAdornment>
            ),
          }}
          sx={{
            maxWidth: 600,
            '& .MuiOutlinedInput-root': {
              borderRadius: `${tokens.borderRadius.element}px`,
              bgcolor: tokens.colors.card,
            },
          }}
        />
      </Box>

      {/* Orders Grid */}
      <Grid container spacing={2}>
        {filteredOrders.map((order) => {
          const statusInfo = statusColors[order.status] || statusColors.created;

          return (
            <Grid item xs={12} md={6} lg={4} key={order.id}>
              <Card
                sx={{
                  borderRadius: `${tokens.borderRadius.card}px`,
                  border: `1px solid ${tokens.colors.border}`,
                  borderLeft: `4px solid ${statusInfo.color}`,
                  transition: 'all 0.2s',
                  '&:hover': {
                    boxShadow: '0 4px 12px rgba(0,0,0,0.08)',
                    transform: 'translateY(-2px)',
                  },
                }}
              >
                <CardContent sx={{ p: 2.5 }}>
                  {/* Tracking Number */}
                  <Typography variant="h6" sx={{ fontWeight: 600, fontSize: '0.9375rem', mb: 1 }}>
                    {order.tracking_number || `#${order.id}`}
                  </Typography>

                  {/* Status */}
                  <Chip
                    label={statusInfo.label}
                    size="small"
                    sx={{
                      bgcolor: statusInfo.bg,
                      color: statusInfo.color,
                      fontWeight: 600,
                      fontSize: '0.75rem',
                      mb: 2,
                    }}
                  />

                  {/* Recipient */}
                  <Box sx={{ mb: 1.5 }}>
                    <Typography variant="caption" sx={{ color: tokens.colors.textMuted, display: 'block', mb: 0.5 }}>
                      Получатель
                    </Typography>
                    <Typography variant="body2" sx={{ fontWeight: 500 }}>
                      {order.recipient_name || 'Не указан'}
                    </Typography>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
                      {order.recipient_phone || ''}
                    </Typography>
                  </Box>

                  {/* Address */}
                  <Box sx={{ mb: 1.5 }}>
                    <Typography variant="caption" sx={{ color: tokens.colors.textMuted, display: 'block', mb: 0.5 }}>
                      Адрес доставки
                    </Typography>
                    <Typography variant="body2" sx={{ fontSize: '0.8125rem', color: tokens.colors.textSecondary }}>
                      {order.dropoff_address || 'Не указан'}
                    </Typography>
                  </Box>

                  {/* Package */}
                  {order.package_description && (
                    <Box sx={{ mb: 1.5 }}>
                      <Typography variant="caption" sx={{ color: tokens.colors.textMuted, display: 'block', mb: 0.5 }}>
                        Содержимое
                      </Typography>
                      <Typography variant="body2" sx={{ fontSize: '0.8125rem' }}>
                        {order.package_description}
                      </Typography>
                      {order.weight && (
                        <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
                          {order.weight} кг
                        </Typography>
                      )}
                    </Box>
                  )}

                  {/* Region & Warehouse */}
                  <Box sx={{ display: 'flex', gap: 1, mt: 2, flexWrap: 'wrap' }}>
                    {order.region && (
                      <Chip
                        label={order.region}
                        size="small"
                        sx={{ fontSize: '0.7rem', height: 22 }}
                      />
                    )}
                    {order.warehouse_name && (
                      <Chip
                        label={order.warehouse_name}
                        size="small"
                        sx={{ fontSize: '0.7rem', height: 22 }}
                      />
                    )}
                  </Box>

                  {/* Date */}
                  <Typography variant="caption" sx={{ color: tokens.colors.textMuted, display: 'block', mt: 2 }}>
                    Создан: {new Date(order.created_at).toLocaleString('ru-RU')}
                  </Typography>
                </CardContent>
              </Card>
            </Grid>
          );
        })}
      </Grid>

      {filteredOrders.length === 0 && (
        <Box sx={{ textAlign: 'center', py: 8 }}>
          <Typography variant="h6" sx={{ color: tokens.colors.textMuted, mb: 1 }}>
            Заказов не найдено
          </Typography>
          <Typography variant="body2" sx={{ color: tokens.colors.textLight }}>
            Попробуйте изменить параметры поиска
          </Typography>
        </Box>
      )}
    </Box>
  );
};

export default Orders;
