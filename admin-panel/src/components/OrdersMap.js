import React, { useMemo } from 'react';
import { Box, Button, Stack, Typography } from '@mui/material';
import { MapContainer, TileLayer, Marker, Popup, useMap } from 'react-leaflet';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import { tokens } from '../theme';

const DEFAULT_CENTER = [42.8746, 74.5698];
const CLUSTER_SIZE = 0.025; // ~2-3 км сетка

const STATUS_COLORS = {
  urgent: { fill: '#EF4444', text: '#FFFFFF', label: '!' },
  in_transit: { fill: '#3B82F6', text: '#FFFFFF', label: 'T' },
  pickup: { fill: '#F97316', text: '#FFFFFF', label: 'P' },
  delivered: { fill: '#10B981', text: '#FFFFFF', label: 'D' },
  courier: { fill: '#F97316', text: '#FFFFFF', label: 'C' },
};

const isOrderUrgent = (order) => {
  if (order.is_urgent) return true;
  if (order.status === 'delivered') return false;
  const hoursSinceCreated = (new Date() - new Date(order.created_at)) / (1000 * 60 * 60);
  return hoursSinceCreated >= 4;
};

const getStatusCategory = (order) => {
  // Check if urgent first (highest priority)
  if (isOrderUrgent(order)) return 'urgent';

  const status = (order.status ?? '').toLowerCase();

  // Delivered orders
  if (['delivered', 'completed'].includes(status)) return 'delivered';

  // In transit orders
  if (['assigned', 'picked_up', 'in_transit', 'with_courier', 'in_delivery', 'on_way', 'on_the_way'].includes(status)) return 'in_transit';

  // Default: waiting for pickup
  return 'pickup';
};

const createSingleIcon = (category, isSelected = false) => {
  const colors = STATUS_COLORS[category] ?? STATUS_COLORS.pickup;
  const size = isSelected ? 34 : 28;
  const border = isSelected ? `3px solid ${tokens.colors.card}` : '2px solid white';
  const shadow = isSelected ? '0 0 0 5px rgba(99,102,241,0.25)' : '0 2px 8px rgba(15,23,42,0.25)';

  const html = `
    <div style="
      width:${size}px;
      height:${size}px;
      background:${colors.fill};
      color:${colors.text};
      display:flex;
      align-items:center;
      justify-content:center;
      font-weight:600;
      border:${border};
      border-radius:50%;
      box-shadow:${shadow};
    ">
      ${colors.label}
    </div>
  `;

  return L.divIcon({
    html,
    className: 'orders-map-marker',
    iconSize: [size, size],
    iconAnchor: [size / 2, size / 2],
    popupAnchor: [0, -size / 2],
    category,
  });
};

const createClusterIcon = (category, count, isSelected = false) => {
  const colors = STATUS_COLORS[category] ?? STATUS_COLORS.pickup;
  const size = isSelected ? 46 : 40;
  const border = isSelected ? `4px solid ${tokens.colors.card}` : '3px solid white';
  const shadow = isSelected ? '0 0 0 6px rgba(99,102,241,0.25)' : '0 4px 12px rgba(15,23,42,0.25)';

  const html = `
    <div style="
      width:${size}px;
      height:${size}px;
      background:${colors.fill};
      color:${colors.text};
      display:flex;
      align-items:center;
      justify-content:center;
      font-weight:700;
      font-size:0.95rem;
      border:${border};
      border-radius:50%;
      box-shadow:${shadow};
    ">
      ${count}
    </div>
  `;

  return L.divIcon({
    html,
    className: 'orders-map-cluster',
    iconSize: [size, size],
    iconAnchor: [size / 2, size / 2],
    popupAnchor: [0, -size / 2],
    category,
  });
};

const FitBounds = ({ positions }) => {
  const map = useMap();

  React.useEffect(() => {
    if (!map) return;
    if (!positions || positions.length === 0) return;

    const bounds = L.latLngBounds(positions);
    if (bounds.isValid()) {
      map.fitBounds(bounds, { padding: [60, 60], maxZoom: 15 });
    }
  }, [map, positions]);

  return null;
};

