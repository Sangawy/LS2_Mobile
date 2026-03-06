import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../system/services/api_service.dart';
import '../../shared/widgets/common_app_bar.dart';

class ManageUsersView extends StatefulWidget {
  const ManageUsersView({super.key});

  @override
  State<ManageUsersView> createState() => _ManageUsersViewState();
}

class _ManageUsersViewState extends State<ManageUsersView> {
  final ApiService _apiService = ApiService();
  List<dynamic> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.getUsers();
      if (response.data['success']) {
        final data = response.data['data'];
        setState(() {
          _users = (data != null && data['users'] != null)
              ? data['users']
              : (response.data['users'] ?? []);
        });
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  Future<void> _deleteUser(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this staff user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await _apiService.deleteStaffUser(id);
        if (res.data['success']) {
          _showSuccess('User deleted');
          _fetchData();
        } else {
          _showError(res.data['message'] ?? 'Failed to delete');
        }
      } catch (e) {
        _showError('Error: $e');
      }
    }
  }

  void _openUserForm([dynamic user]) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => UserFormDialog(
        user: user,
        onSaved: _fetchData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: const CommonAppBar(
        title: 'Staff Management',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: _users.isEmpty
                  ? _buildEmptyState(colorScheme, theme)
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _users.length,
                      itemBuilder: (context, index) {
                        return _buildUserCard(
                            _users[index], colorScheme, theme);
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openUserForm(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
    );
  }

  Widget _buildUserCard(
      dynamic user, ColorScheme colorScheme, ThemeData theme) {
    final bool isActive = (user['Is_Active']?.toString() == '1');
    final String fullName = user['Name_en'] ?? 'Unknown User';
    final String loginName = user['Logo'] ?? 'n/a';
    final int id = int.tryParse(user['id']?.toString() ?? '0') ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          child: Icon(
            Icons.person,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                fullName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (!isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Disabled',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              '@$loginName',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                user['Role_Name'] ?? 'Staff',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              onPressed: () => _openUserForm(user),
              icon: const Icon(Icons.edit, size: 20),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => _deleteUser(id),
              icon: const Icon(Icons.delete_outline, size: 20),
              style: IconButton.styleFrom(
                foregroundColor: Colors.red,
                backgroundColor: Colors.red.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No staff users found',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _fetchData,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// دیالۆگی فۆرم
// =====================================================

class UserFormDialog extends StatefulWidget {
  final dynamic user;
  final VoidCallback onSaved;

  const UserFormDialog({super.key, this.user, required this.onSaved});

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _usernameController;
  late TextEditingController _phoneController;
  late TextEditingController _passwordController;

  int? _selectedRoleId;
  int? _selectedWarehouseId;
  bool _isActive = true;
  bool _isSaving = false;
  bool _isLoadingDropdowns = true;

  List<dynamic> _roles = [];
  List<dynamic> _warehouses = [];
  List<int> _selectedAccessWarehouseIds = [];
  List<String> _selectedNavPermissionKeys = [];

  final List<Map<String, String>> _allNavPermissions = [
    {'key': 'dashboard', 'label': 'Dashboard'},
    {'key': 'customers', 'label': 'Customers'},
    {'key': 'shipments', 'label': 'Shipments'},
    {'key': 'manifest', 'label': 'Manifests'},
    {'key': 'receipts', 'label': 'Receipts'},
    {'key': 'reports', 'label': 'Reports'},
    {'key': 'settings', 'label': 'Settings'},
  ];

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.user?['Name_en'] ?? '');
    _usernameController =
        TextEditingController(text: widget.user?['Logo'] ?? '');
    _phoneController = TextEditingController(text: widget.user?['Mobil'] ?? '');
    _passwordController = TextEditingController();
    _isActive = widget.user?['Is_Active']?.toString() != '0';
    _selectedRoleId = int.tryParse(widget.user?['Role_ID']?.toString() ?? '');
    _selectedWarehouseId =
        int.tryParse(widget.user?['Default_Warehouse_ID']?.toString() ?? '');

    if (widget.user != null) {
      if (widget.user['warehouse_access'] is List) {
        _selectedAccessWarehouseIds = List<int>.from(
          widget.user['warehouse_access'].map((id) => int.parse(id.toString())),
        );
      }
      if (widget.user['nav_permissions'] is List) {
        _selectedNavPermissionKeys =
            List<String>.from(widget.user['nav_permissions']);
      }
    } else {
      _selectedNavPermissionKeys = ['dashboard', 'shipments'];
    }

    _fetchDropdowns();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _fetchDropdowns() async {
    setState(() => _isLoadingDropdowns = true);
    try {
      final roleRes = await ApiService().getRoles();
      final branchRes = await ApiService().getBranches();
      if (mounted) {
        setState(() {
          _roles =
              roleRes.data['data']?['roles'] ?? roleRes.data['roles'] ?? [];
          final wData = branchRes.data['data'];
          if (wData is List) {
            _warehouses = wData;
          } else if (wData is Map && wData['warehouses'] is List) {
            _warehouses = wData['warehouses'];
          } else {
            _warehouses = branchRes.data['warehouses'] ?? [];
          }
          _isLoadingDropdowns = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching dropdowns: $e');
      if (mounted) setState(() => _isLoadingDropdowns = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a role')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final data = {
        'name_en': _nameController.text,
        'logo': _usernameController.text,
        'mobil': _phoneController.text,
        'role_id': _selectedRoleId,
        'warehouse_id': _selectedWarehouseId,
        'is_active': _isActive ? '1' : '0',
        'warehouse_access': jsonEncode(_selectedAccessWarehouseIds),
        'nav_permissions': jsonEncode(_selectedNavPermissionKeys),
      };

      if (_passwordController.text.isNotEmpty) {
        data['password'] = _passwordController.text;
      }

      Response res;
      if (widget.user != null) {
        data['id'] = widget.user['id'];
        res = await ApiService().updateStaffUser(data);
      } else {
        if (_passwordController.text.isEmpty) {
          throw Exception('Password is required for new users');
        }
        res = await ApiService().addStaffUser(data);
      }

      if (res.data['success']) {
        widget.onSaved();
        if (mounted) Navigator.pop(context);
      } else {
        throw Exception(res.data['message'] ?? 'Failed to save');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isEdit = widget.user != null;

    return DefaultTabController(
      length: 3,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 550, maxHeight: 700),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEdit ? 'Edit User' : 'Add User',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Info'),
                  Tab(text: 'Access'),
                  Tab(text: 'Permissions'),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildGeneralInfoTab(theme),
                    _buildWarehouseAccessTab(theme),
                    _buildPermissionsTab(theme),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed:
                            (_isSaving || _isLoadingDropdowns) ? null : _save,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isEdit ? 'Update' : 'Create'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGeneralInfoTab(ThemeData theme) {
    final bool isEdit = widget.user != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name *',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: 'Username *',
                prefixIcon: const Icon(Icons.alternate_email),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'Phone',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              decoration: InputDecoration(
                labelText: isEdit ? 'Password (Optional)' : 'Password *',
                prefixIcon: const Icon(Icons.lock_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              obscureText: true,
              validator: (v) => (!isEdit && v!.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            if (_isLoadingDropdowns)
              const LinearProgressIndicator()
            else ...[
              DropdownButtonFormField<int>(
                value: _selectedRoleId,
                decoration: InputDecoration(
                  labelText: 'Role *',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
                items: _roles.map<DropdownMenuItem<int>>((r) {
                  return DropdownMenuItem<int>(
                    value: int.tryParse((r['Role_ID'] ?? r['id']).toString()),
                    child: Text(r['Role_Name'] ?? r['name'] ?? 'No Name'),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _selectedRoleId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _selectedWarehouseId,
                decoration: InputDecoration(
                  labelText: 'Default Warehouse',
                  prefixIcon: const Icon(Icons.warehouse_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _warehouses.map<DropdownMenuItem<int>>((w) {
                  return DropdownMenuItem<int>(
                    value:
                        int.tryParse((w['Warehouse_ID'] ?? w['id']).toString()),
                    child: Text(
                      w['Warehouse_Name_en'] ??
                          w['Warehouse_Name'] ??
                          w['name'] ??
                          'No Name',
                    ),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _selectedWarehouseId = v),
              ),
            ],
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Active Account'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarehouseAccessTab(ThemeData theme) {
    if (_isLoadingDropdowns) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _warehouses.length,
      itemBuilder: (context, index) {
        final w = _warehouses[index];
        final id = int.tryParse((w['Warehouse_ID'] ?? w['id']).toString()) ?? 0;
        final name = w['Warehouse_Name_en'] ??
            w['Warehouse_Name'] ??
            w['name'] ??
            'Warehouse';
        final isSelected = _selectedAccessWarehouseIds.contains(id);

        return CheckboxListTile(
          title: Text(name),
          value: isSelected,
          onChanged: (val) {
            setState(() {
              if (val == true) {
                _selectedAccessWarehouseIds.add(id);
              } else {
                _selectedAccessWarehouseIds.remove(id);
              }
            });
          },
        );
      },
    );
  }

  Widget _buildPermissionsTab(ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _allNavPermissions.length,
      itemBuilder: (context, index) {
        final p = _allNavPermissions[index];
        final key = p['key']!;
        final label = p['label']!;
        final isSelected = _selectedNavPermissionKeys.contains(key);

        return CheckboxListTile(
          title: Text(label),
          value: isSelected,
          onChanged: (val) {
            setState(() {
              if (val == true) {
                _selectedNavPermissionKeys.add(key);
              } else {
                _selectedNavPermissionKeys.remove(key);
              }
            });
          },
        );
      },
    );
  }
}
