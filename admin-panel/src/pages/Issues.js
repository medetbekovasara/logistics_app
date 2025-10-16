import React, { useState, useEffect } from 'react';
import { issuesAPI } from '../services/api';
import {
  Box,
  Typography,
  Grid,
  Card,
  CardContent,
  Chip,
  IconButton,
  Button,
  TextField,
  InputAdornment,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  Divider,
  Tabs,
  Tab,
  Stack,
  Paper,
  Alert,
} from '@mui/material';
import {
  Warning,
  Error,
  Info,
  CheckCircle,
  Search,
  Add,
  Close,
  Delete,
  Send,
  Comment,
} from '@mui/icons-material';
import { tokens } from '../theme';

const Issues = () => {
  const [issues, setIssues] = useState([]);
  const [loading, setLoading] = useState(true);

  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState(0); // 0: all, 1: open, 2: in_progress, 3: resolved
  const [filterPriority, setFilterPriority] = useState('all');
  const [openDialog, setOpenDialog] = useState(false);
  const [selectedIssue, setSelectedIssue] = useState(null);
  const [detailDialogOpen, setDetailDialogOpen] = useState(false);
  const [newComment, setNewComment] = useState('');
  const [resolveDialogOpen, setResolveDialogOpen] = useState(false);
  const [resolutionComment, setResolutionComment] = useState('');
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [newIssue, setNewIssue] = useState({
    title: '',
    description: '',
    priority: 'medium',
    type: 'delivery',
    orderId: '',
  });

  // Загрузка issues при монтировании компонента
  useEffect(() => {
    fetchIssues();
  }, []);

  const fetchIssues = async () => {
    try {
      setLoading(true);
      const response = await issuesAPI.getAll();
      const mappedIssues = response.data.map(issue => ({
        id: issue.id,
        title: `${issue.reason} - Заказ #${issue.order.tracking_number}`,
        description: issue.comment || issue.reason,
        priority: 'high', // По умолчанию высокий, можно добавить поле в backend
        status: mapBackendStatus(issue.status),
        type: 'delivery',
        orderId: issue.order.id,
        orderTracking: issue.order.tracking_number,
        courierName: issue.courier_name,
        courierId: issue.courier_id,
        reason: issue.reason,
        photoUrl: issue.photo_url,
        // Полная информация о заказе
        order: {
          id: issue.order.id,
          trackingNumber: issue.order.tracking_number,
          recipientName: issue.order.recipient_name,
          recipientPhone: issue.order.recipient_phone,
          dropoffAddress: issue.order.dropoff_address,
          pickupAddress: issue.order.pickup_address,
          status: issue.order.status,
          totalAmount: issue.order.total_amount,
          createdAt: issue.order.created_at,
        },
        createdAt: new Date(issue.created_at),
        comments: issue.admin_comment ? [{
          id: 1,
          text: issue.admin_comment,
          author: issue.resolved_by_name || 'Админ',
          createdAt: issue.resolved_at ? new Date(issue.resolved_at) : new Date(),
          isResolution: true
        }] : [],
      }));
      setIssues(mappedIssues);
    } catch (error) {
      console.error('Error fetching issues:', error);
    } finally {
      setLoading(false);
    }
  };

  // Маппинг статусов из backend в frontend
  const mapBackendStatus = (backendStatus) => {
    const statusMap = {
      'pending': 'open',
      'in_review': 'in_progress',
      'resolved': 'resolved',
      'rejected': 'resolved' // Отклоненные тоже считаем решенными
    };
    return statusMap[backendStatus] || 'open';
  };

  const priorityConfig = {
    critical: { label: 'Критичная', color: tokens.colors.danger, icon: <Error /> },
    high: { label: 'Высокая', color: '#F59E0B', icon: <Warning /> },
    medium: { label: 'Средняя', color: tokens.colors.info, icon: <Info /> },
    low: { label: 'Низкая', color: tokens.colors.textMuted, icon: <Info /> },
  };

  const statusConfig = {
    open: { label: 'Открыта', color: tokens.colors.danger },
    in_progress: { label: 'В работе', color: '#F59E0B' },
    resolved: { label: 'Решена', color: tokens.colors.success },
  };

  const typeConfig = {
    delivery: { label: 'Доставка' },
    damage: { label: 'Повреждение' },
    address: { label: 'Адрес' },
    courier: { label: 'Курьер' },
    payment: { label: 'Оплата' },
    other: { label: 'Другое' },
  };

  const getStatusFromTab = (tab) => {
    switch(tab) {
      case 0: return 'active'; // Изменили на 'active' чтобы показывать только активные проблемы
      case 1: return 'open';
      case 2: return 'in_progress';
      case 3: return 'resolved';
      default: return 'active';
    }
  };

  const filteredIssues = issues.filter((issue) => {
    const matchesSearch =
      searchQuery === '' ||
      issue.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
      issue.description.toLowerCase().includes(searchQuery.toLowerCase()) ||
      issue.orderId.toString().includes(searchQuery);

    const currentStatus = getStatusFromTab(activeTab);
    // 'active' означает все проблемы кроме решённых
    const matchesStatus = currentStatus === 'active'
      ? issue.status !== 'resolved'
      : issue.status === currentStatus;
    const matchesPriority = filterPriority === 'all' || issue.priority === filterPriority;

    return matchesSearch && matchesStatus && matchesPriority;
  });

  const handleOpenDialog = () => {
    setOpenDialog(true);
  };

  const handleCloseDialog = () => {
    setOpenDialog(false);
    setNewIssue({
      title: '',
      description: '',
      priority: 'medium',
      type: 'delivery',
      orderId: '',
    });
  };

  const handleCreateIssue = () => {
    const issue = {
      id: Math.max(...issues.map((i) => i.id)) + 1,
      ...newIssue,
      orderId: parseInt(newIssue.orderId),
      status: 'open',
      createdAt: new Date(),
      comments: [],
    };
    setIssues([issue, ...issues]);
    handleCloseDialog();
  };

  const handleIssueClick = (issue) => {
    setSelectedIssue(issue);
    setDetailDialogOpen(true);
    setNewComment('');
  };

  const handleCloseDetailDialog = () => {
    setDetailDialogOpen(false);
    setTimeout(() => setSelectedIssue(null), 200);
  };

  const handleAddComment = () => {
    if (!newComment.trim() || !selectedIssue) return;

    const comment = {
      id: (selectedIssue.comments?.length || 0) + 1,
      text: newComment,
      author: 'Админ',
      createdAt: new Date(),
    };

    const updatedIssues = issues.map((issue) => {
      if (issue.id === selectedIssue.id) {
        return {
          ...issue,
          comments: [...(issue.comments || []), comment],
        };
      }
      return issue;
    });

    setIssues(updatedIssues);
    setSelectedIssue({
      ...selectedIssue,
      comments: [...(selectedIssue.comments || []), comment],
    });
    setNewComment('');
  };

  const handleOpenResolveDialog = () => {
    setResolveDialogOpen(true);
  };

  const handleCloseResolveDialog = () => {
    setResolveDialogOpen(false);
    setResolutionComment('');
  };

  const handleConfirmResolve = async () => {
    if (!selectedIssue || !resolutionComment.trim()) return;

    try {
      // Отправляем запрос на backend
      await issuesAPI.resolve(selectedIssue.id, 'resolved', resolutionComment);

      // Перезагружаем список issues
      await fetchIssues();

      handleCloseResolveDialog();
      handleCloseDetailDialog();
    } catch (error) {
      console.error('Error resolving issue:', error);
      alert('Ошибка при решении проблемы');
    }
  };

  const handleOpenDeleteDialog = () => {
    setDeleteDialogOpen(true);
  };

  const handleCloseDeleteDialog = () => {
    setDeleteDialogOpen(false);
  };

  const handleConfirmDelete = () => {
    if (!selectedIssue) return;

    const updatedIssues = issues.filter((issue) => issue.id !== selectedIssue.id);
    setIssues(updatedIssues);
    setDeleteDialogOpen(false);
    handleCloseDetailDialog();
  };

  const handleStatusChange = (newStatus) => {
    if (!selectedIssue) return;

    const updatedIssues = issues.map((issue) => {
      if (issue.id === selectedIssue.id) {
        return { ...issue, status: newStatus };
      }
      return issue;
    });

    setIssues(updatedIssues);
    setSelectedIssue({ ...selectedIssue, status: newStatus });
  };

  const getPriorityCount = (priority) => {
    const currentStatus = getStatusFromTab(activeTab);
    const filtered = issues.filter((i) => {
      const matchesStatus = currentStatus === 'active'
        ? i.status !== 'resolved'
        : i.status === currentStatus;
      return matchesStatus;
    });

    if (priority === 'all') return filtered.length;
    return filtered.filter((i) => i.priority === priority).length;
  };

  const getTabCount = (tab) => {
    const status = getStatusFromTab(tab);
    if (status === 'active') {
      // Подсчитываем все проблемы кроме решённых
      return issues.filter((i) => i.status !== 'resolved').length;
    }
    return issues.filter((i) => i.status === status).length;
  };

  return (
    <Box>
      {/* Header */}
      <Box sx={{ mb: 4, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Box>
          <Typography variant="h3" sx={{ fontWeight: 700, color: tokens.colors.text, mb: 0.5, fontSize: '1.875rem' }}>
            Проблемы
          </Typography>
          <Typography variant="body1" sx={{ color: tokens.colors.textSecondary, fontSize: '0.9375rem' }}>
            Управление проблемами и инцидентами
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<Add />}
          onClick={handleOpenDialog}
          sx={{
            bgcolor: tokens.colors.primary,
            color: 'white',
            textTransform: 'none',
            fontWeight: 600,
            px: 3,
            py: 1.5,
            fontSize: '0.9375rem',
            borderRadius: `${tokens.borderRadius.element}px`,
            boxShadow: '0 2px 8px rgba(99, 102, 241, 0.25)',
            '&:hover': {
              bgcolor: tokens.colors.primaryHover,
              boxShadow: '0 4px 12px rgba(99, 102, 241, 0.35)',
            },
          }}
        >
          Создать проблему
        </Button>
      </Box>

      {/* Search and Filters */}
      <Box sx={{ mb: 3 }}>
        <Grid container spacing={2}>
          <Grid xs={12} md={6}>
            <TextField
              fullWidth
              placeholder="Поиск по проблемам..."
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
                '& .MuiOutlinedInput-root': {
                  borderRadius: `${tokens.borderRadius.element}px`,
                  bgcolor: tokens.colors.card,
                },
              }}
            />
          </Grid>
          <Grid xs={12} md={6}>
            <FormControl fullWidth>
              <InputLabel>Приоритет</InputLabel>
              <Select
                value={filterPriority}
                label="Приоритет"
                onChange={(e) => setFilterPriority(e.target.value)}
                sx={{ borderRadius: `${tokens.borderRadius.element}px`, bgcolor: tokens.colors.card }}
              >
                <MenuItem value="all">Все ({getPriorityCount('all')})</MenuItem>
                <MenuItem value="critical">Критичные ({getPriorityCount('critical')})</MenuItem>
                <MenuItem value="high">Высокие ({getPriorityCount('high')})</MenuItem>
                <MenuItem value="medium">Средние ({getPriorityCount('medium')})</MenuItem>
                <MenuItem value="low">Низкие ({getPriorityCount('low')})</MenuItem>
              </Select>
            </FormControl>
          </Grid>
        </Grid>
      </Box>

      {/* Tabs with Content */}
      <Box
        sx={{
          bgcolor: tokens.colors.card,
          borderRadius: `${tokens.borderRadius.card}px`,
          border: `1px solid ${tokens.colors.border}`,
        }}
      >
        <Tabs
          value={activeTab}
          onChange={(e, newValue) => setActiveTab(newValue)}
          sx={{
            borderBottom: `1px solid ${tokens.colors.border}`,
            px: 3,
            '& .MuiTabs-indicator': {
              backgroundColor: tokens.colors.primary,
              height: 3,
            },
            '& .MuiTab-root': {
              textTransform: 'none',
              fontWeight: 500,
              fontSize: '0.9375rem',
              color: tokens.colors.textSecondary,
              minHeight: 56,
              transition: 'all 0.2s',
              '&.Mui-selected': {
                color: tokens.colors.primary,
                fontWeight: 600,
              },
              '&:hover': {
                color: tokens.colors.primary,
              },
            },
          }}
        >
          <Tab label={`Все (${getTabCount(0)})`} />
          <Tab label={`Открытые (${getTabCount(1)})`} />
          <Tab label={`В работе (${getTabCount(2)})`} />
          <Tab label={`Решенные (${getTabCount(3)})`} />
        </Tabs>

        {/* Tab Content */}
        <Box sx={{ p: 3 }}>
          <Grid container spacing={2}>
        {filteredIssues.map((issue) => {
          const priority = priorityConfig[issue.priority];
          const status = statusConfig[issue.status];
          const type = typeConfig[issue.type];

          return (
            <Grid xs={12} key={issue.id}>
              <Card
                sx={{
                  borderRadius: `${tokens.borderRadius.card}px`,
                  borderLeft: `4px solid ${priority.color}`,
                  border: `1px solid ${tokens.colors.border}`,
                  transition: 'all 0.2s',
                  height: 80,
                  display: 'flex',
                  flexDirection: 'column',
                  cursor: 'pointer',
                  '&:hover': {
                    boxShadow: '0 4px 12px rgba(0,0,0,0.08)',
                    transform: 'translateY(-2px)',
                  },
                }}
                onClick={() => handleIssueClick(issue)}
              >
                <CardContent sx={{ p: 2.5, height: '100%', display: 'flex', alignItems: 'center', width: '100%' }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, width: '100%' }}>
                    {/* Priority Icon */}
                    <Box
                      sx={{
                        width: 40,
                        height: 40,
                        borderRadius: `${tokens.borderRadius.element}px`,
                        bgcolor: `${priority.color}15`,
                        color: priority.color,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        flexShrink: 0,
                      }}
                    >
                      {React.cloneElement(priority.icon, { sx: { fontSize: 20 } })}
                    </Box>

                    {/* Title & Description */}
                    <Box sx={{ width: 350, flexShrink: 0 }}>
                      <Typography variant="h6" sx={{ fontWeight: 600, fontSize: '0.9375rem', mb: 0.5, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                        {issue.title}
                      </Typography>
                      <Typography
                        variant="body2"
                        sx={{ color: tokens.colors.textSecondary, fontSize: '0.8125rem', lineHeight: 1.4, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}
                      >
                        {issue.description}
                      </Typography>
                    </Box>

                    {/* Order ID */}
                    <Chip
                      label={`#${issue.orderId}`}
                      size="small"
                      sx={{
                        fontSize: '0.75rem',
                        height: 24,
                        bgcolor: tokens.colors.bg,
                        fontWeight: 500,
                        width: 70,
                        flexShrink: 0,
                      }}
                    />

                    {/* Status */}
                    <Chip
                      label={status.label}
                      size="small"
                      sx={{
                        bgcolor: `${status.color}15`,
                        color: status.color,
                        fontWeight: 600,
                        fontSize: '0.75rem',
                        height: 24,
                        width: 90,
                        flexShrink: 0,
                      }}
                    />

                    {/* Priority */}
                    <Chip
                      label={priority.label}
                      size="small"
                      sx={{
                        bgcolor: `${priority.color}15`,
                        color: priority.color,
                        fontWeight: 600,
                        fontSize: '0.75rem',
                        height: 24,
                        width: 100,
                        flexShrink: 0,
                      }}
                    />

                    {/* Type */}
                    <Chip
                      label={type.label}
                      size="small"
                      sx={{
                        bgcolor: tokens.colors.bg,
                        fontWeight: 500,
                        fontSize: '0.75rem',
                        height: 24,
                        width: 110,
                        flexShrink: 0,
                      }}
                    />

                    {/* Date */}
                    <Typography
                      variant="caption"
                      sx={{ color: tokens.colors.textMuted, fontSize: '0.75rem', width: 150, flexShrink: 0, textAlign: 'right', ml: 'auto' }}
                    >
                      {new Date(issue.createdAt).toLocaleString('ru-RU')}
                    </Typography>
                  </Box>
                </CardContent>
              </Card>
            </Grid>
          );
        })}

        {filteredIssues.length === 0 && (
          <Grid xs={12}>
            <Box sx={{ textAlign: 'center', py: 8 }}>
              <CheckCircle sx={{ fontSize: 64, color: tokens.colors.textMuted, mb: 2 }} />
              <Typography variant="h6" sx={{ color: tokens.colors.textMuted, mb: 1 }}>
                Проблем не найдено
              </Typography>
              <Typography variant="body2" sx={{ color: tokens.colors.textLight }}>
                Попробуйте изменить фильтры или создайте новую проблему
              </Typography>
            </Box>
          </Grid>
        )}
          </Grid>
        </Box>
      </Box>

      {/* Create Issue Dialog */}
      <Dialog
        open={openDialog}
        onClose={handleCloseDialog}
        maxWidth="sm"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
          },
        }}
      >
        <DialogTitle sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', pb: 1 }}>
          <Typography variant="h6" sx={{ fontWeight: 600 }}>
            Создать проблему
          </Typography>
          <IconButton size="small" onClick={handleCloseDialog}>
            <Close />
          </IconButton>
        </DialogTitle>
        <Divider />
        <DialogContent sx={{ pt: 3 }}>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2.5 }}>
            <TextField
              fullWidth
              label="Заголовок"
              value={newIssue.title}
              onChange={(e) => setNewIssue({ ...newIssue, title: e.target.value })}
              placeholder="Краткое описание проблемы"
            />
            <TextField
              fullWidth
              label="Описание"
              multiline
              rows={4}
              value={newIssue.description}
              onChange={(e) => setNewIssue({ ...newIssue, description: e.target.value })}
              placeholder="Подробное описание проблемы"
            />
            <Grid container spacing={2}>
              <Grid xs={6}>
                <FormControl fullWidth>
                  <InputLabel>Приоритет</InputLabel>
                  <Select
                    value={newIssue.priority}
                    label="Приоритет"
                    onChange={(e) => setNewIssue({ ...newIssue, priority: e.target.value })}
                  >
                    <MenuItem value="low">Низкий</MenuItem>
                    <MenuItem value="medium">Средний</MenuItem>
                    <MenuItem value="high">Высокий</MenuItem>
                    <MenuItem value="critical">Критичный</MenuItem>
                  </Select>
                </FormControl>
              </Grid>
              <Grid xs={6}>
                <FormControl fullWidth>
                  <InputLabel>Тип</InputLabel>
                  <Select
                    value={newIssue.type}
                    label="Тип"
                    onChange={(e) => setNewIssue({ ...newIssue, type: e.target.value })}
                  >
                    <MenuItem value="delivery">Доставка</MenuItem>
                    <MenuItem value="damage">Повреждение</MenuItem>
                    <MenuItem value="address">Адрес</MenuItem>
                    <MenuItem value="courier">Курьер</MenuItem>
                    <MenuItem value="payment">Оплата</MenuItem>
                    <MenuItem value="other">Другое</MenuItem>
                  </Select>
                </FormControl>
              </Grid>
            </Grid>
            <TextField
              fullWidth
              label="ID заказа"
              type="number"
              value={newIssue.orderId}
              onChange={(e) => setNewIssue({ ...newIssue, orderId: e.target.value })}
              placeholder="Номер заказа"
            />
          </Box>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 3 }}>
          <Button onClick={handleCloseDialog} sx={{ textTransform: 'none' }}>
            Отмена
          </Button>
          <Button
            variant="contained"
            onClick={handleCreateIssue}
            disabled={!newIssue.title || !newIssue.description || !newIssue.orderId}
            sx={{
              bgcolor: tokens.colors.primary,
              textTransform: 'none',
              '&:hover': { bgcolor: tokens.colors.primaryHover },
            }}
          >
            Создать
          </Button>
        </DialogActions>
      </Dialog>

      {/* Issue Detail Dialog */}
      <Dialog
        open={detailDialogOpen}
        onClose={handleCloseDetailDialog}
        maxWidth="md"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
            maxHeight: '90vh',
          },
        }}
      >
        {selectedIssue && (
          <>
            <DialogTitle sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', pb: 2 }}>
              <Box>
                <Typography variant="h6" sx={{ fontWeight: 600, mb: 1 }}>
                  {selectedIssue.title}
                </Typography>
                <Stack direction="row" spacing={1} alignItems="center">
                  <Chip
                    label={statusConfig[selectedIssue.status]?.label}
                    size="small"
                    sx={{
                      bgcolor: `${statusConfig[selectedIssue.status]?.color}15`,
                      color: statusConfig[selectedIssue.status]?.color,
                      fontWeight: 600,
                      fontSize: '0.75rem',
                    }}
                  />
                  <Chip
                    label={priorityConfig[selectedIssue.priority]?.label}
                    size="small"
                    sx={{
                      bgcolor: `${priorityConfig[selectedIssue.priority]?.color}15`,
                      color: priorityConfig[selectedIssue.priority]?.color,
                      fontWeight: 600,
                      fontSize: '0.75rem',
                    }}
                  />
                  <Chip
                    label={typeConfig[selectedIssue.type]?.label}
                    size="small"
                    sx={{ bgcolor: tokens.colors.bg, fontSize: '0.75rem' }}
                  />
                </Stack>
              </Box>
              <IconButton onClick={handleCloseDetailDialog}>
                <Close />
              </IconButton>
            </DialogTitle>

            <Divider />

            <DialogContent sx={{ pt: 3 }}>
              <Stack spacing={3}>
                {/* Status Selector */}
                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1.5, display: 'block' }}>
                    Статус проблемы
                  </Typography>
                  <FormControl fullWidth>
                    <Select
                      value={selectedIssue.status}
                      onChange={(e) => handleStatusChange(e.target.value)}
                      sx={{
                        borderRadius: `${tokens.borderRadius.element}px`,
                        '& .MuiSelect-select': {
                          display: 'flex',
                          alignItems: 'center',
                        },
                      }}
                    >
                      <MenuItem value="open">
                        <Chip
                          label="Открыта"
                          size="small"
                          sx={{
                            bgcolor: `${statusConfig.open.color}15`,
                            color: statusConfig.open.color,
                            fontWeight: 600,
                            fontSize: '0.75rem',
                            mr: 1,
                          }}
                        />
                      </MenuItem>
                      <MenuItem value="in_progress">
                        <Chip
                          label="В работе"
                          size="small"
                          sx={{
                            bgcolor: `${statusConfig.in_progress.color}15`,
                            color: statusConfig.in_progress.color,
                            fontWeight: 600,
                            fontSize: '0.75rem',
                            mr: 1,
                          }}
                        />
                      </MenuItem>
                      <MenuItem value="resolved">
                        <Chip
                          label="Решена"
                          size="small"
                          sx={{
                            bgcolor: `${statusConfig.resolved.color}15`,
                            color: statusConfig.resolved.color,
                            fontWeight: 600,
                            fontSize: '0.75rem',
                            mr: 1,
                          }}
                        />
                      </MenuItem>
                    </Select>
                  </FormControl>
                </Box>

                <Divider />

                {/* Problem Description */}
                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1, display: 'block' }}>
                    Описание проблемы
                  </Typography>
                  <Typography variant="body1" sx={{ color: tokens.colors.text }}>
                    {selectedIssue.description}
                  </Typography>
                </Box>

                <Divider />

                {/* Courier Info */}
                {selectedIssue.courierName && (
                  <>
                    <Box>
                      <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1.5, display: 'block' }}>
                        Курьер
                      </Typography>
                      <Paper
                        elevation={0}
                        sx={{
                          p: 2,
                          bgcolor: tokens.colors.bg,
                          border: `1px solid ${tokens.colors.border}`,
                          borderRadius: `${tokens.borderRadius.element}px`
                        }}
                      >
                        <Typography variant="body1" sx={{ fontWeight: 600, mb: 0.5 }}>
                          {selectedIssue.courierName}
                        </Typography>
                        <Typography variant="caption" sx={{ color: tokens.colors.textMuted }}>
                          ID: {selectedIssue.courierId}
                        </Typography>
                      </Paper>
                    </Box>
                    <Divider />
                  </>
                )}

                {/* Order Info */}
                {selectedIssue.order && (
                  <>
                    <Box>
                      <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1.5, display: 'block' }}>
                        Информация о заказе
                      </Typography>
                      <Paper
                        elevation={0}
                        sx={{
                          p: 2.5,
                          bgcolor: tokens.colors.bg,
                          border: `1px solid ${tokens.colors.border}`,
                          borderRadius: `${tokens.borderRadius.element}px`
                        }}
                      >
                        <Stack spacing={2}>
                          <Box>
                            <Typography variant="caption" sx={{ color: tokens.colors.textMuted, mb: 0.5, display: 'block' }}>
                              Трек-номер
                            </Typography>
                            <Chip
                              label={selectedIssue.order.trackingNumber}
                              size="small"
                              sx={{ fontWeight: 600, fontSize: '0.875rem' }}
                            />
                          </Box>

                          <Box>
                            <Typography variant="caption" sx={{ color: tokens.colors.textMuted, mb: 0.5, display: 'block' }}>
                              Получатель
                            </Typography>
                            <Typography variant="body2" sx={{ fontWeight: 600 }}>
                              {selectedIssue.order.recipientName}
                            </Typography>
                            <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                              {selectedIssue.order.recipientPhone}
                            </Typography>
                          </Box>

                          <Box>
                            <Typography variant="caption" sx={{ color: tokens.colors.textMuted, mb: 0.5, display: 'block' }}>
                              Адрес доставки
                            </Typography>
                            <Typography variant="body2">
                              {selectedIssue.order.dropoffAddress}
                            </Typography>
                          </Box>

                          {selectedIssue.order.pickupAddress && (
                            <Box>
                              <Typography variant="caption" sx={{ color: tokens.colors.textMuted, mb: 0.5, display: 'block' }}>
                                Адрес отправления
                              </Typography>
                              <Typography variant="body2">
                                {selectedIssue.order.pickupAddress}
                              </Typography>
                            </Box>
                          )}

                          {selectedIssue.order.totalAmount && (
                            <Box>
                              <Typography variant="caption" sx={{ color: tokens.colors.textMuted, mb: 0.5, display: 'block' }}>
                                Сумма заказа
                              </Typography>
                              <Typography variant="body2" sx={{ fontWeight: 600 }}>
                                {selectedIssue.order.totalAmount} ₸
                              </Typography>
                            </Box>
                          )}
                        </Stack>
                      </Paper>
                    </Box>
                    <Divider />
                  </>
                )}

                {/* Photo */}
                {selectedIssue.photoUrl && (
                  <>
                    <Box>
                      <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1.5, display: 'block' }}>
                        Фото
                      </Typography>
                      <Box
                        component="img"
                        src={selectedIssue.photoUrl}
                        alt="Issue photo"
                        sx={{
                          width: '100%',
                          maxHeight: 300,
                          objectFit: 'contain',
                          borderRadius: `${tokens.borderRadius.element}px`,
                          border: `1px solid ${tokens.colors.border}`,
                        }}
                      />
                    </Box>
                    <Divider />
                  </>
                )}

                {/* Created At */}
                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 1, display: 'block' }}>
                    Дата создания проблемы
                  </Typography>
                  <Typography variant="body1">
                    {new Date(selectedIssue.createdAt).toLocaleString('ru-RU')}
                  </Typography>
                </Box>

                <Divider />

                {/* Comments Section */}
                <Box>
                  <Typography variant="caption" sx={{ color: tokens.colors.textSecondary, textTransform: 'uppercase', fontWeight: 600, mb: 2, display: 'block' }}>
                    <Comment sx={{ fontSize: 16, verticalAlign: 'middle', mr: 0.5 }} />
                    Комментарии ({selectedIssue.comments?.length || 0})
                  </Typography>

                  {selectedIssue.comments && selectedIssue.comments.length > 0 ? (
                    <Stack spacing={1.5} sx={{ mb: 2 }}>
                      {selectedIssue.comments.map((comment) => (
                        <Paper
                          key={comment.id}
                          elevation={0}
                          sx={{
                            p: 2,
                            bgcolor: comment.isResolution ? `${tokens.colors.success}10` : tokens.colors.bg,
                            border: `1px solid ${comment.isResolution ? tokens.colors.success : tokens.colors.border}`,
                            borderRadius: `${tokens.borderRadius.element}px`,
                          }}
                        >
                          {comment.isResolution && (
                            <Box sx={{ mb: 1.5, display: 'flex', alignItems: 'center', gap: 1 }}>
                              <CheckCircle sx={{ fontSize: 18, color: tokens.colors.success }} />
                              <Typography
                                variant="caption"
                                sx={{
                                  color: tokens.colors.success,
                                  fontWeight: 700,
                                  textTransform: 'uppercase',
                                  letterSpacing: '0.5px',
                                }}
                              >
                                Проблема решена
                              </Typography>
                            </Box>
                          )}
                          <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 1 }}>
                            <Typography variant="body2" sx={{ fontWeight: 600, color: tokens.colors.text }}>
                              {comment.author}
                            </Typography>
                            <Typography variant="caption" sx={{ color: tokens.colors.textMuted }}>
                              {new Date(comment.createdAt).toLocaleString('ru-RU')}
                            </Typography>
                          </Stack>
                          <Typography variant="body2" sx={{ color: tokens.colors.textSecondary }}>
                            {comment.text}
                          </Typography>
                        </Paper>
                      ))}
                    </Stack>
                  ) : (
                    <Alert severity="info" sx={{ mb: 2 }}>
                      Нет комментариев
                    </Alert>
                  )}

                  {/* Add Comment Form */}
                  <Stack direction="row" spacing={1}>
                    <TextField
                      fullWidth
                      placeholder="Добавить комментарий..."
                      value={newComment}
                      onChange={(e) => setNewComment(e.target.value)}
                      onKeyPress={(e) => {
                        if (e.key === 'Enter' && !e.shiftKey) {
                          e.preventDefault();
                          handleAddComment();
                        }
                      }}
                      multiline
                      maxRows={3}
                      sx={{
                        '& .MuiOutlinedInput-root': {
                          borderRadius: `${tokens.borderRadius.element}px`,
                        },
                      }}
                    />
                    <IconButton
                      onClick={handleAddComment}
                      disabled={!newComment.trim()}
                      sx={{
                        bgcolor: tokens.colors.primary,
                        color: 'white',
                        width: 40,
                        height: 40,
                        '&:hover': {
                          bgcolor: tokens.colors.primaryDark,
                        },
                        '&:disabled': {
                          bgcolor: tokens.colors.border,
                          color: tokens.colors.textMuted,
                        },
                      }}
                    >
                      <Send sx={{ fontSize: 20 }} />
                    </IconButton>
                  </Stack>
                </Box>
              </Stack>
            </DialogContent>

            <Divider />

            <DialogActions sx={{ px: 3, py: 2, gap: 1 }}>
              <Button
                onClick={handleOpenDeleteDialog}
                startIcon={<Delete />}
                sx={{
                  color: tokens.colors.danger,
                  textTransform: 'none',
                  '&:hover': {
                    bgcolor: `${tokens.colors.danger}10`,
                  },
                }}
              >
                Удалить
              </Button>
              <Box sx={{ flex: 1 }} />
              {selectedIssue.status !== 'resolved' && (
                <Button
                  onClick={handleOpenResolveDialog}
                  variant="contained"
                  startIcon={<CheckCircle />}
                  sx={{
                    bgcolor: tokens.colors.success,
                    textTransform: 'none',
                    fontWeight: 600,
                    '&:hover': {
                      bgcolor: tokens.colors.accent,
                    },
                  }}
                >
                  Проблема решена
                </Button>
              )}
              <Button
                onClick={handleCloseDetailDialog}
                variant="outlined"
                sx={{
                  textTransform: 'none',
                  borderColor: tokens.colors.border,
                  color: tokens.colors.text,
                  '&:hover': {
                    borderColor: tokens.colors.primary,
                    bgcolor: tokens.colors.primaryLight,
                  },
                }}
              >
                Закрыть
              </Button>
            </DialogActions>
          </>
        )}
      </Dialog>

      {/* Resolve Issue Dialog */}
      <Dialog
        open={resolveDialogOpen}
        onClose={handleCloseResolveDialog}
        maxWidth="sm"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
          },
        }}
      >
        <DialogTitle sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', pb: 1 }}>
          <Typography variant="h6" sx={{ fontWeight: 600 }}>
            Проблема решена
          </Typography>
          <IconButton size="small" onClick={handleCloseResolveDialog}>
            <Close />
          </IconButton>
        </DialogTitle>
        <Divider />
        <DialogContent sx={{ pt: 3 }}>
          <Stack spacing={2}>
            <Alert severity="success" sx={{ mb: 1 }}>
              Вы собираетесь отметить эту проблему как решённую
            </Alert>
            <TextField
              fullWidth
              label="Комментарий о решении *"
              multiline
              rows={4}
              value={resolutionComment}
              onChange={(e) => setResolutionComment(e.target.value)}
              placeholder="Опишите как была решена проблема..."
              helperText="Обязательно опишите способ решения проблемы"
              sx={{
                '& .MuiOutlinedInput-root': {
                  borderRadius: `${tokens.borderRadius.element}px`,
                },
              }}
            />
          </Stack>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 3 }}>
          <Button onClick={handleCloseResolveDialog} sx={{ textTransform: 'none' }}>
            Отмена
          </Button>
          <Button
            variant="contained"
            onClick={handleConfirmResolve}
            disabled={!resolutionComment.trim()}
            startIcon={<CheckCircle />}
            sx={{
              bgcolor: tokens.colors.success,
              textTransform: 'none',
              fontWeight: 600,
              '&:hover': { bgcolor: tokens.colors.accent },
              '&:disabled': {
                bgcolor: tokens.colors.border,
                color: tokens.colors.textMuted,
              },
            }}
          >
            Подтвердить решение
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete Confirmation Dialog */}
      <Dialog
        open={deleteDialogOpen}
        onClose={handleCloseDeleteDialog}
        maxWidth="xs"
        fullWidth
        PaperProps={{
          sx: {
            borderRadius: `${tokens.borderRadius.card}px`,
          },
        }}
      >
        <DialogTitle sx={{ pb: 2 }}>
          <Typography variant="h6" sx={{ fontWeight: 600, display: 'flex', alignItems: 'center', gap: 1 }}>
            <Delete sx={{ color: tokens.colors.danger }} />
            Удаление проблемы
          </Typography>
        </DialogTitle>
        <Divider />
        <DialogContent sx={{ pt: 3 }}>
          <Alert severity="warning" sx={{ mb: 2 }}>
            Это действие нельзя отменить!
          </Alert>
          <Typography variant="body1">
            Вы уверены, что хотите удалить эту проблему?
          </Typography>
          {selectedIssue && (
            <Box sx={{ mt: 2, p: 2, bgcolor: tokens.colors.bg, borderRadius: `${tokens.borderRadius.element}px` }}>
              <Typography variant="body2" sx={{ fontWeight: 600, mb: 0.5 }}>
                {selectedIssue.title}
              </Typography>
              <Typography variant="caption" sx={{ color: tokens.colors.textMuted }}>
                ID заказа: #{selectedIssue.orderId}
              </Typography>
            </Box>
          )}
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 3 }}>
          <Button onClick={handleCloseDeleteDialog} sx={{ textTransform: 'none' }}>
            Отмена
          </Button>
          <Button
            variant="contained"
            onClick={handleConfirmDelete}
            startIcon={<Delete />}
            sx={{
              bgcolor: tokens.colors.danger,
              textTransform: 'none',
              fontWeight: 600,
              '&:hover': {
                bgcolor: '#DC2626',
              },
            }}
          >
            Да, удалить
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
};

export default Issues;