const FlyToSelected = ({ position }) => {
  const map = useMap();

  React.useEffect(() => {
    if (!map) return;
    if (!position) return;
    map.flyTo(position, Math.max(map.getZoom(), 13), { duration: 0.5 });
  }, [map, position]);

  return null;
};

const ClusterPopup = ({ orders, onAssignCourier, onDeleteOrder, onOpenOrder, isProcessing }) => {
  const map = useMap();

  const close = () => map.closePopup();

  if (orders.length === 1) {
    const order = orders[0];
    const colors = STATUS_COLORS[getStatusCategory(order)] ?? STATUS_COLORS.pickup;

    return (
      <Box sx={{ width: 240, display: 'flex', flexDirection: 'column', gap: 1 }}>
        <Box>
          <Typography variant="subtitle2" sx={{ fontWeight: 700, color: tokens.colors.text }}>
            Заказ #{order.id}
          </Typography>
          <Typography variant="body2" sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem' }}>
            {order.dropoff_address || 'Адрес не указан'}
          </Typography>
          <Typography variant="caption" sx={{ color: tokens.colors.textMuted }}>
            Статус: {order.status}
          </Typography>
        </Box>
        <Stack spacing={1} sx={{ mt: 1 }}>
          <Button
            size="small"
            variant="contained"
            onClick={() => {
              close();
              onAssignCourier?.(order);
            }}
            disabled={isProcessing}
            sx={{ textTransform: 'none', bgcolor: colors.fill, '&:hover': { bgcolor: colors.fill } }}
          >
            Назначить курьера
          </Button>
          <Button
            size="small"
            variant="outlined"
            color="error"
            disabled={isProcessing}
            onClick={() => {
              close();
              onDeleteOrder?.(order);
            }}
            sx={{ textTransform: 'none' }}
          >
            Удалить
          </Button>
          <Button
            size="small"
            variant="text"
            onClick={() => {
              close();
              onOpenOrder?.(order);
            }}
            sx={{ textTransform: 'none', color: tokens.colors.primary }}
          >
            Открыть
          </Button>
        </Stack>
      </Box>
    );
  }

  return (
    <Box sx={{ width: 260, display: 'flex', flexDirection: 'column', gap: 1 }}>
      <Typography variant="subtitle2" sx={{ fontWeight: 700, color: tokens.colors.text }}>
        {`Заказы (${orders.length})`}
      </Typography>
      <Box sx={{ maxHeight: 220, overflow: 'auto' }}>
        {orders.map((order) => (
          <Box
            key={order.id}
            sx={{
              border: `1px solid ${tokens.colors.border}`,
              borderRadius: `${tokens.borderRadius.element}px`,
              p: 1,
              mb: 1,
              backgroundColor: tokens.colors.card,
            }}
          >
            <Typography variant="body2" sx={{ fontWeight: 600, color: tokens.colors.text }}>
              #{order.id} — {order.status}
            </Typography>
            <Typography variant="caption" sx={{ color: tokens.colors.textSecondary }}>
              {order.dropoff_address || 'Адрес не указан'}
            </Typography>
            <Stack direction="row" spacing={0.5} sx={{ mt: 1 }}>
              <Button
                size="small"
                variant="outlined"
                onClick={() => {
                  close();
                  onAssignCourier?.(order);
                }}
                disabled={isProcessing}
                sx={{ textTransform: 'none', fontSize: '0.70rem' }}
              >
                Назначить
              </Button>
              <Button
                size="small"
                variant="outlined"
                color="error"
                onClick={() => {
                  close();
                  onDeleteOrder?.(order);
                }}
                disabled={isProcessing}
                sx={{ textTransform: 'none', fontSize: '0.70rem' }}
              >
                Удалить
              </Button>
              <Button
                size="small"
                variant="text"
                onClick={() => {
                  close();
                  onOpenOrder?.(order);
                }}
                sx={{ textTransform: 'none', fontSize: '0.70rem', color: tokens.colors.primary }}
              >
                Открыть
              </Button>
            </Stack>
          </Box>
        ))}
      </Box>
    </Box>
  );
};

