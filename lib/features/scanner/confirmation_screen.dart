import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/models/receipt.dart';
import '../../core/models/category.dart';
import '../../core/services/api_service.dart';

class ConfirmationScreen extends StatefulWidget {
  final ReceiptModel extracted;
  final File imageFile;

  const ConfirmationScreen({
    super.key,
    required this.extracted,
    required this.imageFile,
  });

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  late TextEditingController _storeCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  late DateTime _selectedDate;
  CategoryModel? _selectedCategory;
  List<CategoryModel> _categories = [];
  bool _loading = false;
  bool _saving  = false;
  String? _error;

  // Category styles
  static const Map<String, Map<String, dynamic>> _catStyles = {
    'alimentation': {'icon': '🛒', 'color': Color(0xFF4CAF50)},
    'transport':    {'icon': '🚌', 'color': Color(0xFF2196F3)},
    'sante':        {'icon': '💊', 'color': Color(0xFFE91E63)},
    'loisirs':      {'icon': '🎮', 'color': Color(0xFF9C27B0)},
    'education':    {'icon': '📚', 'color': Color(0xFFFF9800)},
    'autre':        {'icon': '📦', 'color': Color(0xFF607D8B)},
  };

  @override
  void initState() {
    super.initState();
    _storeCtrl  = TextEditingController(
        text: widget.extracted.storeName ?? '');
    _amountCtrl = TextEditingController(
        text: widget.extracted.totalAmount.toStringAsFixed(2));
    _noteCtrl   = TextEditingController();
    _selectedDate = DateTime.tryParse(widget.extracted.receiptDate)
        ?? DateTime.now();
    _selectedCategory = widget.extracted.category;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService.get(ApiConstants.categories);
      final list = (response.data['categories'] as List)
          .map((e) => CategoryModel.fromJson(e))
          .toList();
      setState(() {
        _categories = list;
        // Pre-select matching category
        if (_selectedCategory != null) {
          _selectedCategory = list.firstWhere(
            (c) => c.id == _selectedCategory!.id,
            orElse: () => list.first,
          );
        } else if (list.isNotEmpty) {
          _selectedCategory = list.first;
        }
      });
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (_, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
              primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Montant invalide.');
      return;
    }

    setState(() { _saving = true; _error = null; });

    try {
      await ApiService.post(ApiConstants.receipts, data: {
        'store_name':   _storeCtrl.text.trim().isEmpty
            ? null : _storeCtrl.text.trim(),
        'total_amount': amount,
        'receipt_date': _selectedDate.toIso8601String().split('T').first,
        'category_id':  _selectedCategory?.id,
        'items':        widget.extracted.items,
        'photo_path':   widget.extracted.photoPath,
        'source':       widget.extracted.source,
        'note':         _noteCtrl.text.trim().isEmpty
            ? null : _noteCtrl.text.trim(),
      });

      if (!mounted) return;
      // Pop back to scanner and show success
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('Dépense enregistrée !'),
          ]),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 3),
        ),
      );
    } on DioException catch (e) {
      try {
        dynamic data = e.response?.data;
        if (data is String) data = jsonDecode(data);
        setState(() => _error = data?['message']?.toString()
            ?? 'Erreur lors de l\'enregistrement.');
      } catch (_) {
        setState(() => _error = 'Erreur lors de l\'enregistrement.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _storeCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Confirmer le ticket'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Enregistrer',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Receipt photo thumbnail
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    widget.imageFile,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                // Source badge
                Positioned(
                  top: 12, right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(children: [
                      Icon(Icons.auto_awesome,
                          color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Extrait par IA',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                // Mock badge
                if (widget.extracted.isMock)
                  Positioned(
                    top: 12, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('⚙️ Mode test',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),

            // ── Confidence bar
            if (widget.extracted.confidence != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Confiance IA :',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: widget.extracted.confidence,
                        backgroundColor: AppColors.border,
                        color: widget.extracted.confidence! >= 0.8
                            ? AppColors.success
                            : widget.extracted.confidence! >= 0.6
                                ? AppColors.warning : AppColors.danger,
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(widget.extracted.confidence! * 100).toInt()}%',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary),
                  ),
                ],
              ),
              if (widget.extracted.confidence! < 0.7) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.warning.withOpacity(0.3)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vérifiez les informations — ticket peu lisible',
                        style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 12),
                      ),
                    ),
                  ]),
                ),
              ],
            ],

            const SizedBox(height: 20),

            // ── Error banner
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.danger.withOpacity(0.3)),
                ),
                child: Text(_error!,
                    style: const TextStyle(
                        color: AppColors.danger, fontSize: 13)),
              ),
              const SizedBox(height: 16),
            ],

            // ── Form fields
            _sectionTitle('Informations extraites'),
            const SizedBox(height: 12),

            // Store name
            TextFormField(
              controller: _storeCtrl,
              decoration: const InputDecoration(
                labelText: 'Enseigne / Magasin',
                prefixIcon: Icon(Icons.store_outlined),
              ),
            ),
            const SizedBox(height: 16),

            // Amount
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
              decoration: const InputDecoration(
                labelText: 'Montant total (MAD)',
                prefixIcon: Icon(Icons.payments_outlined),
                suffixText: 'MAD',
              ),
            ),
            const SizedBox(height: 16),

            // Date
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(
                  '${_selectedDate.day.toString().padLeft(2, '0')}/'
                  '${_selectedDate.month.toString().padLeft(2, '0')}/'
                  '${_selectedDate.year}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Category
            const Text('Catégorie',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final isSelected = _selectedCategory?.id == cat.id;
                final style = _catStyles[cat.slug] ??
                    {'icon': '📦', 'color': AppColors.textSecondary};
                final color = style['color'] as Color;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? color.withOpacity(0.15)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? color : AppColors.border,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(style['icon'] as String,
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 6),
                        Text(cat.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected
                                ? color : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Note
            TextFormField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optionnel)',
                prefixIcon: Icon(Icons.notes_outlined),
                hintText: 'Ex: Courses de la semaine...',
              ),
            ),

            // Items detected
            if (widget.extracted.items != null &&
                widget.extracted.items!.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionTitle('Articles détectés'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: widget.extracted.items!
                      .asMap()
                      .entries
                      .map((entry) {
                    final item = entry.value as Map<String, dynamic>;
                    final isLast =
                        entry.key == widget.extracted.items!.length - 1;
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(item['name'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textPrimary),
                                ),
                              ),
                              Text(
                                '${(item['price'] as num).toStringAsFixed(2)} MAD',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isLast)
                          const Divider(height: 1,
                              color: AppColors.border),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],

            const SizedBox(height: 28),

            // Save button
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_circle_outline),
              label: const Text('Enregistrer la dépense'),
            ),
            const SizedBox(height: 12),

            // Cancel button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Annuler',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(text,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}