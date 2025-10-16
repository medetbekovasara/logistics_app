import React, { useEffect, useState } from 'react';
import { MapContainer, TileLayer, Marker, Popup, useMap, Polyline } from 'react-leaflet';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import { tokens } from '../theme';

// Fix for default marker icons
delete L.Icon.Default.prototype._getIconUrl;
L.Icon.Default.mergeOptions({
  iconRetinaUrl: require('leaflet/dist/images/marker-icon-2x.png'),
  iconUrl: require('leaflet/dist/images/marker-icon.png'),
  shadowUrl: require('leaflet/dist/images/marker-shadow.png'),
});

// Custom icons
const pickupIcon = new L.Icon({
  iconUrl: 'data:image/svg+xml;base64,' + btoa(`
    <svg width="32" height="40" viewBox="0 0 32 40" fill="none" xmlns="http://www.w3.org/2000/svg">
      <path d="M16 0C7.163 0 0 7.163 0 16c0 16 16 24 16 24s16-8 16-24c0-8.837-7.163-16-16-16z" fill="#3B82F6"/>
      <circle cx="16" cy="16" r="6" fill="white"/>
    </svg>
  `),
  iconSize: [32, 40],
  iconAnchor: [16, 40],
  popupAnchor: [0, -40],
});

const deliveryIcon = new L.Icon({
  iconUrl: 'data:image/svg+xml;base64,' + btoa(`
    <svg width="32" height="40" viewBox="0 0 32 40" fill="none" xmlns="http://www.w3.org/2000/svg">
      <path d="M16 0C7.163 0 0 7.163 0 16c0 16 16 24 16 24s16-8 16-24c0-8.837-7.163-16-16-16z" fill="#10B981"/>
      <circle cx="16" cy="16" r="6" fill="white"/>
    </svg>
  `),
  iconSize: [32, 40],
  iconAnchor: [16, 40],
  popupAnchor: [0, -40],
});

// Routing component using OSRM API directly
const RouteLayer = ({ pickup, delivery, onRouteLoaded }) => {
  const map = useMap();

  useEffect(() => {
    if (!map || !pickup || !delivery) return;

    const fetchRoute = async () => {
      try {
        const url = `https://router.project-osrm.org/route/v1/driving/${pickup.lng},${pickup.lat};${delivery.lng},${delivery.lat}?overview=full&geometries=geojson`;
        const response = await fetch(url);
        const data = await response.json();

        if (data.code === 'Ok' && data.routes && data.routes[0]) {
          const coordinates = data.routes[0].geometry.coordinates;
          // Convert [lng, lat] to [lat, lng] for Leaflet
          const latlngs = coordinates.map(coord => [coord[1], coord[0]]);
          onRouteLoaded(latlngs);

          // Fit map to show entire route
          const bounds = L.latLngBounds(latlngs);
          map.fitBounds(bounds, { padding: [50, 50] });
        }
      } catch (error) {
        console.error('Error fetching route:', error);
        onRouteLoaded(null);
      }
    };

    fetchRoute();
  }, [map, pickup, delivery, onRouteLoaded]);

  return null;
};

const MapComponent = ({ pickup, delivery, height = '100%' }) => {
  const [routeCoordinates, setRouteCoordinates] = useState(null);

  // Default center (Bishkek, Kyrgyzstan)
  const defaultCenter = [42.8746, 74.5698];

  // Use pickup location as center if available
  const center = pickup ? [pickup.lat, pickup.lng] : defaultCenter;

  return (
    <MapContainer
      center={center}
      zoom={pickup && delivery ? 12 : 13}
      style={{ height, width: '100%', borderRadius: '0' }}
      zoomControl={true}
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />

      {pickup && (
        <Marker position={[pickup.lat, pickup.lng]} icon={pickupIcon}>
          <Popup>
            <div style={{ fontFamily: 'Inter', padding: '8px' }}>
              <strong style={{ color: tokens.colors.text }}>Пункт отправления</strong>
              <br />
              <span style={{ color: tokens.colors.textSecondary, fontSize: '0.875rem' }}>
                {pickup.address || 'Адрес загрузки'}
              </span>
            </div>
          </Popup>
        </Marker>
      )}

      {delivery && (
        <Marker position={[delivery.lat, delivery.lng]} icon={deliveryIcon}>
          <Popup>
            <div style={{ fontFamily: 'Inter', padding: '8px' }}>
              <strong style={{ color: tokens.colors.text }}>Пункт назначения</strong>
              <br />
              <span style={{ color: tokens.colors.textSecondary, fontSize: '0.875rem' }}>
                {delivery.address || 'Адрес доставки'}
              </span>
            </div>
          </Popup>
        </Marker>
      )}

      {routeCoordinates && (
        <Polyline
          positions={routeCoordinates}
          color={tokens.colors.mapRoute}
          weight={5}
          opacity={0.8}
        />
      )}

      {pickup && delivery && (
        <RouteLayer
          pickup={pickup}
          delivery={delivery}
          onRouteLoaded={setRouteCoordinates}
        />
      )}
    </MapContainer>
  );
};

export default MapComponent;
