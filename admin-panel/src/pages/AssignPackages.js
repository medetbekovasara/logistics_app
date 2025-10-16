import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Paper,
  Button,
  Stepper,
  Step,
  StepLabel,
  Alert,
  Card,
  CardContent,
  Stack,
  Chip,
  IconButton,
  List,
  ListItem,
  ListItemText,
  Divider,
  CircularProgress,
} from '@mui/material';
import {
  QrCodeScanner,
  CheckCircle,
  Delete,
  Send,
  ArrowBack,
} from '@mui/icons-material';
import { ordersAPI, couriersAPI } from '../services/api';
import { tokens } from '../theme';
import QRScannerModal from '../components/QRScannerModal';
import StatusBadge from '../components/StatusBadge';

const AssignPackages = () => {
  const [activeStep, setActiveStep] = useState(0);
  const [qrScannerOpen, setQrScannerOpen] = useState(false);
  const [scanMode, setScanMode] = useState('courier'); // 'courier' | 'package'

  const [selectedCourier, setSelectedCourier] = useState(null);
  const [scannedPackages, setScannedPackages] = useState([]);
  const [availableOrders, setAvailableOrders] = useState([]);

  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(null);

  const steps = ['Сканировать QR курьера', 'Сканировать посылки', 'Подтверждение'];

  useEffect(() => {
    if (selectedCourier) {
      fetchAvailableOrders();
    }
  }, [selectedCourier]);

  const fetchAvailableOrders = async () => {
    try {
      setLoading(true);
      const response = await ordersAPI.getAll();
      // Фильтруем только отсортированные заказы
      const sorted = response.data.filter(order =>
        order.status === 'sorted' || order.status === 'at_warehouse'
      );
      setAvailableOrders(sorted);
    } catch (err) {
      console.error('Error fetching orders:', err);
      setError('Ошибка загрузки заказов');
    } finally {
      setLoading(false);
    }
  };

  const handleStartScanCourier = () => {
    setScanMode('courier');
    setQrScannerOpen(true);
  };

  const handleStartScanPackage = () => {
    setScanMode('package');
    setQrScannerOpen(true);
  };

  const handleQRScan = async (qrData) => {
    if (scanMode === 'courier') {
      await handleCourierScan(qrData);
    } else if (scanMode === 'package') {
      await handlePackageScan(qrData);
    }
  };

  const handleCourierScan = async (qrData) => {
    try {
      let courierId = qrData;

      // Если QR в формате "COURIER:123"
      if (qrData.startsWith('COURIER:')) {
        courierId = qrData.replace('COURIER:', '');
      }

      setLoading(true);
      const response = await couriersAPI.getById(courierId);

      setSelectedCourier(response.data);
      setActiveStep(1);
      setQrScannerOpen(false);
      setSuccess(`Курьер выбран: ${response.data.full_name}`);
      setError(null);
    } catch (err) {
      console.error('Error scanning courier:', err);
      setError('Курьер не найден. Проверьте QR-код');
    } finally {
      setLoading(false);
    }
  };

  const handlePackageScan = async (qrData) => {
    try {
      // QR посылки может быть в формате "ORD123456" или tracking_number
      let trackingNumber = qrData;

      if (qrData.startsWith('ORDER:')) {
        trackingNumber = qrData.replace('ORDER:', '');
      }

      // Проверяем, не добавлена ли уже эта посылка
      if (scannedPackages.find(p => p.tracking_number === trackingNumber)) {
        setError('Эта посылка уже отсканирована');
        return;
      }

      // Ищем заказ в доступных
      const order = availableOrders.find(o => o.tracking_number === trackingNumber);

      if (!order) {
        setError('Посылка не найдена или уже назначена');
        return;
      }

      // Добавляем в список отсканированных
      setScannedPackages([...scannedPackages, order]);
      setSuccess(`Посылка добавлена: ${trackingNumber}`);
      setError(null);
      setQrScannerOpen(false);

    } catch (err) {
      console.error('Error scanning package:', err);
      setError('Ошибка сканирования посылки');
    }
  };

  const handleRemovePackage = (orderId) => {
    setScannedPackages(scannedPackages.filter(p => p.id !== orderId));
  };

  const handleConfirmAssignment = async () => {
    if (!selectedCourier || scannedPackages.length === 0) {
      setError('Выберите курьера и отсканируйте хотя бы одну посылку');
      return;
    }

    try {
      setLoading(true);

      // Назначаем каждую посылку курьеру
      for (const pkg of scannedPackages) {
        await ordersAPI.assignCourier(pkg.id, selectedCourier.id);
      }

      setSuccess(`Успешно назначено ${scannedPackages.length} посылок курьеру ${selectedCourier.full_name}`);
      setActiveStep(2);

      // Очищаем через 3 секунды и начинаем заново
      setTimeout(() => {
        handleReset();
      }, 3000);

    } catch (err) {
      console.error('Error assigning packages:', err);
      setError('Ошибка назначения посылок');
    } finally {
      setLoading(false);
    }
  };

  const handleReset = () => {
    setActiveStep(0);
    setSelectedCourier(null);
    setScannedPackages([]);
    setAvailableOrders([]);
    setError(null);
    setSuccess(null);
  };

  return (
    <Box sx={{ p: 3 }}>
      {/* Header */}
      <Box sx={{ mb: 4 }}>
        <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 1 }}>
          Назначение посылок курьеру
        </Typography>
        <Typography variant="body1" sx={{ color: tokens.colors.textSecondary }}>
          Отсканируйте QR-код курьера, затем QR-коды посылок
        </Typography>
      </Box>

      {/* Stepper */}
      <Paper elevation={0} sx={{ p: 3, mb: 3, border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px` }}>
        <Stepper activeStep={activeStep}>
          {steps.map((label) => (
            <Step key={label}>
              <StepLabel>{label}</StepLabel>
            </Step>
          ))}
        </Stepper>
      </Paper>

      {/* Alerts */}
      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}

      {success && (
        <Alert severity="success" sx={{ mb: 2 }} onClose={() => setSuccess(null)}>
          {success}
        </Alert>
      )}

      {/* Step 0: Scan Courier */}
      {activeStep === 0 && (
        <Paper elevation={0} sx={{ p: 4, textAlign: 'center', border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px` }}>
          <QrCodeScanner sx={{ fontSize: 64, color: tokens.colors.primary, mb: 2 }} />
          <Typography variant="h5" sx={{ fontWeight: 600, mb: 2 }}>
            Шаг 1: Отсканируйте QR-код курьера
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, mb: 3 }}>
            Наведите камеру на QR-код курьера для начала процесса
          </Typography>
          <Button
            variant="contained"
            size="large"
            startIcon={<QrCodeScanner />}
            onClick={handleStartScanCourier}
            sx={{
              bgcolor: tokens.colors.primary,
              textTransform: 'none',
              fontWeight: 600,
              px: 4,
              py: 1.5,
            }}
          >
            Сканировать QR курьера
          </Button>
        </Paper>
      )}

      {/* Step 1: Scan Packages */}
      {activeStep === 1 && selectedCourier && (
        <Box>
          {/* Courier Info */}
          <Card elevation={0} sx={{ mb: 3, border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px` }}>
            <CardContent>
              <Stack direction="row" justifyContent="space-between" alignItems="center">
                <Box>
                  <Typography variant="subtitle2" sx={{ color: tokens.colors.textMuted, mb: 0.5 }}>
                    Выбран курьер
                  </Typography>
                  <Typography variant="h5" sx={{ fontWeight: 700 }}>
                    {selectedCourier.full_name}
                  </Typography>
                  <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                    ID: {selectedCourier.id} • {selectedCourier.phone_number}
                  </Typography>
                </Box>
                <IconButton onClick={handleReset}>
                  <ArrowBack />
                </IconButton>
              </Stack>
            </CardContent>
          </Card>

          <Stack direction="row" spacing={3}>
            {/* Scan Section */}
            <Paper elevation={0} sx={{ flex: 1, p: 3, textAlign: 'center', border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px` }}>
              <QrCodeScanner sx={{ fontSize: 48, color: tokens.colors.primary, mb: 2 }} />
              <Typography variant="h6" sx={{ fontWeight: 600, mb: 1 }}>
                Сканируйте посылки
              </Typography>
              <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, mb: 3 }}>
                Отсканировано: {scannedPackages.length}
              </Typography>
              <Button
                variant="contained"
                startIcon={<QrCodeScanner />}
                onClick={handleStartScanPackage}
                disabled={loading}
                sx={{
                  bgcolor: tokens.colors.primary,
                  textTransform: 'none',
                  fontWeight: 600,
                  mb: 2,
                }}
              >
                Сканировать посылку
              </Button>

              {scannedPackages.length > 0 && (
                <Button
                  fullWidth
                  variant="contained"
                  color="success"
                  startIcon={<Send />}
                  onClick={handleConfirmAssignment}
                  disabled={loading}
                  sx={{
                    textTransform: 'none',
                    fontWeight: 600,
                  }}
                >
                  Передать курьеру ({scannedPackages.length})
                </Button>
              )}
            </Paper>

            {/* Scanned Packages List */}
            <Paper elevation={0} sx={{ flex: 1, border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px`, maxHeight: 500, overflow: 'auto' }}>
              <Box sx={{ p: 2, borderBottom: `1px solid ${tokens.colors.border}` }}>
                <Typography variant="h6" sx={{ fontWeight: 600 }}>
                  Отсканированные посылки
                </Typography>
              </Box>

              {scannedPackages.length === 0 ? (
                <Box sx={{ p: 4, textAlign: 'center' }}>
                  <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                    Посылки не отсканированы
                  </Typography>
                </Box>
              ) : (
                <List>
                  {scannedPackages.map((pkg, index) => (
                    <React.Fragment key={pkg.id}>
                      <ListItem
                        secondaryAction={
                          <IconButton edge="end" onClick={() => handleRemovePackage(pkg.id)}>
                            <Delete />
                          </IconButton>
                        }
                      >
                        <ListItemText
                          primary={
                            <Stack direction="row" spacing={1} alignItems="center">
                              <Typography variant="body1" sx={{ fontWeight: 600 }}>
                                {pkg.tracking_number}
                              </Typography>
                              <StatusBadge status={pkg.status} />
                            </Stack>
                          }
                          secondary={
                            <>
                              <Typography variant="body2" component="span">
                                {pkg.recipient_name}
                              </Typography>
                              <br />
                              <Typography variant="caption" component="span" sx={{ color: tokens.colors.textMuted }}>
                                {pkg.dropoff_address}
                              </Typography>
                            </>
                          }
                        />
                      </ListItem>
                      {index < scannedPackages.length - 1 && <Divider />}
                    </React.Fragment>
                  ))}
                </List>
              )}
            </Paper>
          </Stack>
        </Box>
      )}

      {/* Step 2: Success */}
      {activeStep === 2 && (
        <Paper elevation={0} sx={{ p: 4, textAlign: 'center', border: `1px solid ${tokens.colors.border}`, borderRadius: `${tokens.borderRadius.card}px` }}>
          <CheckCircle sx={{ fontSize: 64, color: tokens.colors.success, mb: 2 }} />
          <Typography variant="h5" sx={{ fontWeight: 600, mb: 2 }}>
            Посылки успешно переданы!
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, mb: 3 }}>
            {scannedPackages.length} посылок назначены курьеру {selectedCourier?.full_name}
          </Typography>
          <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
            Переход к новому назначению...
          </Typography>
        </Paper>
      )}

      {/* QR Scanner Modal */}
      <QRScannerModal
        open={qrScannerOpen}
        onClose={() => setQrScannerOpen(false)}
        onScan={handleQRScan}
        title={scanMode === 'courier' ? 'Сканировать QR курьера' : 'Сканировать QR посылки'}
      />

      {loading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', mt: 3 }}>
          <CircularProgress />
        </Box>
      )}
    </Box>
  );
};

export default AssignPackages;
