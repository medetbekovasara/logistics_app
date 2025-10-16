import React from 'react';
import { Box, Typography, Avatar } from '@mui/material';
import { Flight, LocalShipping, Email, Phone } from '@mui/icons-material';
import { tokens } from '../theme';
import StatusBadge from './StatusBadge';

const LoadCard = ({ order, isSelected, onClick }) => {
  return (
    <Box
      onClick={onClick}
      sx={{
        p: 2,
        mb: 1.25,
        bgcolor: isSelected ? tokens.colors.primaryLight : tokens.colors.card,
        border: `1px solid ${isSelected ? tokens.colors.primary : tokens.colors.border}`,
        borderRadius: `${tokens.borderRadius.element}px`,
        cursor: 'pointer',
        transition: 'all 0.25s cubic-bezier(0.4, 0, 0.2, 1)',
        position: 'relative',
        boxShadow: isSelected ? '0 4px 12px rgba(99, 102, 241, 0.15)' : '0 1px 2px rgba(0,0,0,0.05)',
        '&:hover': {
          borderColor: tokens.colors.primary,
          transform: 'translateY(-2px)',
          boxShadow: '0 8px 16px rgba(0,0,0,0.08)',
        },
        '&:active': {
          transform: 'translateY(0)',
        },
      }}
    >
      {/* Header with ID and Status */}
      <Box display="flex" justifyContent="space-between" alignItems="center" mb={2}>
        <Box display="flex" alignItems="center" gap={1.25}>
          <Box
            sx={{
              width: 32,
              height: 32,
              borderRadius: '7px',
              bgcolor: tokens.colors.bg,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Flight sx={{ fontSize: 16, color: tokens.colors.text }} />
          </Box>
          <Typography variant="h6" sx={{ fontWeight: 600, color: tokens.colors.text, fontSize: '0.9375rem' }}>
            #{order.id}
          </Typography>
        </Box>
        <StatusBadge status={order.status} />
      </Box>

      {/* Route Timeline */}
      <Box sx={{ position: 'relative', pl: 1.75, mb: 2 }}>
        {/* Start Point */}
        <Box display="flex" alignItems="flex-start" mb={1.75}>
          <Box
            sx={{
              width: 8,
              height: 8,
              borderRadius: '50%',
              bgcolor: tokens.colors.text,
              mt: 0.5,
              mr: 2,
              flexShrink: 0,
            }}
          />
          <Box>
            <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem', lineHeight: 1.4 }}>
              {order.pickup_address || 'Адрес загрузки'}
            </Typography>
          </Box>
        </Box>

        {/* Connection Line */}
        <Box
          sx={{
            position: 'absolute',
            left: '17px',
            top: '14px',
            bottom: '16px',
            width: '1.5px',
            bgcolor: tokens.colors.borderLight,
          }}
        />

        {/* End Point */}
        <Box display="flex" alignItems="flex-start">
          <LocalShipping
            sx={{
              fontSize: 18,
              color: tokens.colors.textMuted,
              mr: 1.75,
              flexShrink: 0,
            }}
          />
          <Box>
            <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem', lineHeight: 1.4 }}>
              {order.dropoff_address || 'Адрес доставки'}
            </Typography>
          </Box>
        </Box>
      </Box>

      {/* Customer Info */}
      {order.customer_name && (
        <Box display="flex" alignItems="center" gap={1.25} pt={1.75} borderTop={`1px solid ${tokens.colors.borderLight}`}>
          <Avatar
            sx={{
              width: 28,
              height: 28,
              bgcolor: tokens.colors.bg,
              color: tokens.colors.text,
              fontSize: '0.8125rem',
              fontWeight: 600,
            }}
          >
            {order.customer_name?.charAt(0) || 'C'}
          </Avatar>
          <Box flex={1}>
            <Typography variant="body2" sx={{ fontWeight: 500, color: tokens.colors.text, fontSize: '0.8125rem' }}>
              {order.customer_name || 'Customer'}
            </Typography>
          </Box>
          <Box display="flex" gap={0.5}>
            <Box
              onClick={(e) => e.stopPropagation()}
              sx={{
                width: 26,
                height: 26,
                borderRadius: '5px',
                bgcolor: tokens.colors.bg,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                cursor: 'pointer',
                transition: 'all 0.2s',
                '&:hover': {
                  bgcolor: tokens.colors.primaryLight,
                  transform: 'scale(1.1)',
                },
              }}
            >
              <Email sx={{ fontSize: 14, color: tokens.colors.textMuted }} />
            </Box>
            <Box
              onClick={(e) => e.stopPropagation()}
              sx={{
                width: 26,
                height: 26,
                borderRadius: '5px',
                bgcolor: tokens.colors.bg,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                cursor: 'pointer',
                transition: 'all 0.2s',
                '&:hover': {
                  bgcolor: tokens.colors.primaryLight,
                  transform: 'scale(1.1)',
                },
              }}
            >
              <Phone sx={{ fontSize: 14, color: tokens.colors.textMuted }} />
            </Box>
          </Box>
        </Box>
      )}
    </Box>
  );
};

export default LoadCard;
