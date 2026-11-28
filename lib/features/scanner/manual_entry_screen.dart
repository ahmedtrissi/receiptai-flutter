import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/models/category.dart';
import '../../core/services/api_service.dart';

class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _storeCtrl   = TextEditingController();
  final _amountCtrl  = TextEditingController();
  final _noteCtrl    = TextEditingController();

  DateTime _selectedDate     = DateTime.now();
  CategoryModel? _selectedCategory;
  List<CategoryModel> _categories = [];
  bool _saving  = false;
  bool _loading = true;
  String? _error;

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
    _loadCategories();
  }

  @override
  void dispose() {
    _storeCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService.get(ApiConstants.categories);
      final list = (response.data['categories'] as List)
          .map((e) => CategoryModel.fromJson(e))
          .toList();
      setState(() {
        _categories = list;
        if (list.isNotEmpty) _selectedCategory = list.first;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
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
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(
        _amountCtrl.text.trim().replaceAll(',', '.'));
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
        'source':       'manual',
        'note':         _noteCtrl.text.trim().isEmpty
            ? null : _noteCtrl.text.trim(),
      });

      if (!mounted) return;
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Saisie manuelle'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Enregistrer',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Header card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.edit_note_rounded,
                            color: AppColors.primary, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Saisissez les informations de votre dépense manuellement.',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                height: 1.4),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 24),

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

                    // ── Store name
                    TextFormField(
                      controller: _storeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Enseigne / Magasin (optionnel)',
                        prefixIcon: Icon(Icons.store_outlined),
                        hintText: 'Ex: Marché Inezgane',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Amount
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Montant total (MAD)',
                        prefixIcon: Icon(Icons.payments_outlined),
                        suffixText: 'MAD',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Le montant est requis';
                        }
                        final parsed = double.tryParse(
                            v.trim().replaceAll(',', '.'));
                        if (parsed == null || parsed <= 0) {
                          return 'Montant invalide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // ── Date
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date de la dépense',
                          prefixIcon:
                              Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(
                          '${_selectedDate.day.toString().padLeft(2, '0')}/'
                          '${_selectedDate.month.toString().padLeft(2, '0')}/'
                          '${_selectedDate.year}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Category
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
                        final isSelected =
                            _selectedCategory?.id == cat.id;
                        final style = _catStyles[cat.slug] ??
                            {'icon': '📦',
                              'color': AppColors.textSecondary};
                        final color = style['color'] as Color;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedCategory = cat),
                          child: AnimatedContainer(
                            duration:
                                const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? color.withOpacity(0.15)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? color : AppColors.border,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(style['icon'] as String,
                                    style: const TextStyle(
                                        fontSize: 16)),
                                const SizedBox(width: 6),
                                Text(cat.name,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? color
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // ── Note
                    TextFormField(
                      controller: _noteCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Note (optionnel)',
                        prefixIcon: Icon(Icons.notes_outlined),
                        hintText:
                            'Ex: Achat au marché sans reçu...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // ── Save button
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

                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Annuler',
                            style: TextStyle(
                                color: AppColors.textSecondary)),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}