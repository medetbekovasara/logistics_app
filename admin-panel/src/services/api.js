import axios from 'axios';

const API_BASE_URL = 'http://localhost:8000/api';

const api = axios.create({
  baseURL: API_BASE_URL,
  withCredentials: true,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Auth API
export const authAPI = {
  login: (username, password) =>
    api.post('/login/', { username, password }),

  logout: () =>
    api.post('/logout/'),

  getCurrentUser: () =>
    api.get('/me/'),
};

// Orders API
export const ordersAPI = {
  getAll: () =>
    api.get('/orders/'),

  getActive: () =>
    api.get('/orders/active/'),

  markPickedUp: (orderId) =>
    api.post(`/orders/${orderId}/mark_picked_up/`),

  markDelivered: (orderId) =>
    api.post(`/orders/${orderId}/mark_delivered/`),

  create: (orderData) =>
    api.post('/orders/', orderData),

  update: (orderId, orderData) =>
    api.put(`/orders/${orderId}/`, orderData),

  delete: (orderId) =>
    api.delete(`/orders/${orderId}/`),

  assignCourier: (orderId, courierId) =>
    api.post(`/orders/${orderId}/assign/`, { courier_id: courierId }),

  addByQR: (trackingNumber) =>
    api.post('/orders/add_by_qr/', { tracking_number: trackingNumber }),

  getOrderQRCode: (orderId) =>
    api.get(`/orders/${orderId}/qr_code/`),
};

// Courier Status API
export const courierStatusAPI = {
  getAll: () =>
    api.get('/courier-status/'),

  startShift: () =>
    api.post('/courier-status/start_shift/'),

  endShift: () =>
    api.post('/courier-status/end_shift/'),

  updateLocation: (latitude, longitude) =>
    api.post('/courier-status/update_location/', { latitude, longitude }),
};

// Couriers API
export const couriersAPI = {
  getAll: () =>
    api.get('/couriers/'),

  getById: (courierId) =>
    api.get(`/couriers/${courierId}/`),

  create: (courierData) =>
    api.post('/couriers/', courierData),

  update: (courierId, courierData) =>
    api.put(`/couriers/${courierId}/`, courierData),

  delete: (courierId) =>
    api.delete(`/couriers/${courierId}/`),
};

export const metricsAPI = {
  getDashboard: (period = 'today') =>
    api.get('/metrics/dashboard', { params: { period } }),
};

// Issues API
export const issuesAPI = {
  getAll: (status = null) =>
    api.get('/issues/', { params: status ? { status } : {} }),

  getById: (issueId) =>
    api.get(`/issues/${issueId}/`),

  create: (issueData) =>
    api.post('/issues/', issueData),

  update: (issueId, issueData) =>
    api.put(`/issues/${issueId}/`, issueData),

  delete: (issueId) =>
    api.delete(`/issues/${issueId}/`),

  resolve: (issueId, resolution, adminComment) =>
    api.post(`/issues/${issueId}/resolve/`, {
      resolution,
      admin_comment: adminComment,
    }),
};

export default api;
