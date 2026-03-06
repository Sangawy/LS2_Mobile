import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../system/models/receipt.dart';
import '../../shared/widgets/silver_card.dart';
import '../../system/services/api_service.dart';
import 'receipt_detail_view.dart';
import '../../shared/widgets/common_app_bar.dart';

class ManageReceiptsView extends StatefulWidget {
  const ManageReceiptsView({super.key});

  @override
  State<ManageReceiptsView> createState() => _ManageReceiptsViewState();
}

class _ManageReceiptsViewState extends State<ManageReceiptsView> {
  List<ReceiptModel> _receipts = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  List<ReceiptModel> _filteredReceipts = [];
  String _selectedFilter = 'All'; // All, Today, Week

  @override
  void initState() {
    super.initState();
    _fetchReceipts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchReceipts() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService().getReceipts();
      if (response.data['success'] == true) {
        final List<dynamic> data = response.data['data']['receipts'] ?? [];
        setState(() {
          _receipts = data.map((e) => ReceiptModel.fromJson(e)).toList();
          _filteredReceipts = _receipts;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading receipts: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      final query = _searchController.text.toLowerCase();
      final now = DateTime.now();

      _filteredReceipts = _receipts.where((r) {
        // 1. Text Search Filter
        final name = r.customerName.toLowerCase();
        final naw = r.customerNaw?.toLowerCase() ?? '';
        final id = r.receiptId.toString();
        final receiver = r.receivedByName.toLowerCase();
        final matchesSearch = name.contains(query) ||
            naw.contains(query) ||
            id.contains(query) ||
            receiver.contains(query);

        if (!matchesSearch) return false;

        // 2. Date Range Filter
        if (_selectedFilter == 'All') return true;

        if (r.receiptDate == null) return false;
        final date = DateTime.parse(r.receiptDate!);

        if (_selectedFilter == 'Today') {
          return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
        }

        if (_selectedFilter == 'Week') {
          final weekAgo = now.subtract(const Duration(days: 7));
          return date.isAfter(weekAgo);
        }

        return true;
      }).toList();
    });
  }

  int _countToday() {
    final now = DateTime.now();
    return _receipts.where((r) {
      if (r.receiptDate == null) return false;
      final date = DateTime.parse(r.receiptDate!);
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).length;
  }

  int _countThisWeek() {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    return _receipts.where((r) {
      if (r.receiptDate == null) return false;
      final date = DateTime.parse(r.receiptDate!);
      return date.isAfter(weekAgo);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: CommonAppBar(
        title: 'Receipts',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // بەشی گەڕان و ئاماران
          Container(
            padding: const EdgeInsets.all(16),
            color: colorScheme.surface,
            child: Column(
              children: [
                // خانەی گەڕان
                TextField(
                  controller: _searchController,
                  onChanged: (_) => _applyFilters(),
                  decoration: InputDecoration(
                    hintText: 'Search receipts...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                ),
                const SizedBox(height: 16),

                // کارتەکانی ئامار
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Total',
                        '${_receipts.length}',
                        Icons.receipt_long,
                        colorScheme.primaryContainer,
                        colorScheme.onPrimaryContainer,
                        theme,
                        onTap: () {
                          setState(() => _selectedFilter = 'All');
                          _applyFilters();
                        },
                        isSelected: _selectedFilter == 'All',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'Today',
                        '${_countToday()}',
                        Icons.today,
                        colorScheme.secondaryContainer,
                        colorScheme.onSecondaryContainer,
                        theme,
                        onTap: () {
                          setState(() => _selectedFilter = 'Today');
                          _applyFilters();
                        },
                        isSelected: _selectedFilter == 'Today',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'Week',
                        '${_countThisWeek()}',
                        Icons.date_range,
                        colorScheme.tertiaryContainer,
                        colorScheme.onTertiaryContainer,
                        theme,
                        onTap: () {
                          setState(() => _selectedFilter = 'Week');
                          _applyFilters();
                        },
                        isSelected: _selectedFilter == 'Week',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // لیستی وەسڵەکان
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _fetchReceipts,
                    child: _filteredReceipts.isEmpty
                        ? _buildEmptyState(colorScheme, theme)
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _filteredReceipts.length,
                            itemBuilder: (context, index) {
                              return _buildReceiptCard(
                                _filteredReceipts[index],
                                colorScheme,
                                theme,
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color backgroundColor,
    Color textColor,
    ThemeData theme, {
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: textColor, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
        ),
        child: Column(
          children: [
            Icon(icon, color: textColor, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(
    ReceiptModel receipt,
    ColorScheme colorScheme,
    ThemeData theme,
  ) {
    final dateStr = receipt.receiptDate != null
        ? DateFormat('MMM dd, yyyy • hh:mm a')
            .format(DateTime.parse(receipt.receiptDate!))
        : 'Unknown Date';

    return SilverCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _viewReceiptDetail(receipt),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF455A64).withValues(alpha: 0.1),
                      const Color(0xFF7B88EF).withValues(alpha: 0.1)
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: Color(0xFF455A64),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Information
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Receipt #${receipt.receiptId}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF2D3142),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF43A047).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${receipt.itemsCount} Items',
                            style: const TextStyle(
                              color: Color(0xFF43A047),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      receipt.customerName,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time,
                            size: 14, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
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

  Future<void> _viewReceiptDetail(ReceiptModel receipt) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptDetailView(receipt: receipt),
      ),
    );
    _fetchReceipts();
  }

  Widget _buildEmptyState(ColorScheme colorScheme, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 80,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isEmpty
                ? 'No receipts found'
                : 'No matching receipts',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
