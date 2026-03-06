import 'package:flutter/material.dart';
import '../services/api_service.dart';

class NotificationItem {
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String icon;
  final String color;
  final String timestamp;
  final String? notes;
  final bool isPending;
  final bool isRead;
  final Map<String, dynamic> data;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.timestamp,
    this.notes,
    this.isPending = false,
    this.isRead = false,
    required this.data,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'notifications',
      color: json['color']?.toString() ?? '#5B67CA',
      timestamp: json['timestamp']?.toString() ?? '',
      notes: json['notes']?.toString(),
      isPending: json['is_pending'] == true || json['is_pending'] == 1,
      isRead: json['is_read'] == true || json['is_read'] == 1,
      data: json['data'] is Map<String, dynamic> ? json['data'] : {},
    );
  }

  Color get colorValue {
    try {
      return Color(int.parse(color.replaceFirst('#', '0xFF')));
    } catch (e) {
      return const Color(0xFF5B67CA);
    }
  }

  IconData get iconData {
    switch (icon) {
      case 'person_add':
        return Icons.person_add;
      case 'local_shipping':
        return Icons.local_shipping;
      case 'update':
        return Icons.update;
      case 'assignment':
        return Icons.assignment;
      default:
        return Icons.notifications;
    }
  }

  String get formattedTime {
    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return timestamp;
    }
  }
}

class NotificationCounts {
  final int newCustomers;
  final int pendingCustomers;
  final int newShipments;
  final int statusChanges;
  final int manifestUpdates;
  final int total;

  NotificationCounts({
    this.newCustomers = 0,
    this.pendingCustomers = 0,
    this.newShipments = 0,
    this.statusChanges = 0,
    this.manifestUpdates = 0,
    this.total = 0,
  });

  factory NotificationCounts.fromJson(Map<String, dynamic> json) {
    return NotificationCounts(
      newCustomers: int.tryParse(json['new_customers']?.toString() ?? '0') ?? 0,
      pendingCustomers:
          int.tryParse(json['pending_customers']?.toString() ?? '0') ?? 0,
      newShipments: int.tryParse(json['new_shipments']?.toString() ?? '0') ?? 0,
      statusChanges:
          int.tryParse(json['status_changes']?.toString() ?? '0') ?? 0,
      manifestUpdates:
          int.tryParse(json['manifest_updates']?.toString() ?? '0') ?? 0,
      total: int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

class NotificationProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<NotificationItem> _notifications = [];
  List<dynamic> _pendingPersons = [];
  NotificationCounts _counts = NotificationCounts();
  bool _isLoading = false;
  String? _error;
  String _selectedFilter = 'all';
  bool _showRead = false;
  int? _userId;
  String? _userType;

  List<NotificationItem> get notifications => _filteredNotifications;
  List<NotificationItem> get allNotifications => _notifications;
  List<dynamic> get pendingPersons => _pendingPersons;
  NotificationCounts get counts => _counts;
  int get pendingCount => _counts.pendingCustomers;
  int get totalCount => _counts.total;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedFilter => _selectedFilter;
  bool get showRead => _showRead;

  List<NotificationItem> get _filteredNotifications {
    // 1. First filter by read status if needed
    List<NotificationItem> filtered = _notifications;
    if (!_showRead) {
      filtered = filtered.where((n) => !n.isRead).toList();
    }

    // 2. Then filter by category
    if (_selectedFilter == 'all') return filtered;

    return filtered.where((n) {
      switch (_selectedFilter) {
        case 'customers':
          return n.type == 'new_customer';
        case 'shipments':
          return n.type == 'new_shipment' || n.type == 'shipment_status';
        case 'manifests':
          return n.type == 'new_manifest' || n.type == 'manifest_update';
        case 'pending':
          return n.isPending;
        default:
          return true;
      }
    }).toList();
  }

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void toggleShowRead() {
    _showRead = !_showRead;
    fetchNotifications();
  }

  void setUserId(int? id, {String? type}) {
    _userId = id;
    if (type != null) _userType = type;
  }

  Future<void> fetchNotifications() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getNotifications(
        userId: _userId,
        userType: _userType,
        showRead: _showRead,
      );
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        if (data != null) {
          // Parse notifications
          if (data['notifications'] is List) {
            _notifications = (data['notifications'] as List)
                .map((json) => NotificationItem.fromJson(json))
                .toList();
          }

          // Parse counts
          if (data['counts'] is Map<String, dynamic>) {
            _counts = NotificationCounts.fromJson(data['counts']);
          }
        }
      } else {
        _error = response.data?['message'] ?? 'Failed to fetch notifications';
      }
    } catch (e) {
      _error = 'Network error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchPendingPersons() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getPendingPersons();
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        if (data != null && data['persons'] is List) {
          _pendingPersons = data['persons'];
        } else {
          _pendingPersons = [];
        }
      } else {
        _error = response.data != null
            ? response.data['message']
            : 'Empty response from server';
      }
    } catch (e) {
      _error = 'Failed to fetch pending persons: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> activatePerson(int personId) async {
    try {
      final response = await _apiService.activatePerson(personId);
      if (response.data != null && response.data['success'] == true) {
        await fetchNotifications();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> markAsRead(String notifKey) async {
    if (_userId == null) return;

    // Optimistic update
    final index = _notifications.indexWhere((n) => n.id == notifKey);
    if (index != -1) {
      final item = _notifications[index];
      if (!item.isRead) {
        _notifications[index] = NotificationItem(
          id: item.id,
          type: item.type,
          title: item.title,
          subtitle: item.subtitle,
          icon: item.icon,
          color: item.color,
          timestamp: item.timestamp,
          notes: item.notes,
          isPending: item.isPending,
          isRead: true,
          data: item.data,
        );
        notifyListeners();
      }
    }

    try {
      await _apiService.markNotificationRead(_userId!, notifKey);
      // If we are not showing read, we should refresh to hide it
      if (!_showRead) {
        fetchNotifications();
      }
    } catch (e) {
      // Handle error silently or log
    }
  }

  void refresh() {
    fetchNotifications();
  }
}
