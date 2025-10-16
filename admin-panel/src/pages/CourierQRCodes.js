import React, { useState, useEffect } from 'react';
import {
  Box,
  Typography,
  Paper,
  Grid,
  Button,
  CircularProgress,
  Card,
  CardContent,
  Stack,
  Chip,
} from '@mui/material';
import { QRCodeSVG } from 'qrcode.react';
import { Download, Print } from '@mui/icons-material';
import { couriersAPI } from '../services/api';
import { tokens } from '../theme';

const CourierQRCodes = () => {
  const [couriers, setCouriers] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetchCouriers();
  }, []);

  const fetchCouriers = async () => {
    try {
      const response = await couriersAPI.getAll();
      setCouriers(response.data || []);
    } catch (error) {
      console.error('Error fetching couriers:', error);
    } finally {
      setLoading(false);
    }
  };

  const handleDownloadQR = (courierId, courierName) => {
    const svg = document.getElementById(`qr-courier-${courierId}`);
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

    img.src = 'data:image/svg+xml;base64,' + btoa(svgData);
  };

  const handlePrintAll = () => {
    window.print();
  };

  if (loading) {
    return (
      <Box display="flex" justifyContent="center" alignItems="center" minHeight="80vh">
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box sx={{ p: 3 }}>
      <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 3 }}>
        <Box>
          <Typography variant="h4" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 1 }}>
            QR-коды курьеров
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary }}>
            Распечатайте или скачайте QR-коды для курьеров
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<Print />}
          onClick={handlePrintAll}
          sx={{
            bgcolor: tokens.colors.primary,
            textTransform: 'none',
            fontWeight: 600,
            px: 3,
            '@media print': {
              display: 'none',
            },
          }}
        >
          Печать всех
        </Button>
      </Stack>

      <Grid container spacing={3}>
        {couriers.map((courier) => (
          <Grid item xs={12} sm={6} md={4} lg={3} key={courier.id}>
            <Card
              elevation={0}
              sx={{
                border: `1px solid ${tokens.colors.border}`,
                borderRadius: `${tokens.borderRadius.card}px`,
                transition: 'all 0.2s',
                '&:hover': {
                  boxShadow: '0 4px 12px rgba(0,0,0,0.1)',
                },
                '@media print': {
                  pageBreakInside: 'avoid',
                  border: `2px solid ${tokens.colors.border}`,
                  mb: 2,
                },
              }}
            >
              <CardContent>
                <Stack spacing={2} alignItems="center">
                  <Box
                    sx={{
                      p: 2,
                      bgcolor: 'white',
                      borderRadius: `${tokens.borderRadius.element}px`,
                      border: `2px solid ${tokens.colors.border}`,
                    }}
                  >
                    <QRCodeSVG
                      id={`qr-courier-${courier.id}`}
                      value={`COURIER:${courier.id}`}
                      size={200}
                      level="H"
                      includeMargin
                    />
                  </Box>

                  <Box sx={{ textAlign: 'center', width: '100%' }}>
                    <Typography variant="h6" sx={{ fontWeight: 700, mb: 0.5 }}>
                      {courier.full_name}
                    </Typography>
                    <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, mb: 1 }}>
                      ID: {courier.id}
                    </Typography>
                    <Chip
                      label={courier.phone_number}
                      size="small"
                      sx={{
                        bgcolor: tokens.colors.bg,
                        fontWeight: 500,
                      }}
                    />
                  </Box>

                  <Button
                    fullWidth
                    variant="outlined"
                    startIcon={<Download />}
                    onClick={() => handleDownloadQR(courier.id, courier.full_name)}
                    sx={{
                      textTransform: 'none',
                      fontWeight: 600,
                      '@media print': {
                        display: 'none',
                      },
                    }}
                  >
                    Скачать
                  </Button>
                </Stack>
              </CardContent>
            </Card>
          </Grid>
        ))}
      </Grid>

      {couriers.length === 0 && (
        <Paper
          elevation={0}
          sx={{
            p: 8,
            textAlign: 'center',
            border: `1px solid ${tokens.colors.border}`,
            borderRadius: `${tokens.borderRadius.card}px`,
          }}
        >
          <Typography variant="h6" sx={{ color: tokens.colors.textMuted, mb: 1 }}>
            Нет курьеров
          </Typography>
          <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
            Добавьте курьеров для генерации QR-кодов
          </Typography>
        </Paper>
      )}

      <style>
        {`
          @media print {
            body * {
              visibility: hidden;
            }
            #root, #root * {
              visibility: visible;
            }
            .MuiCard-root {
              page-break-inside: avoid;
            }
          }
        `}
      </style>
    </Box>
  );
};

export default CourierQRCodes;
