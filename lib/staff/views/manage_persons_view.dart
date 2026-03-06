import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/models/person.dart';
import '../../system/services/api_service.dart';
import '../../system/providers/notification_provider.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import '../../system/utils/pdf_helper.dart';
import 'dart:typed_data';

class ManagePersonsView extends StatefulWidget {
  const ManagePersonsView({super.key});

  @override
  State<ManagePersonsView> createState() => _ManagePersonsViewState();
}

class _ManagePersonsViewState extends State<ManagePersonsView> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Person> _allPersons = [];
  bool _isLoadingAll = false;
  String? _errorAll;

  @override
  void initState() {
    super.initState();
    _fetchAllPersons();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().fetchPendingPersons();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllPersons() async {
    if (!mounted) return;
    setState(() {
      _isLoadingAll = true;
      _errorAll = null;
    });
    try {
      final response = await _apiService.getPersons();
      if (response.data['success'] == true) {
        final List data = response.data['data']['persons'];
        if (mounted) {
          setState(() {
            _allPersons = data.map((e) => Person.fromJson(e)).toList();
            _isLoadingAll = false;
          });
        }
      } else {
        if (mounted)
          setState(() {
            _allPersons = [];
            _errorAll = response.data['message'];
            _isLoadingAll = false;
          });
      }
    } catch (e) {
      if (mounted)
        setState(() {
          _errorAll = 'Failed to load customers.';
          _isLoadingAll = false;
        });
    }
  }

  Future<void> _searchPersons(String term) async {
    if (term.isEmpty) {
      _fetchAllPersons();
      return;
    }
    setState(() => _isLoadingAll = true);
    try {
      final response = await _apiService.searchPersons(term);
      if (response.data['success'] == true && mounted) {
        final List data = response.data['data']['persons'];
        setState(() {
          _allPersons = data.map((e) => Person.fromJson(e)).toList();
          _isLoadingAll = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAll = false);
    }
  }

  Future<void> _deletePerson(Person person) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Delete Customer'),
        content: Text('Are you sure you want to delete ${person.nameEn}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        final response = await _apiService.deletePerson(person.id);
        if (mounted) {
          final ok = response.data['success'] == true;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(response.data['message'] ?? (ok ? 'Deleted' : 'Error')),
            backgroundColor:
                ok ? Colors.green : Theme.of(context).colorScheme.error,
          ));
          if (ok) _fetchAllPersons();
        }
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Delete failed')));
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<NotificationProvider>();
    final pendingCount = provider.pendingCount;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: NestedScrollView(
          headerSliverBuilder: (_, __) => [
            SliverAppBar(
              expandedHeight: 0,
              floating: false,
              pinned: true,
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios,
                    color: Colors.white, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              centerTitle: true,
              title: Text(
                'Customers',
                style: TextStyle(
                  color: cs.onPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: ColoredBox(
                  color: cs.surface,
                  child: TabBar(
                    labelColor: cs.primary,
                    unselectedLabelColor: cs.onSurfaceVariant,
                    indicatorColor: cs.primary,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                    unselectedLabelStyle: const TextStyle(fontSize: 13),
                    tabs: [
                      const Tab(text: 'All Customers'),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Pending'),
                            if (pendingCount > 0) ...[
                              const SizedBox(width: 6),
                              _Badge(count: pendingCount),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _buildAllTab(),
              _buildPendingTab(provider),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showPersonFormDialog(context),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Add Customer',
              style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  // ── All tab ────────────────────────────────────────────────────────
  Widget _buildAllTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SearchBar(
            controller: _searchController,
            hintText: 'Search by name, ID or mobile…',
            onChanged: _searchPersons,
            leading: const Icon(Icons.search_rounded),
            elevation: const WidgetStatePropertyAll(1),
            padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 16)),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchAllPersons,
            child: _isLoadingAll && _allPersons.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _errorAll != null && _allPersons.isEmpty
                    ? Center(child: Text(_errorAll!))
                    : _allPersons.isEmpty
                        ? _EmptyState(
                            icon: Icons.people_outline_rounded,
                            message: _searchController.text.isEmpty
                                ? 'No customers yet'
                                : 'No matching customers',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            itemCount: _allPersons.length,
                            itemBuilder: (_, i) => _PersonCard(
                              person: _allPersons[i],
                              isPending: false,
                              onEdit: () => _showPersonFormDialog(context,
                                  person: _allPersons[i]),
                              onDelete: () => _deletePerson(_allPersons[i]),
                              onView: () =>
                                  _showPersonDetails(context, _allPersons[i]),
                              onPrint: () =>
                                  _showPrintDialog(context, _allPersons[i]),
                            ),
                          ),
          ),
        ),
      ],
    );
  }

  // ── Pending tab ────────────────────────────────────────────────────
  Widget _buildPendingTab(NotificationProvider provider) {
    if (provider.isLoading)
      return const Center(child: CircularProgressIndicator());

    final pending = provider.pendingPersons;
    if (pending.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => provider.fetchPendingPersons(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const _EmptyState(
              icon: Icons.person_search_rounded,
              message: 'No pending customers',
              subtitle: 'New registrations will appear here',
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchPendingPersons(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: pending.length,
        itemBuilder: (_, i) {
          try {
            final p = pending[i];
            if (p == null) return const SizedBox.shrink();
            final person = Person.fromJson(p);
            return _PersonCard(
              person: person,
              isPending: true,
              onActivate: () => _confirmActivation(person),
            );
          } catch (_) {
            return const ListTile(title: Text('Data Error'));
          }
        },
      ),
    );
  }

  // ── Activate ───────────────────────────────────────────────────────
  void _confirmActivation(Person person) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Confirm Activation'),
        content: Text('Activate ${person.nameEn}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final prov =
                  Provider.of<NotificationProvider>(context, listen: false);
              Navigator.pop(ctx);
              final ok = await prov.activatePerson(person.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(ok
                          ? 'Activated successfully!'
                          : 'Activation failed')),
                );
                if (ok) _fetchAllPersons();
              }
            },
            child: const Text('Activate'),
          ),
        ],
      ),
    );
  }

  // ── Person details dialog ──────────────────────────────────────────
  void _showPersonDetails(BuildContext context, Person person) {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.92,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(24),
                color: cs.primary,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: cs.onPrimary.withValues(alpha: 0.2),
                      child: Text(
                        person.nameEn.isNotEmpty
                            ? person.nameEn[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                            color: cs.onPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(person.nameEn,
                              style: TextStyle(
                                  color: cs.onPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700)),
                          Text(person.logo,
                              style: TextStyle(
                                  color: cs.onPrimary.withValues(alpha: 0.7),
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Details
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      _DetailRow(
                          icon: Icons.language_rounded,
                          label: 'Kurdish Name',
                          value: person.naw),
                      _DetailRow(
                          icon: Icons.phone_iphone_rounded,
                          label: 'Mobile',
                          value: person.mobil),
                      _DetailRow(
                          icon: Icons.public_rounded,
                          label: 'Country',
                          value: person.country ?? 'N/A'),
                      _DetailRow(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: person.email ?? 'N/A'),
                      _DetailRow(
                          icon: Icons.qr_code_rounded,
                          label: 'P-Code',
                          value: person.pCode ?? 'N/A'),
                      _DetailRow(
                          icon: Icons.location_on_outlined,
                          label: 'Address',
                          value: person.address ?? 'N/A'),
                      _DetailRow(
                        icon: Icons.info_outline,
                        label: 'Status',
                        value: person.isActive == 1 ? 'Active' : 'Inactive',
                        valueColor:
                            person.isActive == 1 ? Colors.green : cs.error,
                      ),
                      if (person.notes != null && person.notes!.isNotEmpty)
                        _DetailRow(
                            icon: Icons.notes_rounded,
                            label: 'Notes',
                            value: person.notes!),
                    ],
                  ),
                ),
              ),

              // Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100)),
                        ),
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showPersonFormDialog(context, person: person);
                        },
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Edit'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100)),
                        ),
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

  // ── Print dialog ───────────────────────────────────────────────────
  void _showPrintDialog(BuildContext context, Person person) {
    int? selectedAddressId;
    final destinationController = TextEditingController(text: person.country);
    final otherLogoController = TextEditingController();
    Map<String, List<Map<String, dynamic>>> groupedAddresses = {};
    bool isLoadingAddresses = true;
    Uint8List? pdfBytes;
    bool isGeneratingPdf = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheet) {
          if (isLoadingAddresses && groupedAddresses.isEmpty) {
            _apiService.getAddressDropdownData().then((res) {
              if (res.data['success']) {
                setSheet(() {
                  final groups = res.data['groups'] as Map<String, dynamic>;
                  groupedAddresses = groups.map((k, v) =>
                      MapEntry(k, List<Map<String, dynamic>>.from(v as List)));
                  isLoadingAddresses = false;
                });
              }
            }).catchError((_) => setSheet(() => isLoadingAddresses = false));
          }

          final theme = Theme.of(context);
          final cs = theme.colorScheme;

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                // Handle
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                  child: Row(
                    children: [
                      Icon(Icons.print_rounded, color: cs.primary, size: 22),
                      const SizedBox(width: 12),
                      Text('Print Shipping Form',
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    children: [
                      // Shipping type section
                      _SectionHeader(
                          label: 'Shipping Type',
                          icon: Icons.local_shipping_outlined),
                      const SizedBox(height: 12),

                      if (isLoadingAddresses)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (groupedAddresses.isEmpty)
                        const _EmptyState(
                            icon: Icons.inventory_2_outlined,
                            message: 'No addresses found')
                      else
                        ...groupedAddresses.entries.map((entry) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: cs.outlineVariant),
                            ),
                            child: Theme(
                              data: theme.copyWith(
                                  dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 4),
                                childrenPadding:
                                    const EdgeInsets.only(bottom: 8),
                                leading: Icon(
                                  entry.key.contains('LS')
                                      ? Icons.business_rounded
                                      : entry.key.contains('ZMC')
                                          ? Icons.flight_rounded
                                          : Icons.location_on_rounded,
                                  color: cs.primary,
                                ),
                                title: Text(entry.key,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14)),
                                children: entry.value.map((addr) {
                                  final addrId = addr['id'] is int
                                      ? addr['id']
                                      : int.tryParse(addr['id'].toString());
                                  final isSelected =
                                      selectedAddressId == addrId;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 3),
                                    child: InkWell(
                                      onTap: () => setSheet(() {
                                        selectedAddressId = addrId;
                                        pdfBytes = null;
                                      }),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? cs.primaryContainer
                                              : cs.surfaceContainerLow,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: isSelected
                                              ? Border.all(
                                                  color: cs.primary, width: 1.5)
                                              : null,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(addr['text'] ?? '',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                    color: isSelected
                                                        ? cs.onPrimaryContainer
                                                        : cs.onSurface,
                                                  )),
                                            ),
                                            if (isSelected)
                                              Icon(Icons.check_circle_rounded,
                                                  color: cs.primary, size: 20),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          );
                        }),

                      const SizedBox(height: 24),
                      _SectionHeader(
                          label: 'Destination', icon: Icons.place_outlined),
                      const SizedBox(height: 12),
                      TextField(
                        controller: destinationController,
                        decoration: _inputDeco(
                          hint: 'Leave empty to use customer country',
                          icon: Icons.flag_outlined,
                        ),
                      ),

                      const SizedBox(height: 20),
                      _SectionHeader(
                          label: 'Other Customer Logo',
                          icon: Icons.image_outlined),
                      const SizedBox(height: 12),
                      TextField(
                        controller: otherLogoController,
                        decoration: _inputDeco(
                          hint: 'Enter other logo code (optional)',
                          icon: Icons.code_rounded,
                        ),
                      ),

                      if (pdfBytes != null) ...[
                        const SizedBox(height: 24),
                        _SectionHeader(
                            label: 'Preview',
                            icon: Icons.picture_as_pdf_outlined),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 240,
                            child: PdfPreview(
                              build: (_) => pdfBytes!,
                              useActions: false,
                              canChangeOrientation: false,
                              canChangePageFormat: false,
                              canDebug: false,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Share actions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _ShareBtn(
                                icon: Icons.chat,
                                label: 'WhatsApp',
                                color: const Color(0xFF25D366),
                                onTap: () => _sharePdf(pdfBytes!, 'whatsapp')),
                            _ShareBtn(
                                icon: Icons.chat_bubble,
                                label: 'WeChat',
                                color: const Color(0xFF09B83E),
                                onTap: () => _sharePdf(pdfBytes!, 'wechat')),
                            _ShareBtn(
                                icon: Icons.print_rounded,
                                label: 'Print',
                                color: Colors.orange,
                                onTap: () => _printPdf(pdfBytes!)),
                            _ShareBtn(
                                icon: Icons.picture_as_pdf_rounded,
                                label: 'Share PDF',
                                color: Colors.redAccent,
                                onTap: () => _sharePdf(pdfBytes!, 'pdf')),
                          ],
                        ),
                      ],

                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                // Footer buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100)),
                          ),
                          child: const Text('Close'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: selectedAddressId == null ||
                                  isGeneratingPdf
                              ? null
                              : () async {
                                  setSheet(() => isGeneratingPdf = true);
                                  await Future.delayed(
                                      const Duration(milliseconds: 100));
                                  try {
                                    final addrRes = await _apiService
                                        .getAddressDetails(selectedAddressId!);
                                    final designRes = await _apiService
                                        .getAddressDesignSettings(
                                            selectedAddressId!);
                                    if (addrRes.data['success']) {
                                      final bytes = await ShippingFormPdfHelper
                                          .generatePdf(
                                        person: person,
                                        addressData: addrRes.data['address'],
                                        designSettings:
                                            designRes.data['settings'] ?? {},
                                        destination: destinationController.text,
                                        otherLogo: otherLogoController.text,
                                      );
                                      if (context.mounted)
                                        setSheet(() {
                                          pdfBytes = bytes;
                                          isGeneratingPdf = false;
                                        });
                                    } else {
                                      if (context.mounted)
                                        setSheet(() => isGeneratingPdf = false);
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      setSheet(() => isGeneratingPdf = false);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Failed to generate PDF: $e')),
                                      );
                                    }
                                  }
                                },
                          icon: isGeneratingPdf
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.visibility_rounded, size: 18),
                          label:
                              Text(isGeneratingPdf ? 'Generating…' : 'Preview'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _sharePdf(Uint8List bytes, String platform) async {
    final tempDir = await getTemporaryDirectory();
    final file = await File('${tempDir.path}/shipping_form.pdf').create();
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Shipping Address Form');
  }

  Future<void> _printPdf(Uint8List bytes) async {
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  // ── Person form dialog ─────────────────────────────────────────────
  void _showPersonFormDialog(BuildContext context, {Person? person}) {
    final nawCtrl = TextEditingController(text: person?.naw);
    final nameEnCtrl = TextEditingController(text: person?.nameEn);
    final logoCtrl = TextEditingController(text: person?.logo);
    final mobileCtrl = TextEditingController(
        text: person?.mobil.replaceAll(RegExp(r'^\+\d+'), ''));
    final countryCtrl = TextEditingController(text: person?.country ?? 'Iraq');
    final pCodeCtrl = TextEditingController(text: person?.pCode);
    final passwordCtrl = TextEditingController();
    final emailCtrl = TextEditingController(text: person?.email);
    final addressCtrl = TextEditingController(text: person?.address);
    final notesCtrl = TextEditingController(text: person?.notes);
    int isActive = person?.isActive ?? 1;
    String selectedCode = '+964';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setSheet) {
          final theme = Theme.of(context);
          final cs = theme.colorScheme;

          return DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.97,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                // Handle
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                  child: Row(
                    children: [
                      Icon(
                          person == null
                              ? Icons.person_add_rounded
                              : Icons.edit_note_rounded,
                          color: cs.primary),
                      const SizedBox(width: 12),
                      Text(
                        person == null ? 'Add New Customer' : 'Edit Customer',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded)),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    children: [
                      _FormField(
                          label: 'Kurdish Name *',
                          child: TextField(
                              controller: nawCtrl,
                              decoration: _inputDeco(hint: 'ناوی کوردی...'))),
                      _FormField(
                          label: 'English Name *',
                          child: TextField(
                              controller: nameEnCtrl,
                              decoration: _inputDeco(hint: 'English name...'))),
                      _FormField(
                          label: 'Logo ID *',
                          child: TextField(
                              controller: logoCtrl,
                              decoration: _inputDeco(hint: 'Unique ID...'))),

                      // Mobile with country code
                      _FormField(
                        label: 'Mobile *',
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outline
                                    .withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(12),
                            color: cs.surfaceContainerLow,
                          ),
                          child: Row(
                            children: [
                              CountryCodePicker(
                                onChanged: (c) => setSheet(
                                    () => selectedCode = c.dialCode ?? '+964'),
                                initialSelection: 'IQ',
                                favorite: const ['+964', 'IQ'],
                                showCountryOnly: false,
                                alignLeft: false,
                                padding: EdgeInsets.zero,
                                textStyle: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              Container(
                                  width: 1,
                                  height: 24,
                                  color: cs.outlineVariant),
                              Expanded(
                                child: TextField(
                                  controller: mobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    hintText: 'XXX XXX XXXX',
                                    border: InputBorder.none,
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      _FormField(
                          label: 'Country *',
                          child: TextField(
                              controller: countryCtrl,
                              decoration: _inputDeco(hint: 'Iraq'))),
                      _FormField(
                          label: 'Address *',
                          child: TextField(
                              controller: addressCtrl,
                              decoration:
                                  _inputDeco(hint: 'City, District...'))),
                      _FormField(
                          label: 'P-Code',
                          child: TextField(
                              controller: pCodeCtrl,
                              decoration: _inputDeco(hint: 'Optional...'))),
                      if (person == null)
                        _FormField(
                            label: 'Password',
                            child: TextField(
                                controller: passwordCtrl,
                                obscureText: true,
                                decoration: _inputDeco(
                                    hint: 'Auto-generate if empty'))),
                      _FormField(
                          label: 'Email',
                          child: TextField(
                              controller: emailCtrl,
                              decoration:
                                  _inputDeco(hint: 'email@example.com'))),
                      _FormField(
                          label: 'Notes',
                          child: TextField(
                              controller: notesCtrl,
                              maxLines: 2,
                              decoration: _inputDeco(hint: 'Any notes...'))),
                      _FormField(
                        label: 'Status',
                        child: DropdownButtonHideUnderline(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: cs.outline.withValues(alpha: 0.5)),
                              borderRadius: BorderRadius.circular(12),
                              color: cs.surfaceContainerLow,
                            ),
                            child: DropdownButton<int>(
                              value: isActive,
                              isExpanded: true,
                              items: const [
                                DropdownMenuItem(
                                    value: 1, child: Text('Active')),
                                DropdownMenuItem(
                                    value: 0, child: Text('Inactive')),
                              ],
                              onChanged: (v) => setSheet(() => isActive = v!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100)),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if ([
                                    nawCtrl,
                                    nameEnCtrl,
                                    logoCtrl,
                                    mobileCtrl,
                                    addressCtrl
                                  ].any((c) => c.text.trim().isEmpty)) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Please fill all required fields (*)')),
                                    );
                                    return;
                                  }
                                  setSheet(() => isSaving = true);
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  final nav = Navigator.of(context);
                                  try {
                                    final fullMobile =
                                        selectedCode + mobileCtrl.text.trim();
                                    final response = person == null
                                        ? await _apiService.addPerson(
                                            naw: nawCtrl.text,
                                            nameEn: nameEnCtrl.text,
                                            logo: logoCtrl.text,
                                            mobil: fullMobile,
                                            country: countryCtrl.text,
                                            pCode: pCodeCtrl.text,
                                            password: passwordCtrl.text,
                                            email: emailCtrl.text,
                                            address: addressCtrl.text,
                                            notes: notesCtrl.text,
                                            isActive: isActive,
                                          )
                                        : await _apiService.updatePerson(
                                            id: person.id,
                                            naw: nawCtrl.text,
                                            nameEn: nameEnCtrl.text,
                                            logo: logoCtrl.text,
                                            mobil: fullMobile,
                                            country: countryCtrl.text,
                                            pCode: pCodeCtrl.text,
                                            email: emailCtrl.text,
                                            address: addressCtrl.text,
                                            notes: notesCtrl.text,
                                            isActive: isActive,
                                          );

                                    if (response.data['success'] == true) {
                                      if (context.mounted) nav.pop();
                                      _fetchAllPersons();
                                      messenger.showSnackBar(SnackBar(
                                        content: Text(person == null
                                            ? 'Saved successfully!'
                                            : 'Updated successfully!'),
                                        backgroundColor: Colors.green,
                                      ));
                                    } else {
                                      messenger.showSnackBar(SnackBar(
                                        content: Text(
                                            response.data['message'] ??
                                                'Error'),
                                        backgroundColor:
                                            Theme.of(context).colorScheme.error,
                                      ));
                                    }
                                  } catch (_) {
                                    messenger.showSnackBar(const SnackBar(
                                        content: Text('Operation failed')));
                                  } finally {
                                    if (context.mounted)
                                      setSheet(() => isSaving = false);
                                  }
                                },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100)),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5, color: Colors.white))
                              : Text(
                                  person == null
                                      ? 'Save Customer'
                                      : 'Update Customer',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDeco({required String hint, IconData? icon}) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
          color: cs.onSurfaceVariant.withValues(alpha: 0.6), fontSize: 13),
      filled: true,
      fillColor: cs.surfaceContainerLow,
      prefixIcon: icon != null
          ? Icon(icon, color: cs.onSurfaceVariant, size: 20)
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.5))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.4))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.primary, width: 2)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Person card widget
// ═══════════════════════════════════════════════════════════════════

