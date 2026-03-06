import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../providers/shipment_provider.dart';
import '../theme/app_theme.dart';

class DialogUtils {
  static void showUpdateStatusDialog(
      BuildContext context, ShipmentModel shipment) async {
    final provider = context.read<ShipmentProvider>();
    final authProvider = context.read<AuthProvider>();

    // Show loading indicator while fetching data
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final statuses = await provider.getAllStatuses();
    final branches = await provider.getBranches(userId: authProvider.user?.id);

    if (!context.mounted) return;
    Navigator.pop(context); // Close loading indicator

    final user = authProvider.user;
    final bool isAdmin = [
      'SYSTEM ADMINISTRATOR',
      'ADMINISTRATOR',
      'ADMIN',
      'SYSTEM ADMIN'
    ].contains(user?.roleName?.toUpperCase().trim());

    int? selectedStatusId;
    int? selectedBranchId = user?.defaultWarehouseId;

    // Validate that the selectedBranchId actually exists in the branches list
    // This prevents "There should be exactly one item with [DropdownButton]'s value" error
    if (selectedBranchId != null && branches.isNotEmpty) {
      final bool exists = branches.any((b) =>
          int.tryParse(b['Warehouse_ID'].toString()) == selectedBranchId);
      if (!exists) {
        selectedBranchId = null;
      }
    }

    final notesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24), topRight: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Update Status',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Tracking: ${shipment.trackingNumber}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14)),
              const SizedBox(height: 24),

              // Status Dropdown
              const Text('New Status',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                hint: const Text('Select Status'),
                items:
                    statuses.fold<List<DropdownMenuItem<int>>>([], (items, s) {
                  int? id;
                  // Try multiple keys for ID
                  for (final key in ['Status_ID', 'status_id', 'id', 'ID']) {
                    if (s.containsKey(key)) {
                      id = int.tryParse(s[key].toString());
                      if (id != null) break;
                    }
                  }

                  String name = 'Unknown';
                  for (final key in [
                    'name_en', // Priority as per request
                    'Status_Name_en',
                    'Status_Name',
                    'Naw',
                    'status_name',
                    'name',
                    'Name'
                  ]) {
                    if (s.containsKey(key)) {
                      name = s[key]?.toString() ?? 'Unknown';
                      if (name != 'Unknown') break;
                    }
                  }

                  if (id != null && !items.any((item) => item.value == id)) {
                    items.add(DropdownMenuItem<int>(
                      value: id,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    ));
                  }
                  return items;
                }),
                onChanged: (val) => setModalState(() => selectedStatusId = val),
              ),
              const SizedBox(height: 20),

              // Location Dropdown (Only for Admin, others see it locked)
              const Text('Current Location',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: selectedBranchId,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isAdmin ? Colors.grey[100] : Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  enabled: isAdmin,
                ),
                hint: const Text('Select Warehouse'),
                items:
                    branches.fold<List<DropdownMenuItem<int>>>([], (items, b) {
                  int? id;
                  // Try multiple keys for ID
                  for (final key in [
                    'Warehouse_ID',
                    'warehouse_id',
                    'id',
                    'ID'
                  ]) {
                    if (b.containsKey(key)) {
                      id = int.tryParse(b[key].toString());
                      if (id != null) break;
                    }
                  }

                  String name = 'Unknown';
                  for (final key in [
                    'name_en', // Priority as per request
                    'Warehouse_Name',
                    'warehouse_name',
                    'name',
                    'Name',
                    'Naw'
                  ]) {
                    if (b.containsKey(key)) {
                      name = b[key]?.toString() ?? 'Unknown';
                      if (name != 'Unknown') break;
                    }
                  }

                  if (id != null && !items.any((item) => item.value == id)) {
                    items.add(DropdownMenuItem<int>(
                      value: id,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    ));
                  }
                  return items;
                }),
                onChanged: isAdmin
                    ? (val) => setModalState(() => selectedBranchId = val)
                    : null,
              ),
              const SizedBox(height: 20),

              // Notes
              const Text('Notes',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Add optional notes...',
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (selectedStatusId == null ||
                          selectedStatusId == shipment.currentStatusId)
                      ? null
                      : () async {
                          if (selectedStatusId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Please select a status')),
                            );
                            return;
                          }

                          final success = await provider.updateStatus(
                            shipmentId: shipment.shipmentId,
                            statusId: selectedStatusId!,
                            locationId: selectedBranchId,
                            notes: notesController.text,
                            userId: authProvider.user?.id ?? 0,
                          );

                          if (!context.mounted) return;
                          Navigator.pop(context); // Close sheet

                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Status updated successfully'),
                                  backgroundColor: Colors.green),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(provider.error ??
                                      'Failed to update status'),
                                  backgroundColor: Colors.red),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (selectedStatusId == null ||
                            selectedStatusId == shipment.currentStatusId)
                        ? Colors.grey[300]
                        : AppTheme.primaryColor,
                    foregroundColor: (selectedStatusId == null ||
                            selectedStatusId == shipment.currentStatusId)
                        ? Colors.grey[500]
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: provider.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          (selectedStatusId != null &&
                                  selectedStatusId == shipment.currentStatusId)
                              ? 'Already at this status'
                              : 'Update Status',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
