import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Grid,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Avatar,
  Rating,
  TextField,
  InputAdornment,
  Dialog,
  DialogTitle,
  DialogContent,
  IconButton,
  Divider,
  Tabs,
  Tab,
  Button,
} from '@mui/material';
import {
  Search,
  Close,
  Person,
  LocationOn,
  DirectionsCar,
  Assessment,
  Description,
  PhoneAndroid,
  QrCode2,
  Download,
} from '@mui/icons-material';
import { QRCodeSVG } from 'qrcode.react';
import { couriersAPI } from '../services/api';
import { tokens } from '../theme';

const Couriers = () => {
  const [couriers, setCouriers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCourier, setSelectedCourier] = useState(null);
  const [detailTab, setDetailTab] = useState(0);

  useEffect(() => {
    fetchCouriers();

    // Автообновление каждые 15 секунд
    const interval = setInterval(() => {
      fetchCouriers();
    }, 15000);

    return () => clearInterval(interval);
  }, []);

  const fetchCouriers = async () => {
    try {
      const response = await couriersAPI.getAll();
      setCouriers(response.data);
    } catch (error) {
      console.error('Error fetching couriers:', error);
    } finally {
      setLoading(false);
    }
  };

  const filteredCouriers = couriers.filter((courier) =>
    searchQuery === '' ||
    courier.full_name?.toLowerCase().includes(searchQuery.toLowerCase()) ||
    courier.phone_number?.includes(searchQuery) ||
    courier.id?.toString().includes(searchQuery)
  );

  const handleDownloadQR = (courierId, courierName) => {
    const svg = document.getElementById(`qr-courier-${courierId}`);
    if (!svg) return;

    const svgData = new XMLSerializer().serializeToString(svg);
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    const img = new Image();

    img.onload = () => {
      canvas.width = img.width;
      canvas.height = img.height;
      ctx.drawImage(img, 0, 0);
      const pngFile = canvas.toDataURL('image/png');

      const downloadLink = document.createElement('a');
      downloadLink.download = `courier_${courierId}_${courierName}.png`;
      downloadLink.href = pngFile;
      downloadLink.click();
    };

    img.src = 'data:image/svg+xml;base64,' + btoa(unescape(encodeURIComponent(svgData)));
  };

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
            Курьеры
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, fontSize: '0.9375rem' }}>
            Управление курьерами и их статусами
          </Typography>
        </Box>
      </Box>

      {/* Search */}
      <Box sx={{ mb: 3 }}>
        <TextField
          fullWidth
          placeholder="Поиск курьеров..."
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
            maxWidth: 500,
            '& .MuiOutlinedInput-root': {
              borderRadius: `${tokens.borderRadius.element}px`,
              bgcolor: tokens.colors.card,
            },
          }}
        />
      </Box>

      {/* Couriers List */}
      <Grid container spacing={2}>
        {filteredCouriers.map((courier) => (
          <Grid item xs={12} key={courier.id}>
            <Card
              sx={{
                borderRadius: `${tokens.borderRadius.card}px`,
                borderLeft: `4px solid ${courier.is_online ? tokens.colors.success : tokens.colors.textMuted}`,
                border: `1px solid ${tokens.colors.border}`,
                transition: 'all 0.2s',
                height: 80,
                display: 'flex',
                flexDirection: 'column',
                '&:hover': {
                  boxShadow: '0 4px 12px rgba(0,0,0,0.08)',
                  transform: 'translateY(-2px)',
                },
              }}
            >
              <CardContent
                sx={{ p: 2.5, height: '100%', display: 'flex', alignItems: 'center', width: '100%', cursor: 'pointer' }}
                onClick={() => setSelectedCourier(courier)}
              >
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, width: '100%' }}>
                  {/* Photo */}
                  <Avatar
                    src={courier.photo_url || undefined}
                    sx={{
                      width: 50,
                      height: 50,
                      border: `2px solid ${courier.is_online ? tokens.colors.success : tokens.colors.border}`,
                    }}
                  >
                    {!courier.photo_url && courier.full_name?.[0]?.toUpperCase()}
                  </Avatar>

                  {/* Name & ID */}
                  <Box sx={{ width: 200, flexShrink: 0 }}>
                    <Typography variant="h6" sx={{ fontWeight: 600, fontSize: '0.9375rem', mb: 0.5, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                      {courier.full_name || 'Без имени'}
                    </Typography>
                    <Typography
                      variant="body2"
                      sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem', lineHeight: 1.4 }}
                    >
                      ID: #{courier.id}
                    </Typography>
                  </Box>

                  {/* Rating */}
                  <Box sx={{ width: 150, flexShrink: 0, display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Rating value={parseFloat(courier.rating || 0)} precision={0.1} size="small" readOnly />
                    <Typography variant="body2" sx={{ color: tokens.colors.text, fontWeight: 600, fontSize: '0.8125rem' }}>
                      {(courier.rating || 0).toFixed(1)}
                    </Typography>
                  </Box>

                  {/* Status */}
                  <Chip
                    label={courier.is_online ? 'Онлайн' : 'Оффлайн'}
                    size="small"
                    sx={{
                      bgcolor: courier.is_online ? `${tokens.colors.success}15` : `${tokens.colors.textMuted}15`,
                      color: courier.is_online ? tokens.colors.success : tokens.colors.textMuted,
                      fontWeight: 600,
                      fontSize: '0.75rem',
                      height: 24,
                      width: 100,
                      flexShrink: 0,
                    }}
                  />

                  {/* Delivered */}
                  <Chip
                    label={`${courier.successful_deliveries || 0}/${courier.total_orders || 0}`}
                    size="small"
                    sx={{
                      bgcolor: tokens.colors.bg,
                      fontWeight: 500,
                      fontSize: '0.75rem',
                      height: 24,
                      width: 80,
                      flexShrink: 0,
                    }}
                  />

                  {/* Last Seen */}
                  <Typography
                    variant="caption"
                    sx={{ color: tokens.colors.textMuted, fontSize: '0.75rem', width: 120, flexShrink: 0, textAlign: 'right', ml: 'auto' }}
                  >
                    {courier.last_seen_at ? new Date(courier.last_seen_at).toLocaleTimeString('ru-RU', {
                      hour: '2-digit',
                      minute: '2-digit',
                    }) : 'Нет данных'}
                  </Typography>
                </Box>
              </CardContent>
            </Card>
          </Grid>
        ))}
      </Grid>

      {filteredCouriers.length === 0 && (
        <Box sx={{ textAlign: 'center', py: 8 }}>
          <Typography variant="h6" sx={{ color: tokens.colors.textMuted, mb: 1 }}>
            Курьеров не найдено
          </Typography>
          <Typography variant="body2" sx={{ color: tokens.colors.textLight }}>
            Попробуйте изменить параметры поиска
          </Typography>
        </Box>
      )}

      {/* Courier Detail Dialog */}
      <Dialog
        open={Boolean(selectedCourier)}
        onClose={() => setSelectedCourier(null)}
        maxWidth="md"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
            maxHeight: '90vh',
          },
        }}
      >
        {selectedCourier && (
          <>
            <DialogTitle sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', pb: 2 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                <Avatar
                  src={selectedCourier.photo_url || undefined}
                  sx={{
                    width: 60,
                    height: 60,
                    border: `3px solid ${selectedCourier.is_online ? tokens.colors.success : tokens.colors.border}`,
                  }}
                >
                  {!selectedCourier.photo_url && selectedCourier.full_name?.[0]?.toUpperCase()}
                </Avatar>
                <Box>
                  <Typography variant="h6" sx={{ fontWeight: 600 }}>
                    {selectedCourier.full_name || 'Без имени'}
                  </Typography>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mt: 0.5 }}>
                    <Chip
                      label={selectedCourier.is_online ? 'Онлайн' : 'Оффлайн'}
                      size="small"
                      sx={{
                        bgcolor: selectedCourier.is_online ? `${tokens.colors.success}15` : `${tokens.colors.textMuted}15`,
                        color: selectedCourier.is_online ? tokens.colors.success : tokens.colors.textMuted,
                        fontWeight: 600,
                        fontSize: '0.75rem',
                      }}
                    />
                    <Rating value={parseFloat(selectedCourier.rating || 0)} precision={0.1} size="small" readOnly />
                    <Typography variant="body2" sx={{ fontWeight: 600 }}>
                      {(selectedCourier.rating || 0).toFixed(1)}
                    </Typography>
                  </Box>
                </Box>
              </Box>
              <IconButton onClick={() => setSelectedCourier(null)}>
                <Close />
              </IconButton>
            </DialogTitle>

            <Divider />

            <Tabs
              value={detailTab}
              onChange={(e, v) => setDetailTab(v)}
              sx={{
                px: 3,
                '& .MuiTabs-indicator': { backgroundColor: tokens.colors.primary },
                '& .MuiTab-root': {
                  color: tokens.colors.textSecondary,
                  textTransform: 'none',
                  fontWeight: 500,
                  '&.Mui-selected': { color: tokens.colors.primary, fontWeight: 600 },
                  '&:hover': { color: tokens.colors.primary, bgcolor: tokens.colors.primaryLight },
                },
              }}
            >
              <Tab icon={<Person sx={{ fontSize: 20 }} />} iconPosition="start" label="Основное" />
              <Tab icon={<QrCode2 sx={{ fontSize: 20 }} />} iconPosition="start" label="QR-код" />
              <Tab icon={<LocationOn sx={{ fontSize: 20 }} />} iconPosition="start" label="Геолокация" />
              <Tab icon={<DirectionsCar sx={{ fontSize: 20 }} />} iconPosition="start" label="Транспорт" />
              <Tab icon={<Assessment sx={{ fontSize: 20 }} />} iconPosition="start" label="Статистика" />
              <Tab icon={<Description sx={{ fontSize: 20 }} />} iconPosition="start" label="Документы" />
              <Tab icon={<PhoneAndroid sx={{ fontSize: 20 }} />} iconPosition="start" label="Технические" />
            </Tabs>

            <Divider />

            <DialogContent sx={{ p: 3 }}>
              {/* Tab 0: Основное */}
              {detailTab === 0 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      ФИО
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.full_name || 'Не указано'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      ID Курьера
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      #{selectedCourier.id}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Телефон
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.phone_number || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Email
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.email || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Район работы
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.region_area || 'Не указан'}
                    </Typography>
                  </Box>
                </Box>
              )}

              {/* Tab 1: QR-код */}
              {detailTab === 1 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3 }}>
                  <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, textAlign: 'center', mb: 1 }}>
                    QR-код для назначения заказов курьеру
                  </Typography>

                  <Box
                    sx={{
                      p: 3,
                      bgcolor: 'white',
                      borderRadius: `${tokens.borderRadius.card}px`,
                      boxShadow: '0 2px 8px rgba(0,0,0,0.1)',
                    }}
                  >
                    <QRCodeSVG
                      id={`qr-courier-${selectedCourier.id}`}
                      value={`COURIER:${selectedCourier.id}`}
                      size={256}
                      level="H"
                      includeMargin={true}
                    />
                  </Box>

                  <Box sx={{ textAlign: 'center' }}>
                    <Typography variant="body2" sx={{ color: tokens.colors.textMuted, mb: 1 }}>
                      ID Курьера: #{selectedCourier.id}
                    </Typography>
                    <Typography variant="body2" sx={{ color: tokens.colors.textMuted, fontFamily: 'monospace', fontSize: '0.75rem' }}>
                      COURIER:{selectedCourier.id}
                    </Typography>
                  </Box>

                  <Button
                    variant="contained"
                    startIcon={<Download />}
                    onClick={() => handleDownloadQR(selectedCourier.id, selectedCourier.full_name || 'courier')}
                    sx={{
                      bgcolor: tokens.colors.primary,
                      color: 'white',
                      textTransform: 'none',
                      borderRadius: `${tokens.borderRadius.element}px`,
                      px: 3,
                      py: 1,
                      '&:hover': {
                        bgcolor: tokens.colors.primaryDark,
                      },
                    }}
                  >
                    Скачать QR-код
                  </Button>
                </Box>
              )}

              {/* Tab 2: Геолокация */}
              {detailTab === 2 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Текущие координаты
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.current_lat && selectedCourier.current_lng
                        ? `${selectedCourier.current_lat.toFixed(4)}, ${selectedCourier.current_lng.toFixed(4)}`
                        : 'Нет данных'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Последняя активность
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.last_seen_at ? new Date(selectedCourier.last_seen_at).toLocaleString('ru-RU') : 'Нет данных'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Онлайн статус
                    </Typography>
                    <Chip
                      label={selectedCourier.is_online ? 'Онлайн' : 'Оффлайн'}
                      size="small"
                      sx={{
                        bgcolor: selectedCourier.is_online ? `${tokens.colors.success}15` : `${tokens.colors.textMuted}15`,
                        color: selectedCourier.is_online ? tokens.colors.success : tokens.colors.textMuted,
                        fontWeight: 600,
                        fontSize: '0.75rem',
                      }}
                    />
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Скорость
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.speed_kmh ? `${selectedCourier.speed_kmh} км/ч` : '—'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Заряд батареи
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.battery_level ? `${selectedCourier.battery_level}%` : 'Нет данных'}
                    </Typography>
                  </Box>
                </Box>
              )}

              {/* Tab 3: Транспорт */}
              {detailTab === 3 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Тип транспорта
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.vehicle_type === 'car' ? 'Автомобиль' :
                       selectedCourier.vehicle_type === 'bike' ? 'Мотоцикл' :
                       selectedCourier.vehicle_type === 'bicycle' ? 'Велосипед' :
                       selectedCourier.vehicle_type === 'foot' ? 'Пешком' :
                       'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Номер транспорта
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.license_plate || 'Не указан'}
                    </Typography>
                  </Box>
                </Box>
              )}

              {/* Tab 4: Статистика */}
              {detailTab === 4 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Всего заказов
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.total_orders || 0}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Успешных доставок
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, color: tokens.colors.success }}>
                      {selectedCourier.successful_deliveries || 0}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Неудачных доставок
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, color: tokens.colors.danger }}>
                      {selectedCourier.failed_deliveries || 0}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Рейтинг
                    </Typography>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                      <Rating value={parseFloat(selectedCourier.rating || 0)} precision={0.1} size="small" readOnly />
                      <Typography variant="body1" sx={{ fontWeight: 600 }}>
                        {(selectedCourier.rating || 0).toFixed(1)}
                      </Typography>
                    </Box>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Среднее время доставки
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.average_delivery_time ? `${selectedCourier.average_delivery_time} минут` : 'Нет данных'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Последняя доставка
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.last_delivery_at ? new Date(selectedCourier.last_delivery_at).toLocaleString('ru-RU') : 'Нет данных'}
                    </Typography>
                  </Box>
                </Box>
              )}

              {/* Tab 5: Документы */}
              {detailTab === 5 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Номер паспорта
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.passport_number || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      ИД номер
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.id_number || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Водительское удостоверение
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.driver_license_number || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Документы загружены
                    </Typography>
                    <Box sx={{ display: 'flex', gap: 1, mt: 1, flexWrap: 'wrap' }}>
                      {selectedCourier.documents && selectedCourier.documents.length > 0 ? (
                        selectedCourier.documents.map((doc) => (
                          <Chip
                            key={doc.id}
                            label={doc.document_type === 'passport' ? 'Паспорт' :
                                   doc.document_type === 'id_card' ? 'ID карта' :
                                   doc.document_type === 'driver_license' ? 'Водит. удост.' :
                                   doc.document_type === 'vehicle_registration' ? 'Рег. ТС' :
                                   'Другое'}
                            size="small"
                            component="a"
                            href={doc.file_url}
                            target="_blank"
                            clickable
                            sx={{ bgcolor: tokens.colors.primaryLight, color: tokens.colors.primary }}
                          />
                        ))
                      ) : (
                        <Typography variant="body2" sx={{ color: tokens.colors.textMuted }}>
                          Нет загруженных документов
                        </Typography>
                      )}
                    </Box>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Статус верификации
                    </Typography>
                    <Chip
                      label={selectedCourier.verified_at ? 'Верифицирован' : 'Не верифицирован'}
                      size="small"
                      sx={{
                        bgcolor: selectedCourier.verified_at ? `${tokens.colors.success}15` : `${tokens.colors.textMuted}15`,
                        color: selectedCourier.verified_at ? tokens.colors.success : tokens.colors.textMuted,
                        fontWeight: 600
                      }}
                    />
                  </Box>
                  {selectedCourier.verified_at && (
                    <Box>
                      <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                        Дата верификации
                      </Typography>
                      <Typography variant="body1" sx={{ fontWeight: 500 }}>
                        {new Date(selectedCourier.verified_at).toLocaleString('ru-RU')}
                      </Typography>
                    </Box>
                  )}
                </Box>
              )}

              {/* Tab 6: Технические */}
              {detailTab === 6 && (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Device ID
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, fontSize: '0.8125rem', fontFamily: 'monospace' }}>
                      {selectedCourier.device_id || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      FCM Token
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, fontSize: '0.75rem', fontFamily: 'monospace', wordBreak: 'break-all' }}>
                      {selectedCourier.fcm_token ? `${selectedCourier.fcm_token.substring(0, 20)}...` : 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      APNS Token
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, fontSize: '0.75rem', fontFamily: 'monospace', wordBreak: 'break-all' }}>
                      {selectedCourier.apns_token ? `${selectedCourier.apns_token.substring(0, 20)}...` : 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Версия приложения
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500 }}>
                      {selectedCourier.app_version || 'Не указана'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Последний IP
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, fontFamily: 'monospace' }}>
                      {selectedCourier.last_ip || 'Не указан'}
                    </Typography>
                  </Box>
                  <Box>
                    <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, mb: 0.5, display: 'block' }}>
                      Session Token
                    </Typography>
                    <Typography variant="body1" sx={{ fontWeight: 500, fontSize: '0.75rem', fontFamily: 'monospace', wordBreak: 'break-all' }}>
                      {selectedCourier.session_token ? `${selectedCourier.session_token.substring(0, 20)}...` : 'Не указан'}
                    </Typography>
                  </Box>
                </Box>
              )}
            </DialogContent>
          </>
        )}
      </Dialog>
    </Box>
  );
};

export default Couriers;