class _PersonCard extends StatelessWidget {
  final Person person;
  final bool isPending;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onView;
  final VoidCallback? onPrint;
  final VoidCallback? onActivate;

  const _PersonCard({
    required this.person,
    required this.isPending,
    this.onEdit,
    this.onDelete,
    this.onView,
    this.onPrint,
    this.onActivate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cs.outlineVariant),
      ),
      color: cs.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            // ── Card Header ────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: cs.primaryContainer,
                    child: Text(
                      person.nameEn.isNotEmpty
                          ? person.nameEn[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(person.nameEn,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(person.naw,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          person.logo,
                          style: TextStyle(
                            color: cs.onSecondaryContainer,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!isPending)
                        IconButton(
                          icon: Icon(Icons.delete_outline_rounded,
                              color: cs.error, size: 20),
                          onPressed: onDelete,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints:
                              const BoxConstraints(minWidth: 36, minHeight: 36),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: cs.outlineVariant),

            // ── Info Row ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MiniInfo(
                            icon: Icons.phone_iphone_rounded,
                            text: person.mobil),
                        const SizedBox(height: 6),
                        _MiniInfo(
                            icon: Icons.location_on_outlined,
                            text: person.address ?? 'No address'),
                      ],
                    ),
                  ),
                  if (person.country != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.public_rounded,
                              size: 14, color: cs.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text(person.country!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              )),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ── Actions ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(color: cs.surfaceContainerLow),
              child: isPending
                  ? FilledButton.icon(
                      onPressed: onActivate,
                      icon: const Icon(Icons.verified_user_rounded, size: 18),
                      label: const Text('Activate Account',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100)),
                        backgroundColor: Colors.green,
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                            child: _ActionBtn(
                                icon: Icons.edit_note_rounded,
                                label: 'Edit',
                                color: cs.primary,
                                onTap: onEdit!)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _ActionBtn(
                                icon: Icons.print_rounded,
                                label: 'Print',
                                color: Colors.orange,
                                onTap: onPrint!)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _ActionBtn(
                                icon: Icons.visibility_rounded,
                                label: 'View',
                                color: Colors.teal,
                                onTap: onView!)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Small reusable widgets
// ═══════════════════════════════════════════════════════════════════

class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MiniInfo({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 14, color: cs.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text('$count',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onError,
              fontSize: 10,
              fontWeight: FontWeight.bold)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? subtitle;
  const _EmptyState({required this.icon, required this.message, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: cs.outlineVariant),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: cs.onSurfaceVariant)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SectionHeader({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: cs.primary),
        const SizedBox(width: 8),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _DetailRow(
      {required this.icon,
      required this.label,
      required this.value,
      this.valueColor});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500, color: valueColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final Widget child;
  const _FormField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _ShareBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ShareBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }
}
