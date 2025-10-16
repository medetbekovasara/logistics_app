import React, { useState } from 'react';
import {
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button,
  Box,
  Typography,
  Alert,
  IconButton,
} from '@mui/material';
import { Close } from '@mui/icons-material';
import { Scanner } from '@yudiel/react-qr-scanner';
import { tokens } from '../theme';

const QRScannerModal = ({ open, onClose, onScan, title = 'Сканировать QR-код' }) => {
  const [error, setError] = useState(null);
  const [scannedData, setScannedData] = useState(null);

  const handleScan = (result) => {
    if (result && result.length > 0) {
      const data = result[0].rawValue;
      setScannedData(data);
      setError(null);
      onScan(data);
    }
  };

  const handleError = (err) => {
    console.error('QR Scanner error:', err);
    setError('Ошибка доступа к камере. Проверьте разрешения.');
  };

  const handleClose = () => {
    setScannedData(null);
    setError(null);
    onClose();
  };

  return (
    <Dialog
      open={open}
      onClose={handleClose}
      maxWidth="sm"
      fullWidth
      PaperProps={{
        sx: {
          borderRadius: `${tokens.borderRadius.card}px`,
        },
      }}
    >
      <DialogTitle sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', pb: 1 }}>
        <Typography variant="h6" sx={{ fontWeight: 700 }}>
          {title}
        </Typography>
        <IconButton onClick={handleClose} size="small">
          <Close />
        </IconButton>
      </DialogTitle>

      <DialogContent>
        <Box sx={{ position: 'relative', width: '100%', aspectRatio: '1', bgcolor: '#000', borderRadius: `${tokens.borderRadius.element}px`, overflow: 'hidden', mb: 2 }}>
          {open && (
            <Scanner
              onScan={handleScan}
              onError={handleError}
              constraints={{
                facingMode: 'environment',
              }}
              styles={{
                container: {
                  width: '100%',
                  height: '100%',
                },
                video: {
                  width: '100%',
                  height: '100%',
                  objectFit: 'cover',
                },
              }}
            />
          )}
        </Box>

        {error && (
          <Alert severity="error" sx={{ mb: 2 }}>
            {error}
          </Alert>
        )}

        {scannedData && (
          <Alert severity="success">
            Отсканировано: {scannedData}
          </Alert>
        )}

        <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, textAlign: 'center', mt: 2 }}>
          Наведите камеру на QR-код курьера или партии
        </Typography>
      </DialogContent>

      <DialogActions sx={{ p: 2, pt: 0 }}>
        <Button onClick={handleClose} variant="outlined" sx={{ textTransform: 'none' }}>
          Отмена
        </Button>
      </DialogActions>
    </Dialog>
  );
};

export default QRScannerModal;
