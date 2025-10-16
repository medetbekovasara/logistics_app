import React, { useState, useEffect, useCallback, useRef } from 'react';
import {
  Box,
  Typography,
  TextField,
  InputAdornment,
  Chip,
  CircularProgress,
  Button,
  IconButton,
  Divider,
  Snackbar,
  Alert,
  Paper,
  Badge,
  Tooltip,
  Stack,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  MenuItem,
  Select,
  FormControl,
  InputLabel,
} from '@mui/material';
import {
  Search,
  Add,
  FilterList,
  Close,
  LocalShipping,
  CheckCircle,
  Schedule,
  Warehouse,
  TrendingUp,
  PersonAdd,
  PriorityHigh,
  QrCode2,
  Download,
  Warning,
  KeyboardArrowDown,
} from '@mui/icons-material';
import { ordersAPI, couriersAPI } from '../services/api';
import { tokens } from '../theme';
import StatusBadge from '../components/StatusBadge';
import OrdersMap from '../components/OrdersMap';
import QRScannerModal from '../components/QRScannerModal';

const Orders = () => {
  const [orders, setOrders] = useState([]);
  const [filteredOrders, setFilteredOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [filterStatus, setFilterStatus] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [snackbar, setSnackbar] = useState({ open: false, message: '', severity: 'success' });
  const [actionLoading, setActionLoading] = useState(false);
  const [qrScannerOpen, setQrScannerOpen] = useState(false);
  const [orderToAssign, setOrderToAssign] = useState(null);
  const [manualAssignOpen, setManualAssignOpen] = useState(false);
  const [couriers, setCouriers] = useState([]);
  const [selectedCourierId, setSelectedCourierId] = useState('');
  const [orderQrCode, setOrderQrCode] = useState(null);
  const [qrLoading, setQrLoading] = useState(false);
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [orderToDelete, setOrderToDelete] = useState(null);
  const [showScrollIndicator, setShowScrollIndicator] = useState(true);
  const selectedOrderRef = useRef(null);
  const detailsCardRef = useRef(null);
  const [addOrderDialogOpen, setAddOrderDialogOpen] = useState(false);
  const [newOrderData, setNewOrderData] = useState({
    pickup_address: '',
    pickup_contact: '',
    pickup_phone: '',
    dropoff_address: '',
    dropoff_contact: '',
    dropoff_phone: '',
    recipient_name: '',
    recipient_phone: '',
    package_description: '',
    delivery_notes: '',
  });

  const fetchOrders = useCallback(async ({ silent = false } = {}) => {
    if (!silent) {
      setLoading(true);
    }
    try {
      const currentSelectedId = selectedOrderRef.current;
      const response = await ordersAPI.getAll();
      const orderList = response.data ?? [];
      setOrders(orderList);
      setFilteredOrders(orderList);

      const nextSelected = currentSelectedId
        ? orderList.find((order) => order.id === currentSelectedId)
        : null;

      if (orderList.length === 0) {
        setSelectedOrder(null);
      } else if (nextSelected) {
        setSelectedOrder(nextSelected);
      }
      // Убрали автоматический выбор первого заказа
    } catch (error) {
      console.error('Error fetching orders:', error);
      setSnackbar({ open: true, message: 'Ошибка загрузки заказов', severity: 'error' });
    } finally {
      if (!silent) {
        setLoading(false);
      }
    }
  }, []);

  useEffect(() => {
    fetchOrders();
    fetchCouriers();
  }, [fetchOrders]);

  const fetchCouriers = async () => {
    try {
      const response = await couriersAPI.getAll();
      setCouriers(response.data || []);
    } catch (error) {
      console.error('Error fetching couriers:', error);
    }
  };

  useEffect(() => {
    let filtered = orders;

    // Filter by status
    if (filterStatus !== 'all') {
      filtered = filtered.filter((o) => {
        if (filterStatus === 'in_transit') {
          return ['assigned', 'picked_up', 'in_transit', 'with_courier', 'in_delivery'].includes(o.status);
        }
        if (filterStatus === 'urgent') {
          return isOrderUrgent(o);
        }
        return o.status === filterStatus;
      });
    }

    // Filter by search
    if (searchQuery) {
      filtered = filtered.filter((o) =>
        o.tracking_number?.toLowerCase().includes(searchQuery.toLowerCase()) ||
        o.recipient_name?.toLowerCase().includes(searchQuery.toLowerCase()) ||
        o.dropoff_address?.toLowerCase().includes(searchQuery.toLowerCase())
      );
    }

    setFilteredOrders(filtered);
    if (filtered.length === 0) {
      if (selectedOrder) {
        setSelectedOrder(null);
      }
    } else if (selectedOrder && !filtered.some((order) => order.id === selectedOrder.id)) {
      // Если выбранный заказ больше не в отфильтрованном списке, убираем выбор
      setSelectedOrder(null);
    }
  }, [filterStatus, searchQuery, orders, selectedOrder]);

  useEffect(() => {
    selectedOrderRef.current = selectedOrder?.id ?? null;
    setShowScrollIndicator(true); // Reset scroll indicator when order changes
    if (detailsCardRef.current) {
      detailsCardRef.current.scrollTop = 0; // Scroll to top when new order is selected
    }
  }, [selectedOrder]);

  const isOrderUrgent = (order) => {
    if (order.is_urgent) return true;
    if (order.status === 'delivered') return false;
    const hoursSinceCreated = (new Date() - new Date(order.created_at)) / (1000 * 60 * 60);
    return hoursSinceCreated >= 4;
  };

  const getFilterCount = (status) => {
    if (status === 'all') return orders.length;
    if (status === 'in_transit') {
      return orders.filter((o) => ['assigned', 'picked_up', 'in_transit', 'with_courier', 'in_delivery'].includes(o.status)).length;
    }
    if (status === 'urgent') {
      return orders.filter((o) => isOrderUrgent(o)).length;
    }
    return orders.filter((o) => o.status === status).length;
  };

  const stats = {
    total: orders.length,
    inTransit: orders.filter((o) => ['assigned', 'picked_up', 'in_transit', 'with_courier', 'in_delivery'].includes(o.status)).length,
    delivered: orders.filter((o) => o.status === 'delivered').length,
    atWarehouse: orders.filter((o) => ['created', 'at_warehouse', 'sorted'].includes(o.status)).length,
    urgent: orders.filter((o) => isOrderUrgent(o)).length,
  };

  const handleAssignCourier = async (order) => {
    const target = order ?? selectedOrder;
    if (!target) return;

    // Открываем QR-сканер
    setOrderToAssign(target);
    setQrScannerOpen(true);
  };

  const handleQRScan = async (qrData) => {
    if (!orderToAssign) return;

    try {
      // QR-код должен содержать ID курьера
      let courierId = qrData;

      // Если отсканирован QR курьера в формате "COURIER:123"
      if (qrData.startsWith('COURIER:')) {
        courierId = qrData.replace('COURIER:', '');
      }

      setActionLoading(true);
      setQrScannerOpen(false);

      await ordersAPI.assignCourier(orderToAssign.id, courierId);
      setSnackbar({ open: true, message: `Заказ назначен курьеру #${courierId}`, severity: 'success' });
      await fetchOrders({ silent: true });
      setOrderToAssign(null);
    } catch (error) {
      console.error('Error assigning courier:', error);

      // Извлекаем сообщение об ошибке из ответа
      let errorMessage = 'Ошибка назначения курьера';
      if (error.response?.data?.error) {
        errorMessage = error.response.data.error;
      } else if (error.message) {
        errorMessage = error.message;
      }

      setSnackbar({ open: true, message: errorMessage, severity: 'error' });
      setQrScannerOpen(false);
      setOrderToAssign(null);
    } finally {
      setActionLoading(false);
    }
  };

  const handleManualAssign = (order) => {
    const target = order ?? selectedOrder;
    if (!target) return;

    setOrderToAssign(target);
    setSelectedCourierId('');
    setManualAssignOpen(true);
  };

  const handleConfirmManualAssign = async () => {
    if (!orderToAssign || !selectedCourierId) return;

    try {
      setActionLoading(true);
      await ordersAPI.assignCourier(orderToAssign.id, selectedCourierId);

      const courier = couriers.find(c => c.id === parseInt(selectedCourierId));
      const courierName = courier?.full_name || `#${selectedCourierId}`;

      setSnackbar({ open: true, message: `Заказ назначен курьеру ${courierName}`, severity: 'success' });
      await fetchOrders({ silent: true });
      setManualAssignOpen(false);
      setOrderToAssign(null);
      setSelectedCourierId('');
    } catch (error) {
      console.error('Error assigning courier:', error);

      // Извлекаем сообщение об ошибке из ответа
      let errorMessage = 'Ошибка назначения курьера';
      if (error.response?.data?.error) {
        errorMessage = error.response.data.error;
      } else if (error.message) {
        errorMessage = error.message;
      }

      setSnackbar({ open: true, message: errorMessage, severity: 'error' });
    } finally {
      setActionLoading(false);
    }
  };

  const handleOpenDeleteDialog = (order) => {
    const target = order ?? selectedOrder;
    if (!target) return;
    setOrderToDelete(target);
    setDeleteDialogOpen(true);
  };

  const handleCloseDeleteDialog = () => {
    setDeleteDialogOpen(false);
    setOrderToDelete(null);
  };

  const handleConfirmDelete = async () => {
    if (!orderToDelete) return;

    try {
      setActionLoading(true);
      await ordersAPI.delete(orderToDelete.id);
      setSnackbar({ open: true, message: 'Заказ успешно удален', severity: 'success' });
      await fetchOrders({ silent: true });
      if (selectedOrder?.id === orderToDelete.id) {
        setSelectedOrder(null);
      }
      handleCloseDeleteDialog();
    } catch (error) {
      console.error('Error deleting order:', error);
      setSnackbar({ open: true, message: 'Ошибка удаления заказа', severity: 'error' });
    } finally {
      setActionLoading(false);
    }
  };

  const handleDeleteOrder = handleOpenDeleteDialog;

  const handleOpenOrder = async (order) => {
    if (!order) return;
    setSelectedOrder(order);
    setOrderQrCode(null); // Сброс предыдущего QR

    // Загружаем QR-код заказа
    if (order.id) {
      setQrLoading(true);
      try {
        const response = await ordersAPI.getOrderQRCode(order.id);
        setOrderQrCode(response.data.qr_code_url);
      } catch (error) {
        console.error('Error loading QR code:', error);
        // Не показываем ошибку пользователю, просто не отображаем QR
      } finally {
        setQrLoading(false);
      }
    }
  };

  const handleCloseSnackbar = () => {
    setSnackbar({ ...snackbar, open: false });
  };

  const handleAddLoad = () => {
    setAddOrderDialogOpen(true);
  };

  const handleCloseAddDialog = () => {
    setAddOrderDialogOpen(false);
    setNewOrderData({
      pickup_address: '',
      pickup_contact: '',
      pickup_phone: '',
      dropoff_address: '',
      dropoff_contact: '',
      dropoff_phone: '',
      recipient_name: '',
      recipient_phone: '',
      package_description: '',
      delivery_notes: '',
    });
  };

  const handleNewOrderChange = (field, value) => {
    setNewOrderData(prev => ({ ...prev, [field]: value }));
  };

  const handleCreateOrder = async () => {
    try {
      setActionLoading(true);
      await ordersAPI.create(newOrderData);
      setSnackbar({ open: true, message: 'Заказ успешно создан', severity: 'success' });
      handleCloseAddDialog();
      fetchOrders();
    } catch (error) {
      console.error('Error creating order:', error);
      setSnackbar({ open: true, message: 'Ошибка создания заказа', severity: 'error' });
    } finally {
      setActionLoading(false);
    }
  };

  if (loading) {
    return (
      <Box
        display="flex"
        flexDirection="column"
        justifyContent="center"
        alignItems="center"
        minHeight="80vh"
        gap={2}
      >
        <CircularProgress
          size={48}
          thickness={4}
          sx={{
            color: tokens.colors.primaryYellow,
            '& .MuiCircularProgress-circle': {
              strokeLinecap: 'round',
            },
          }}
        />
        <Typography variant="body2" sx={{ color: tokens.colors.textMuted, fontWeight: 500 }}>
          Загрузка заказов...
        </Typography>
      </Box>
    );
  }

  return (
    <Box sx={{
      position: 'fixed',
      top: 64,
      left: 0,
      right: 0,
      bottom: 0,
      overflow: 'hidden',
      bgcolor: tokens.colors.bg
    }}>
      {/* Sidebar Panel */}
        <Box
          sx={{
            position: 'fixed',
            left: 0,
            top: 64,
            bottom: 0,
            width: { xs: '100vw', sm: 400 },
            maxWidth: 400,
            bgcolor: tokens.colors.card,
            borderRight: `1px solid ${tokens.colors.border}`,
            display: 'flex',
            flexDirection: 'column',
            overflow: 'hidden',
            boxShadow: '4px 0 24px rgba(0,0,0,0.08)',
            zIndex: 1000,
          }}
        >
          {/* Header with Stats */}
          <Box sx={{ p: 2.5, pb: 2 }}>
            <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 2.5, fontSize: '1.5rem' }}>
              Заказы
            </Typography>


            {/* Search */}
            <TextField
              fullWidth
              placeholder="Поиск по номеру, адресу..."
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
                mb: 2,
                '& .MuiOutlinedInput-root': {
                  borderRadius: `${tokens.borderRadius.element}px`,
                  bgcolor: tokens.colors.bg,
                  border: `1px solid ${tokens.colors.border}`,
                  '&:hover': {
                    borderColor: tokens.colors.textMuted,
                  },
                  '&.Mui-focused': {
                    borderColor: tokens.colors.primary,
                  },
                },
                '& .MuiOutlinedInput-input': {
                  py: 1.25,
                  fontSize: '0.875rem',
                },
              }}
            />

            {/* Filter Chips */}
            <Stack direction="row" spacing={0.75} sx={{ overflowX: 'auto', pb: 0.5, '&::-webkit-scrollbar': { display: 'none' }, msOverflowStyle: 'none', scrollbarWidth: 'none' }}>
              <Chip
                label={`Все ${getFilterCount('all')}`}
                onClick={() => setFilterStatus('all')}
                sx={{
                  flexShrink: 0,
                  bgcolor: filterStatus === 'all' ? tokens.colors.primary : 'transparent',
                  color: filterStatus === 'all' ? 'white' : tokens.colors.textSecondary,
                  border: `1px solid ${filterStatus === 'all' ? tokens.colors.primary : tokens.colors.border}`,
                  fontWeight: 600,
                  fontSize: '0.7rem',
                  height: 28,
                  transition: 'all 0.2s',
                  '&:hover': {
                    bgcolor: filterStatus === 'all' ? tokens.colors.primaryHover : tokens.colors.bg,
                  },
                }}
              />
              <Chip
                label={`В пути ${getFilterCount('in_transit')}`}
                onClick={() => setFilterStatus('in_transit')}
                sx={{
                  flexShrink: 0,
                  bgcolor: filterStatus === 'in_transit' ? '#F97316' : 'transparent',
                  color: filterStatus === 'in_transit' ? 'white' : tokens.colors.textSecondary,
                  border: `1px solid ${filterStatus === 'in_transit' ? '#F97316' : tokens.colors.border}`,
                  fontWeight: 600,
                  fontSize: '0.7rem',
                  height: 28,
                  transition: 'all 0.2s',
                  '&:hover': {
                    bgcolor: filterStatus === 'in_transit' ? '#EA580C' : tokens.colors.bg,
                  },
                }}
              />
              <Chip
                label={`Доставлено ${getFilterCount('delivered')}`}
                onClick={() => setFilterStatus('delivered')}
                sx={{
                  flexShrink: 0,
                  bgcolor: filterStatus === 'delivered' ? '#10B981' : 'transparent',
                  color: filterStatus === 'delivered' ? 'white' : tokens.colors.textSecondary,
                  border: `1px solid ${filterStatus === 'delivered' ? '#10B981' : tokens.colors.border}`,
                  fontWeight: 600,
                  fontSize: '0.7rem',
                  height: 28,
                  transition: 'all 0.2s',
                  '&:hover': {
                    bgcolor: filterStatus === 'delivered' ? '#059669' : tokens.colors.bg,
                  },
                }}
              />
              <Chip
                label={`Срочное ${getFilterCount('urgent')}`}
                onClick={() => setFilterStatus('urgent')}
                icon={<Schedule sx={{ fontSize: 14 }} />}
                sx={{
                  flexShrink: 0,
                  bgcolor: filterStatus === 'urgent' ? '#F59E0B' : 'transparent',
                  color: filterStatus === 'urgent' ? 'white' : tokens.colors.textSecondary,
                  border: `1px solid ${filterStatus === 'urgent' ? '#F59E0B' : tokens.colors.border}`,
                  fontWeight: 600,
                  fontSize: '0.7rem',
                  height: 28,
                  transition: 'all 0.2s',
                  '& .MuiChip-icon': {
                    color: filterStatus === 'urgent' ? 'white' : tokens.colors.textSecondary,
                  },
                  '&:hover': {
                    bgcolor: filterStatus === 'urgent' ? '#D97706' : tokens.colors.bg,
                  },
                }}
              />
            </Stack>
          </Box>

          <Divider />

          {/* Order List */}
          <Box sx={{ flex: 1, overflow: 'auto', p: 2 }}>
            {filteredOrders.length === 0 ? (
              <Box sx={{ textAlign: 'center', mt: 8, py: 4 }}>
                <Box
                  sx={{
                    width: 64,
                    height: 64,
                    borderRadius: '50%',
                    bgcolor: tokens.colors.bg,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    margin: '0 auto 16px',
                  }}
                >
                  <Search sx={{ fontSize: 32, color: tokens.colors.textMuted }} />
                </Box>
                <Typography variant="body1" sx={{ color: tokens.colors.textMuted, fontWeight: 600, mb: 0.5 }}>
                  Заказы не найдены
                </Typography>
                <Typography variant="body2" sx={{ color: tokens.colors.textLight, fontSize: '0.875rem' }}>
                  Попробуйте изменить фильтры
                </Typography>
              </Box>
            ) : (
              filteredOrders.map((order) => {
                const urgent = isOrderUrgent(order);
                return (
                <Paper
                  key={order.id}
                  elevation={0}
                  onClick={() => handleOpenOrder(order)}
                  sx={{
                    p: 2,
                    mb: 1.5,
                    cursor: 'pointer',
                    border: `2px solid ${urgent ? '#F59E0B' : selectedOrder?.id === order.id ? tokens.colors.primary : tokens.colors.border}`,
                    borderRadius: `${tokens.borderRadius.element}px`,
                    bgcolor: urgent ? '#FFFBEB' : selectedOrder?.id === order.id ? tokens.colors.primaryLight : tokens.colors.card,
                    transition: 'all 0.2s',
                    position: 'relative',
                    backgroundImage: urgent ? 'linear-gradient(135deg, #FFFBEB 0%, #FEF3C7 100%)' : 'none',
                    '&:hover': {
                      borderColor: urgent ? '#F59E0B' : tokens.colors.primary,
                      transform: 'translateX(4px)',
                      boxShadow: urgent ? '0 4px 12px rgba(245, 158, 11, 0.2)' : '0 4px 12px rgba(99, 102, 241, 0.15)',
                    },
                  }}
                >
                  <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 1 }}>
                    <Typography variant="subtitle2" sx={{ fontWeight: 700, color: urgent ? '#D97706' : tokens.colors.text, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap', flex: 1, mr: 1 }}>
                      {order.tracking_number || `#${order.id}`}
                    </Typography>
                    <Stack direction="row" alignItems="center" spacing={1} sx={{ flexShrink: 0 }}>
                      <StatusBadge status={order.status} />
                      {urgent && (
                        <Chip
                          icon={<Schedule sx={{ fontSize: 14 }} />}
                          label="Срочно"
                          size="small"
                          sx={{
                            bgcolor: '#F59E0B',
                            color: 'white',
                            fontWeight: 600,
                            fontSize: '0.75rem',
                            height: 24,
                            margin: 0,
                            '& .MuiChip-icon': {
                              color: 'white',
                            },
                          }}
                        />
                      )}
                    </Stack>
                  </Stack>
                  <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem', mb: 0.5 }}>
                    {order.recipient_name || 'Получатель не указан'}
                  </Typography>
                  <Typography variant="caption" sx={{ color: tokens.colors.textMuted, fontSize: '0.75rem' }}>
                    {order.dropoff_address || 'Адрес не указан'}
                  </Typography>
                </Paper>
                );
              })
            )}
          </Box>

          {/* Add Button */}
          <Box sx={{ p: 2, borderTop: `1px solid ${tokens.colors.border}` }}>
            <Button
              fullWidth
              variant="contained"
              startIcon={<Add />}
              onClick={handleAddLoad}
              sx={{
                bgcolor: tokens.colors.primary,
                color: 'white',
                py: 1.5,
                borderRadius: `${tokens.borderRadius.element}px`,
                textTransform: 'none',
                fontWeight: 600,
                fontSize: '0.875rem',
                boxShadow: '0 4px 12px rgba(99, 102, 241, 0.3)',
                '&:hover': {
                  bgcolor: tokens.colors.primaryHover,
                  boxShadow: '0 6px 16px rgba(99, 102, 241, 0.4)',
                  transform: 'translateY(-2px)',
                },
                transition: 'all 0.2s',
              }}
            >
              Добавить
            </Button>
          </Box>
        </Box>

      {/* Map Container */}
      <Box
        sx={{
          position: 'fixed',
          left: { xs: 0, sm: 400 },
          right: 0,
          top: 64,
          bottom: 0,
        }}
      >
        <OrdersMap
          orders={filteredOrders}
          selectedOrderId={selectedOrder?.id}
          onSelectOrder={handleOpenOrder}
          onAssignCourier={handleAssignCourier}
          onDeleteOrder={handleDeleteOrder}
          onOpenOrder={handleOpenOrder}
          isProcessing={actionLoading}
        />

        {/* Floating Order Details Card */}
        {selectedOrder && (
          <Paper
            ref={detailsCardRef}
            elevation={4}
            onScroll={(e) => {
              const element = e.target;
              const scrolledToBottom = element.scrollHeight - element.scrollTop <= element.clientHeight + 50;
              setShowScrollIndicator(!scrolledToBottom);
            }}
            sx={{
              position: 'absolute',
              bottom: { xs: 16, sm: 24 },
              right: { xs: 16, sm: 24 },
              width: { xs: 'calc(100% - 32px)', sm: 360 },
              maxWidth: 360,
              maxHeight: { xs: '40vh', sm: '50vh' },
              overflow: 'auto',
              borderRadius: `${tokens.borderRadius.card}px`,
              bgcolor: tokens.colors.card,
              boxShadow: '0 8px 32px rgba(0,0,0,0.12)',
              zIndex: 1000,
            }}
          >
            <Box sx={{ p: 2.5, borderBottom: `1px solid ${tokens.colors.border}`, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 0.5 }}>
                  <Typography variant="h6" sx={{ fontWeight: 700, color: tokens.colors.text }}>
                    {selectedOrder.tracking_number || `Заказ #${selectedOrder.id}`}
                  </Typography>
                </Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, height: 24 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', height: 24 }}>
                    <StatusBadge status={selectedOrder.status} />
                  </Box>
                  {isOrderUrgent(selectedOrder) && (
                    <Chip
                      icon={<Schedule sx={{ fontSize: 14 }} />}
                      label="Срочно"
                      size="small"
                      sx={{
                        bgcolor: '#F59E0B',
                        color: 'white',
                        fontWeight: 600,
                        fontSize: '0.75rem',
                        height: 24,
                        margin: 0,
                        verticalAlign: 'middle',
                        '& .MuiChip-icon': {
                          color: 'white',
                        },
                      }}
                    />
                  )}
                </Box>
              </Box>
              <IconButton
                size="small"
                onClick={(e) => {
                  e.stopPropagation();
                  setSelectedOrder(null);
                }}
                sx={{
                  width: 32,
                  height: 32,
                  '&:hover': { bgcolor: tokens.colors.bg }
                }}
              >
                <Close sx={{ fontSize: 20 }} />
              </IconButton>
            </Box>

            <Box sx={{ p: 2.5 }}>
              <Stack spacing={2}>
                {/* QR Code Section */}
                {(orderQrCode || qrLoading) && (
                  <Box sx={{
                    display: 'flex',
                    flexDirection: 'column',
                    alignItems: 'center',
                    bgcolor: tokens.colors.bg,
                    borderRadius: `${tokens.borderRadius.element}px`,
                    p: 2,
                    border: `1px solid ${tokens.colors.border}`
                  }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                      <QrCode2 sx={{ fontSize: 20, color: tokens.colors.primary }} />
                      <Typography variant="caption" sx={{ color: tokens.colors.textMuted, textTransform: 'uppercase', fontWeight: 600, fontSize: '0.75rem' }}>
                        QR-код заказа
                      </Typography>
                    </Box>
                    {qrLoading ? (
                      <CircularProgress size={120} sx={{ my: 2 }} />
                    ) : orderQrCode ? (
                      <>
                        <Box
                          component="img"
                          src={orderQrCode}
                          alt="Order QR Code"
                          sx={{
                            width: 180,
                            height: 180,
                            objectFit: 'contain',
                            bgcolor: 'white',
                            p: 1,
                            borderRadius: `${tokens.borderRadius.element}px`,
                          }}
                        />
                        <Button
                          size="small"
                          startIcon={<Download />}
                          onClick={() => window.open(orderQrCode, '_blank')}
                          sx={{
                            mt: 1.5,
                            textTransform: 'none',
                            fontSize: '0.75rem',
                            color: tokens.colors.primary
                          }}
                        >
                          Скачать QR-код
                        </Button>
                      </>
                    ) : null}
                  </Box>
                )}

                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textMuted, textTransform: 'uppercase', fontWeight: 600, fontSize: '0.7rem', mb: 0.5, display: 'block' }}>
                    Получатель
                  </Typography>
                  <Typography variant="body2" sx={{ fontWeight: 500 }}>
                    {selectedOrder.recipient_name || 'Не указан'}
                  </Typography>
                  {selectedOrder.recipient_phone && (
                    <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, fontSize: '0.875rem' }}>
                      {selectedOrder.recipient_phone}
                    </Typography>
                  )}
                </Box>

                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textMuted, textTransform: 'uppercase', fontWeight: 600, fontSize: '0.7rem', mb: 0.5, display: 'block' }}>
                    Адрес доставки
                  </Typography>
                  <Typography variant="body2" sx={{ fontWeight: 500 }}>
                    {selectedOrder.dropoff_address || 'Не указан'}
                  </Typography>
                </Box>

                {selectedOrder.weight && (
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textMuted, textTransform: 'uppercase', fontWeight: 600, fontSize: '0.7rem', mb: 0.5, display: 'block' }}>
                      Вес
                    </Typography>
                    <Typography variant="body2" sx={{ fontWeight: 500 }}>
                      {selectedOrder.weight} кг
                    </Typography>
                  </Box>
                )}

                {selectedOrder.delivery_notes && (
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textMuted, textTransform: 'uppercase', fontWeight: 600, fontSize: '0.7rem', mb: 0.5, display: 'block' }}>
                      Примечания
                    </Typography>
                    <Typography variant="body2" sx={{ fontWeight: 500 }}>
                      {selectedOrder.delivery_notes}
                    </Typography>
                  </Box>
                )}

                <Divider />

                <Stack spacing={1}>
                  <Button
                    fullWidth
                    variant="contained"
                    startIcon={<PersonAdd />}
                    onClick={() => handleManualAssign(selectedOrder)}
                    disabled={actionLoading}
                    sx={{
                      bgcolor: tokens.colors.primary,
                      color: 'white',
                      textTransform: 'none',
                      fontWeight: 600,
                      '&:hover': {
                        bgcolor: tokens.colors.primaryHover,
                      },
                    }}
                  >
                    Назначить курьера
                  </Button>
                  <Button
                    fullWidth
                    variant="outlined"
                    color="error"
                    onClick={() => handleDeleteOrder(selectedOrder)}
                    disabled={actionLoading}
                    sx={{
                      textTransform: 'none',
                      fontWeight: 600,
                    }}
                  >
                    Удалить заказ
                  </Button>
                </Stack>
              </Stack>
            </Box>
          </Paper>
        )}

        {/* Floating Scroll Indicator */}
        {selectedOrder && showScrollIndicator && (orderQrCode || qrLoading) && (
          <Box
            sx={{
              position: 'absolute',
              bottom: { xs: 32, sm: 40 },
              right: { xs: '50%', sm: 'calc(24px + 180px - 16px)' },
              transform: 'translateX(50%)',
              pointerEvents: 'auto',
              zIndex: 1001,
            }}
          >
            <Box
              onClick={() => {
                if (detailsCardRef.current) {
                  detailsCardRef.current.scrollTo({
                    top: detailsCardRef.current.scrollHeight,
                    behavior: 'smooth'
                  });
                }
              }}
              sx={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                width: 32,
                height: 32,
                bgcolor: tokens.colors.primary,
                borderRadius: '50%',
                boxShadow: '0 4px 12px rgba(0,0,0,0.3)',
                cursor: 'pointer',
                transition: 'all 0.2s ease',
                animation: 'bounce 2s infinite',
                '&:hover': {
                  transform: 'scale(1.1)',
                  boxShadow: '0 6px 16px rgba(0,0,0,0.4)',
                },
                '@keyframes bounce': {
                  '0%, 20%, 50%, 80%, 100%': {
                    transform: 'translateY(0)',
                  },
                  '40%': {
                    transform: 'translateY(-8px)',
                  },
                  '60%': {
                    transform: 'translateY(-4px)',
                  },
                },
              }}
            >
              <KeyboardArrowDown
                sx={{
                  color: 'white',
                  fontSize: 24,
                }}
              />
            </Box>
          </Box>
        )}
      </Box>

      {/* Snackbar for notifications */}
      <Snackbar
        open={snackbar.open}
        autoHideDuration={3000}
        onClose={handleCloseSnackbar}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
      >
        <Alert
          onClose={handleCloseSnackbar}
          severity={snackbar.severity}
          sx={{
            width: '100%',
            borderRadius: `${tokens.borderRadius.element}px`,
            boxShadow: '0 4px 12px rgba(0,0,0,0.15)',
          }}
        >
          {snackbar.message}
        </Alert>
      </Snackbar>

      {/* QR Scanner Modal for Courier Assignment */}
      <QRScannerModal
        open={qrScannerOpen}
        onClose={() => {
          setQrScannerOpen(false);
          setOrderToAssign(null);
        }}
        onScan={handleQRScan}
        title={orderToAssign ? `Сканировать QR курьера для заказа #${orderToAssign.id}` : 'Сканировать QR-код'}
      />

      {/* Manual Assign Dialog */}
      <Dialog
        open={manualAssignOpen}
        onClose={() => {
          setManualAssignOpen(false);
          setOrderToAssign(null);
          setSelectedCourierId('');
        }}
        maxWidth="sm"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
          },
        }}
      >
        <DialogTitle sx={{ pb: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
          <Box>
            <Typography variant="h6" sx={{ fontWeight: 600 }}>
              Назначить курьера вручную
            </Typography>
            {orderToAssign && (
              <Typography variant="body2" sx={{ color: tokens.colors.textMuted, mt: 0.5 }}>
                Заказ #{orderToAssign.tracking_number}
              </Typography>
            )}
          </Box>
          <IconButton
            onClick={() => {
              setManualAssignOpen(false);
              setOrderToAssign(null);
              setSelectedCourierId('');
            }}
            sx={{ mt: -1, mr: -1 }}
          >
            <Close />
          </IconButton>
        </DialogTitle>
        <DialogContent>
          <FormControl fullWidth sx={{ mt: 1 }}>
            <InputLabel id="courier-select-label">Выберите курьера</InputLabel>
            <Select
              labelId="courier-select-label"
              value={selectedCourierId}
              label="Выберите курьера"
              onChange={(e) => setSelectedCourierId(e.target.value)}
            >
              {couriers
                .filter(courier => courier.is_online) // Показываем только онлайн курьеров
                .map((courier) => (
                <MenuItem key={courier.id} value={courier.id}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, width: '100%' }}>
                    <Typography sx={{ fontWeight: 500, flex: 1 }}>
                      {courier.full_name || `Курьер #${courier.id}`}
                    </Typography>
                    <Chip
                      label="Онлайн"
                      size="small"
                      sx={{
                        height: 20,
                        fontSize: '0.7rem',
                        bgcolor: `${tokens.colors.success}15`,
                        color: tokens.colors.success,
                        fontWeight: 600,
                      }}
                    />
                  </Box>
                </MenuItem>
              ))}
              {couriers.filter(c => c.is_online).length === 0 && (
                <MenuItem disabled>
                  <Typography sx={{ color: tokens.colors.textMuted, fontSize: '0.875rem' }}>
                    Нет онлайн курьеров
                  </Typography>
                </MenuItem>
              )}
            </Select>
          </FormControl>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2.5 }}>
          <Button
            onClick={() => {
              setManualAssignOpen(false);
              setOrderToAssign(null);
              setSelectedCourierId('');
            }}
            sx={{ textTransform: 'none' }}
          >
            Отмена
          </Button>
          <Button
            onClick={handleConfirmManualAssign}
            variant="contained"
            disabled={!selectedCourierId || actionLoading}
            sx={{
              textTransform: 'none',
              bgcolor: tokens.colors.primary,
              '&:hover': {
                bgcolor: tokens.colors.primaryHover,
              },
            }}
          >
            Назначить
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete Confirmation Dialog */}
      <Dialog
        open={deleteDialogOpen}
        onClose={handleCloseDeleteDialog}
        maxWidth="sm"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.large}px`,
          },
        }}
      >
        <DialogTitle sx={{ pb: 1 }}>
          <Typography variant="h6" sx={{ fontWeight: 600 }}>
            Подтверждение удаления
          </Typography>
        </DialogTitle>
        <DialogContent>
          <Alert severity="warning" sx={{ mb: 2 }}>
            <Stack direction="row" alignItems="center" spacing={1}>
              <Warning sx={{ fontSize: 20 }} />
              <Typography variant="body2">
                Это действие нельзя отменить!
              </Typography>
            </Stack>
          </Alert>
          {orderToDelete && (
            <Box sx={{ mt: 2 }}>
              <Typography variant="body1" sx={{ mb: 1 }}>
                Вы точно хотите удалить заказ?
              </Typography>
              <Paper
                sx={{
                  p: 2,
                  bgcolor: tokens.colors.background,
                  border: `1px solid ${tokens.colors.border}`,
                }}
              >
                <Stack spacing={1}>
                  <Stack direction="row" justifyContent="space-between">
                    <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                      Номер заказа:
                    </Typography>
                    <Typography variant="body2" sx={{ fontWeight: 600 }}>
                      {orderToDelete.tracking_number || `#${orderToDelete.id}`}
                    </Typography>
                  </Stack>
                  {orderToDelete.recipient_name && (
                    <Stack direction="row" justifyContent="space-between">
                      <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                        Получатель:
                      </Typography>
                      <Typography variant="body2" sx={{ fontWeight: 600 }}>
                        {orderToDelete.recipient_name}
                      </Typography>
                    </Stack>
                  )}
                  {orderToDelete.dropoff_address && (
                    <Stack direction="row" justifyContent="space-between">
                      <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                        Адрес:
                      </Typography>
                      <Typography variant="body2" sx={{ fontWeight: 600, textAlign: 'right', maxWidth: '60%' }}>
                        {orderToDelete.dropoff_address}
                      </Typography>
                    </Stack>
                  )}
                </Stack>
              </Paper>
            </Box>
          )}
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2.5 }}>
          <Button
            onClick={handleCloseDeleteDialog}
            sx={{ textTransform: 'none' }}
            disabled={actionLoading}
          >
            Отмена
          </Button>
          <Button
            onClick={handleConfirmDelete}
            variant="contained"
            color="error"
            disabled={actionLoading}
            sx={{
              textTransform: 'none',
              fontWeight: 600,
            }}
          >
            Удалить
          </Button>
        </DialogActions>
      </Dialog>

      {/* Add Order Dialog */}
      <Dialog
        open={addOrderDialogOpen}
        onClose={handleCloseAddDialog}
        maxWidth="md"
        fullWidth
      >
        <DialogTitle sx={{ pb: 1 }}>
          <Typography variant="h6" sx={{ fontWeight: 700 }}>
            Создать новый заказ
          </Typography>
        </DialogTitle>
        <DialogContent>
          <Box sx={{ pt: 2 }}>
            <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 600, color: tokens.colors.primary }}>
              Информация о заборе
            </Typography>
            <Stack spacing={2} sx={{ mb: 3 }}>
              <TextField
                fullWidth
                label="Адрес забора"
                value={newOrderData.pickup_address}
                onChange={(e) => handleNewOrderChange('pickup_address', e.target.value)}
                required
              />
              <Stack direction="row" spacing={2}>
                <TextField
                  fullWidth
                  label="Контактное лицо"
                  value={newOrderData.pickup_contact}
                  onChange={(e) => handleNewOrderChange('pickup_contact', e.target.value)}
                />
                <TextField
                  fullWidth
                  label="Телефон"
                  value={newOrderData.pickup_phone}
                  onChange={(e) => handleNewOrderChange('pickup_phone', e.target.value)}
                />
              </Stack>
            </Stack>

            <Divider sx={{ my: 3 }} />

            <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 600, color: tokens.colors.primary }}>
              Информация о доставке
            </Typography>
            <Stack spacing={2} sx={{ mb: 3 }}>
              <TextField
                fullWidth
                label="Адрес доставки"
                value={newOrderData.dropoff_address}
                onChange={(e) => handleNewOrderChange('dropoff_address', e.target.value)}
                required
              />
              <Stack direction="row" spacing={2}>
                <TextField
                  fullWidth
                  label="Получатель"
                  value={newOrderData.recipient_name}
                  onChange={(e) => handleNewOrderChange('recipient_name', e.target.value)}
                />
                <TextField
                  fullWidth
                  label="Телефон получателя"
                  value={newOrderData.recipient_phone}
                  onChange={(e) => handleNewOrderChange('recipient_phone', e.target.value)}
                  required
                />
              </Stack>
            </Stack>

            <Divider sx={{ my: 3 }} />

            <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 600, color: tokens.colors.primary }}>
              Дополнительная информация
            </Typography>
            <Stack spacing={2}>
              <TextField
                fullWidth
                label="Описание груза"
                value={newOrderData.package_description}
                onChange={(e) => handleNewOrderChange('package_description', e.target.value)}
                multiline
                rows={2}
              />
              <TextField
                fullWidth
                label="Комментарий к доставке"
                value={newOrderData.delivery_notes}
                onChange={(e) => handleNewOrderChange('delivery_notes', e.target.value)}
                multiline
                rows={2}
              />
            </Stack>
          </Box>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button
            onClick={handleCloseAddDialog}
            disabled={actionLoading}
            sx={{ textTransform: 'none' }}
          >
            Отмена
          </Button>
          <Button
            onClick={handleCreateOrder}
            variant="contained"
            disabled={actionLoading || !newOrderData.pickup_address || !newOrderData.dropoff_address || !newOrderData.recipient_phone}
            sx={{
              textTransform: 'none',
              fontWeight: 600,
              bgcolor: tokens.colors.primary,
            }}
          >
            {actionLoading ? <CircularProgress size={20} /> : 'Создать заказ'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
};

export default Orders;