const OrdersMap = ({
  orders,
  selectedOrderId,
  onSelectOrder,
  onAssignCourier,
  onDeleteOrder,
  onOpenOrder,
  isProcessing = false,
}) => {
  const markers = useMemo(() => {
    return (orders || [])
      .map((order) => {
        const category = getStatusCategory(order);
        const deliveryPoint = order.dropoff_location
          ? [order.dropoff_location.latitude, order.dropoff_location.longitude]
          : null;
        const pickupPoint = order.pickup_location
          ? [order.pickup_location.latitude, order.pickup_location.longitude]
          : null;
        const position = deliveryPoint || pickupPoint || DEFAULT_CENTER;

        return {
          order,
          category,
          position,
        };
      })
      .filter(Boolean);
  }, [orders]);

  const clusters = useMemo(() => {
    const map = new Map();

    markers.forEach((marker) => {
      const [lat, lng] = marker.position;
      const keyLat = Math.round(lat / CLUSTER_SIZE);
      const keyLng = Math.round(lng / CLUSTER_SIZE);
      const clusterKey = `${marker.category}-${keyLat}-${keyLng}`;

      if (!map.has(clusterKey)) {
        map.set(clusterKey, {
          id: clusterKey,
          category: marker.category,
          orders: [],
          positions: [],
        });
      }

      const cluster = map.get(clusterKey);
      cluster.orders.push(marker.order);
      cluster.positions.push(marker.position);
    });

    return Array.from(map.values()).map((cluster) => {
      const count = cluster.orders.length;
      const [latSum, lngSum] = cluster.positions.reduce(
        (acc, [lat, lng]) => [acc[0] + lat, acc[1] + lng],
        [0, 0]
      );

      return {
        ...cluster,
        count,
        position: [latSum / count, lngSum / count],
      };
    });
  }, [markers]);

  const positions = useMemo(
    () => clusters.map((cluster) => cluster.position),
    [clusters]
  );

  const selectedClusterPosition = useMemo(() => {
    if (!selectedOrderId) return null;
    const cluster = clusters.find((item) =>
      item.orders.some((order) => order.id === selectedOrderId)
    );
    return cluster ? cluster.position : null;
  }, [clusters, selectedOrderId]);

  return (
    <MapContainer
      center={DEFAULT_CENTER}
      zoom={12}
      style={{ height: '100%', width: '100%' }}
      zoomControl
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />

      <FitBounds positions={positions} />
      <FlyToSelected position={selectedClusterPosition} />

      {clusters.map((cluster) => {
        const isSelected = cluster.orders.some((order) => order.id === selectedOrderId);
        const icon = cluster.count === 1
          ? createSingleIcon(cluster.category, isSelected)
          : createClusterIcon(cluster.category, cluster.count, isSelected);

        return (
          <Marker
            key={cluster.id}
            position={cluster.position}
            icon={icon}
            eventHandlers={{
              click: () => {
                if (cluster.count === 1) {
                  const [order] = cluster.orders;
                  onSelectOrder?.(order);
                  onOpenOrder?.(order);
                }
              },
            }}
          >
            <Popup minWidth={260}>
              <ClusterPopup
                orders={cluster.orders}
                onAssignCourier={onAssignCourier}
                onDeleteOrder={onDeleteOrder}
                onOpenOrder={(order) => {
                  onOpenOrder?.(order);
                  onSelectOrder?.(order);
                }}
                isProcessing={isProcessing}
              />
            </Popup>
          </Marker>
        );
      })}
    </MapContainer>
  );
};

export default OrdersMap;
