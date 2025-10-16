import React from 'react';
import { Box } from '@mui/material';
import { tokens } from '../theme';
import { t } from '../i18n';

// Status mapping
const statusMap = {
  pending: {
    key: 'status.pending',
    bg: tokens.colors.statusUpcoming.bg,
    color: tokens.colors.statusUpcoming.text,
  },
  upcoming: {
    key: 'status.upcoming',
    bg: tokens.colors.statusUpcoming.bg,
    color: tokens.colors.statusUpcoming.text,
  },
  assigned: {
    key: 'status.assigned',
    bg: tokens.colors.statusInTransit.bg,
    color: tokens.colors.statusInTransit.text,
  },
  picked_up: {
    key: 'status.pickedUp',
    bg: tokens.colors.statusInTransit.bg,
    color: tokens.colors.statusInTransit.text,
  },
  in_transit: {
    key: 'status.inTransit',
    bg: tokens.colors.statusInTransit.bg,
    color: tokens.colors.statusInTransit.text,
  },
  inTransit: {
    key: 'status.inTransit',
    bg: tokens.colors.statusInTransit.bg,
    color: tokens.colors.statusInTransit.text,
  },
  delivered: {
    key: 'status.delivered',
    bg: tokens.colors.statusDelivered.bg,
    color: tokens.colors.statusDelivered.text,
  },
  cancelled: {
    key: 'status.cancelled',
    bg: tokens.colors.statusDelayed.bg,
    color: tokens.colors.statusDelayed.text,
  },
  delayed: {
    key: 'status.delayed',
    bg: tokens.colors.statusDelayed.bg,
    color: tokens.colors.statusDelayed.text,
  },
};

const StatusBadge = ({ status, label }) => {
  const config = statusMap[status] || statusMap.pending;
  const displayLabel = label || t(config.key);

  return (
    <Box
      component="span"
      sx={{
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        px: 2,
        height: '24px',
        borderRadius: `${tokens.borderRadius.small}px`,
        backgroundColor: config.bg,
        color: config.color,
        fontSize: '0.75rem',
        fontWeight: 600,
        lineHeight: 1,
        letterSpacing: '0.2px',
        minWidth: '75px',
        textAlign: 'center',
      }}
    >
      {displayLabel}
    </Box>
  );
};

export default StatusBadge;
