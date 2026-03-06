import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../system/services/api_service.dart';
import '../../shared/widgets/common_app_bar.dart';
import '../../system/utils/constants.dart';

class ManageSlidesView extends StatefulWidget {
  const ManageSlidesView({super.key});

  @override
  State<ManageSlidesView> createState() => _ManageSlidesViewState();
}

class _ManageSlidesViewState extends State<ManageSlidesView> {
  final ApiService _apiService = ApiService();
  List<dynamic> _slides = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSlides();
  }

  Future<void> _fetchSlides() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.getSlides();
      if (response.data['success']) {
        setState(() {
          _slides = response.data['data']['slides'];
        });
      }
    } catch (e) {
      _showError('Error fetching slides: $e');
    } finally {
      setState(() => _isLoading = false);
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

  Future<void> _deleteSlide(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this slide?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await _apiService.deleteSlide(id);
        if (res.data['success']) {
          _showSuccess('Slide deleted');
          _fetchSlides();
        }
      } catch (e) {
        _showError('Error: $e');
      }
    }
  }

  void _openSlideForm([dynamic slide]) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SlideFormDialog(
        slide: slide,
        onSaved: _fetchSlides,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: const CommonAppBar(
        title: 'Promotion Slides',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchSlides,
              child: _slides.isEmpty
                  ? _buildEmptyState(colorScheme, theme)
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _slides.length,
                      itemBuilder: (context, index) {
                        return _buildSlideCard(
                            _slides[index], colorScheme, theme);
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSlideForm(),
        icon: const Icon(Icons.add_photo_alternate),
        label: const Text('Add Slide'),
      ),
    );
  }

  Widget _buildSlideCard(
      dynamic slide, ColorScheme colorScheme, ThemeData theme) {
    bool isActive = (slide['is_active'].toString() == '1');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // تصویر
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Image.network(
                  slide['image_url'].toString().startsWith('http')
                      ? slide['image_url'].toString()
                      : '${AppConstants.baseUrl.substring(0, AppConstants.baseUrl.indexOf('/api/'))}/${slide['image_url']}',
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 180,
                    width: double.infinity,
                    color: colorScheme.surfaceContainerHighest,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image,
                          size: 48,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Image not found',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // باج ستاتوس
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isActive ? 'Active' : 'Inactive',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // زانیاری
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slide['title'] ?? 'No Title',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (slide['subtitle'] != null &&
                          slide['subtitle'].toString().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          slide['subtitle'],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // دوگمەکان
                IconButton.filledTonal(
                  onPressed: () => _openSlideForm(slide),
                  icon: const Icon(Icons.edit, size: 20),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () =>
                      _deleteSlide(int.parse(slide['id'].toString())),
                  icon: const Icon(Icons.delete_outline, size: 20),
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.red,
                    backgroundColor: Colors.red.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No promotional slides',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add slides to show in the app',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// دیالۆگی فۆرم
// =====================================================

class SlideFormDialog extends StatefulWidget {
  final dynamic slide;
  final VoidCallback onSaved;

  const SlideFormDialog({super.key, this.slide, required this.onSaved});

  @override
  State<SlideFormDialog> createState() => _SlideFormDialogState();
}

class _SlideFormDialogState extends State<SlideFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _subtitleController;
  late TextEditingController _linkController;
  late TextEditingController _orderController;
  bool _isActive = true;

  XFile? _imageFile;
  Uint8List? _webImageBytes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.slide?['title'] ?? '');
    _subtitleController =
        TextEditingController(text: widget.slide?['subtitle'] ?? '');
    _linkController =
        TextEditingController(text: widget.slide?['link_url'] ?? '');
    _orderController = TextEditingController(
      text: widget.slide?['display_order']?.toString() ?? '0',
    );
    _isActive = widget.slide?['is_active']?.toString() == '1';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _linkController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          setState(() {
            _webImageBytes = bytes;
            _imageFile = image;
          });
        } else {
          setState(() => _imageFile = image);
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.slide == null && _imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an image')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final api = ApiService();
      final data = <String, dynamic>{
        'title': _titleController.text,
        'subtitle': _subtitleController.text,
        'link_url': _linkController.text,
        'display_order': _orderController.text,
        'is_active': _isActive ? '1' : '0',
      };

      if (_imageFile != null) {
        if (kIsWeb) {
          data['image_bytes'] = _webImageBytes;
          data['image_name'] = _imageFile!.name;
        } else {
          data['local_image_path'] = _imageFile!.path;
        }
      }

      Response response;
      if (widget.slide != null) {
        data['id'] = widget.slide['id'];
        response = await api.updateSlide(data);
      } else {
        response = await api.addSlide(data);
      }

      if (response.data['success']) {
        widget.onSaved();
        if (mounted) Navigator.pop(context);
      } else {
        throw Exception(
          response.data['error'] ?? response.data['message'] ?? 'Unknown error',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool isEdit = widget.slide != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 700),
        child: Column(
          children: [
            // سەرپەڕە
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit Slide' : 'Add Slide',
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

            const Divider(height: 1),

            // ناوەڕۆک
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // پێشبینینی وێنە
                      Text(
                        'Image',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickImage,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 160,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: _buildPreview(colorScheme, theme),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // تایتڵ
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: 'Title *',
                          hintText: 'e.g. Special Offer',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),

                      const SizedBox(height: 16),

                      // وەسف
                      TextFormField(
                        controller: _subtitleController,
                        decoration: InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                        ),
                        maxLines: 2,
                      ),

                      const SizedBox(height: 16),

                      // لینک
                      TextFormField(
                        controller: _linkController,
                        decoration: InputDecoration(
                          labelText: 'Link URL',
                          hintText: 'https://...',
                          prefixIcon: const Icon(Icons.link),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ڕیز و چالاکی
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _orderController,
                              decoration: InputDecoration(
                                labelText: 'Order',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Switch(
                                value: _isActive,
                                onChanged: (v) => setState(() => _isActive = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const Divider(height: 1),

            // دوگمەکان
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
                      onPressed: _isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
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
    );
  }

  Widget _buildPreview(ColorScheme colorScheme, ThemeData theme) {
    // وێنەی هەڵبژێردراو لە وێب
    if (_webImageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(
          _webImageBytes!,
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (c, e, s) => _errorPlaceholder(colorScheme, theme),
        ),
      );
    }

    // وێنەی هەڵبژێردراو لە مۆبایل
    if (_imageFile != null && !kIsWeb) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.file(
          File(_imageFile!.path),
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (c, e, s) => _errorPlaceholder(colorScheme, theme),
        ),
      );
    }

    // وێنەی هەیە لە سێرڤەر
    if (widget.slide != null && widget.slide['image_url'] != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(
          widget.slide['image_url'].toString().startsWith('http')
              ? widget.slide['image_url'].toString()
              : '${AppConstants.baseUrl.substring(0, AppConstants.baseUrl.indexOf('/api/'))}/${widget.slide['image_url']}',
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (c, e, s) => _errorPlaceholder(colorScheme, theme),
        ),
      );
    }

    // بەتاڵ
    return _emptyPlaceholder(colorScheme, theme);
  }

  Widget _errorPlaceholder(ColorScheme colorScheme, ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.broken_image,
          size: 48,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 8),
        Text(
          'Image error',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Click to change',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _emptyPlaceholder(ColorScheme colorScheme, ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 48,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          'Click to choose image',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'PNG, JPG or JPEG',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
