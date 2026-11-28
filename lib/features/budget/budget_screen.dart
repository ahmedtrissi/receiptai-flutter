import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';

// ── Models ────────────────────────────────────────────────────────────────

class BudgetCategory {
  final int id;
  final String name;
  final String slug;
  final String icon;
  final String color;
  double budget;
  double spent;

  BudgetCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
    required this.color,
    this.budget = 0,
    this.spent = 0,
  });

  double get percentage => budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0;
  double get remaining  => (budget - spent).clamp(0, double.infinity);
  bool   get isOver     => spent > budget && budget > 0;
  bool   get isWarning  => percentage >= 0.8 && !isOver;
}

// ── Screen ────────────────────────────────────────────────────────────────

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  bool _loading = true;
  String? _error;

  double _globalBudget = 0;
  double _globalSpent  = 0;
  List<BudgetCategory> _categories = [];

  // Category color map
  static const Map<String, Color> _catColors = {
    'alimentation': Color(0xFF4CAF50),
    'transport':    Color(0xFF2196F3),
    'sante':        Color(0xFFE91E63),
    'loisirs':      Color(0xFF9C27B0),
    'education':    Color(0xFFFF9800),
    'autre':        Color(0xFF607D8B),
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Load categories + budgets + dashboard spending in parallel
      final results = await Future.wait([
        ApiService.get(ApiConstants.categories),
        ApiService.get(ApiConstants.budgets),
        ApiService.get(ApiConstants.dashboard),
      ]);

      final cats     = (results[0].data['categories'] as List);
      final budgets  = (results[1].data['budgets']    as List? ?? []);
      final dash     = results[2].data;

      // Build budget map from API
      final budgetMap = <int, double>{};
      double globalBudget = 0;
      for (final b in budgets) {
        if (b['category_id'] == null) {
          globalBudget = double.parse(b['amount'].toString());
        } else {
          budgetMap[b['category_id'] as int] =
              double.parse(b['amount'].toString());
        }
      }

      // Build spending map from dashboard
      final spendingMap = <String, double>{};
      double globalSpent = 0;
      final byCategory = dash['by_category'] as List? ?? [];
      for (final item in byCategory) {
        spendingMap[item['slug'] as String] =
            double.parse(item['total'].toString());
        globalSpent += double.parse(item['total'].toString());
      }

      final categories = cats.map((c) {
        return BudgetCategory(
          id:     c['id'] as int,
          name:   c['name'] as String,
          slug:   c['slug'] as String,
          icon:   c['icon'] as String,
          color:  c['color'] as String,
          budget: budgetMap[c['id'] as int] ?? 0,
          spent:  spendingMap[c['slug'] as String] ?? 0,
        );
      }).toList();

      setState(() {
        _categories    = categories;
        _globalBudget  = globalBudget;
        _globalSpent   = globalSpent;
        _loading       = false;
      });
    } on DioException catch (e) {
      try {
        dynamic data = e.response?.data;
        if (data is String) data = jsonDecode(data);
        setState(() {
          _error   = data?['message']?.toString() ?? 'Erreur de chargement.';
          _loading = false;
        });
      } catch (_) {
        setState(() { _error = 'Erreur de chargement.'; _loading = false; });
      }
    }
  }

  Future<void> _saveBudget({
    required double amount,
    int? categoryId,
  }) async {
    try {
      await ApiService.post(ApiConstants.budgets, data: {
        'amount':      amount,
        'category_id': categoryId,
        'month':       DateTime.now().toIso8601String().substring(0, 7) + '-01',
      });
      await _loadData();
    } on DioException catch (e) {
      try {
        dynamic data = e.response?.data;
        if (data is String) data = jsonDecode(data);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(data?['message']?.toString() ?? 'Erreur.'),
            backgroundColor: AppColors.danger,
          ));
        }
      } catch (_) {}
    }
  }

  void _showBudgetEditor({BudgetCategory? category}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BudgetEditorSheet(
        category:      category,
        currentBudget: category != null ? category.budget : _globalBudget,
        onSave: (amount) => _saveBudget(
          amount:     amount,
          categoryId: category?.id,
        ),
      ),
    );
  }

  Color _progressColor(double pct) {
    if (pct >= 1.0) return AppColors.danger;
    if (pct >= 0.8) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 48),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final globalPct = _globalBudget > 0
        ? (_globalSpent / _globalBudget).clamp(0.0, 1.0) : 0.0;
    final globalColor = _progressColor(globalPct.toDouble());

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              decoration: const BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Mon Budget',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      // Month chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _monthLabel(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Global budget ring
                  _GlobalBudgetRing(
                    spent:  _globalSpent,
                    budget: _globalBudget,
                    color:  globalColor,
                    onEdit: () => _showBudgetEditor(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Status banner
            if (_globalBudget > 0) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _statusBanner(globalPct.toDouble()),
              ),
              const SizedBox(height: 16),
            ],

            // ── Category budgets
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Par catégorie',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text('${_categories.where((c) => c.budget > 0).length}/${_categories.length} définis',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            ..._categories.map((cat) => _CategoryBudgetCard(
              category:   cat,
              catColor:   _catColors[cat.slug] ?? AppColors.textSecondary,
              onEdit:     () => _showBudgetEditor(category: cat),
              progressColor: _progressColor(cat.percentage),
            )),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _statusBanner(double pct) {
    if (pct >= 1.0) {
      return _banner(
        icon: Icons.warning_rounded,
        text: 'Budget dépassé ! Vous avez dépensé ${(_globalSpent - _globalBudget).toStringAsFixed(2)} MAD de plus.',
        color: AppColors.danger,
        bg:   AppColors.danger.withOpacity(0.1),
        border: AppColors.danger.withOpacity(0.3),
      );
    }
    if (pct >= 0.8) {
      return _banner(
        icon: Icons.info_outline,
        text: 'Attention — vous avez consommé ${(pct * 100).toInt()}% de votre budget mensuel.',
        color: AppColors.warning,
        bg:   AppColors.warning.withOpacity(0.1),
        border: AppColors.warning.withOpacity(0.3),
      );
    }
    return _banner(
      icon: Icons.check_circle_outline,
      text: 'Vous êtes dans les limites. Il vous reste ${(_globalBudget - _globalSpent).toStringAsFixed(2)} MAD.',
      color: AppColors.success,
      bg:   AppColors.success.withOpacity(0.1),
      border: AppColors.success.withOpacity(0.3),
    );
  }

  Widget _banner({
    required IconData icon,
    required String text,
    required Color color,
    required Color bg,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text,
          style: TextStyle(color: color, fontSize: 13,
              fontWeight: FontWeight.w500))),
      ]),
    );
  }

  String _monthLabel() {
    const months = [
      '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    final now = DateTime.now();
    return '${months[now.month]} ${now.year}';
  }
}

// ── Global Budget Ring ─────────────────────────────────────────────────────

class _GlobalBudgetRing extends StatelessWidget {
  final double spent;
  final double budget;
  final Color color;
  final VoidCallback onEdit;

  const _GlobalBudgetRing({
    required this.spent,
    required this.budget,
    required this.color,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final pct = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        // Ring
        SizedBox(
          width: 120, height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: pct.toDouble(),
                strokeWidth: 12,
                backgroundColor: Colors.white.withOpacity(0.15),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${(pct * 100).toInt()}%',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text('utilisé',
                    style: TextStyle(
                        color: Colors.white60, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),

        // Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Budget global',
                style: TextStyle(color: Colors.white60, fontSize: 13)),
              const SizedBox(height: 4),
              Text(budget > 0
                ? '${spent.toStringAsFixed(2)} / ${budget.toStringAsFixed(2)} MAD'
                : 'Non défini',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(budget > 0
                ? 'Restant : ${(budget - spent).clamp(0, double.infinity).toStringAsFixed(2)} MAD'
                : 'Définissez un budget mensuel',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6), fontSize: 12),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.edit,
                          color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(budget > 0 ? 'Modifier' : 'Définir',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12,
                            fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Category Budget Card ───────────────────────────────────────────────────

class _CategoryBudgetCard extends StatelessWidget {
  final BudgetCategory category;
  final Color catColor;
  final Color progressColor;
  final VoidCallback onEdit;

  const _CategoryBudgetCard({
    required this.category,
    required this.catColor,
    required this.progressColor,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: category.isOver
              ? AppColors.danger.withOpacity(0.4)
              : category.isWarning
                  ? AppColors.warning.withOpacity(0.4)
                  : AppColors.border,
          width: (category.isOver || category.isWarning) ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Category icon
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: catColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(category.icon,
                      style: const TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(width: 12),

              // Name + amounts
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.name,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.budget > 0
                        ? '${category.spent.toStringAsFixed(2)} / ${category.budget.toStringAsFixed(2)} MAD'
                        : 'Dépensé : ${category.spent.toStringAsFixed(2)} MAD',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),

              // Edit button
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined,
                    color: AppColors.textSecondary, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: 'Modifier le budget',
              ),
            ],
          ),

          if (category.budget > 0) ...[
            const SizedBox(height: 12),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: category.percentage,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 6),

            // Labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  category.isOver
                    ? '🔴 Dépassé de ${(category.spent - category.budget).toStringAsFixed(2)} MAD'
                    : category.isWarning
                        ? '⚠️ ${(category.percentage * 100).toInt()}% utilisé'
                        : '✅ ${(category.percentage * 100).toInt()}% utilisé',
                  style: TextStyle(
                    fontSize: 11,
                    color: progressColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Reste : ${category.remaining.toStringAsFixed(2)} MAD',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onEdit,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: catColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: catColor.withOpacity(0.2),
                      style: BorderStyle.solid),
                ),
                child: Text('+ Définir un budget',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: catColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Budget Editor Sheet ────────────────────────────────────────────────────

class _BudgetEditorSheet extends StatefulWidget {
  final BudgetCategory? category;
  final double currentBudget;
  final Future<void> Function(double amount) onSave;

  const _BudgetEditorSheet({
    this.category,
    required this.currentBudget,
    required this.onSave,
  });

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  late TextEditingController _ctrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.currentBudget > 0
          ? widget.currentBudget.toStringAsFixed(2) : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_ctrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Entrez un montant valide supérieur à 0.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await widget.onSave(amount);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      setState(() {
        _error = 'Erreur lors de la sauvegarde.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGlobal = widget.category == null;
    final title = isGlobal
        ? 'Budget mensuel global'
        : 'Budget — ${widget.category!.name}';
    final icon = isGlobal ? '💰' : widget.category!.icon;

    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            )),
            const SizedBox(height: 20),

            // Title
            Row(children: [
              Text(icon, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Text(title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ]),
            const SizedBox(height: 6),
            const Text(
              'Ce budget s\'applique au mois en cours uniquement.',
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Error
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!,
                  style: const TextStyle(
                      color: AppColors.danger, fontSize: 13)),
              ),
              const SizedBox(height: 12),
            ],

            // Amount input
            TextFormField(
              controller: _ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                labelText: 'Montant (MAD)',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                suffixText: 'MAD',
                hintText: '0.00',
              ),
            ),
            const SizedBox(height: 12),

            // Quick amounts
            Wrap(
              spacing: 8,
              children: [200, 500, 1000, 1500, 2000, 3000].map((v) =>
                ActionChip(
                  label: Text('$v MAD'),
                  onPressed: () => setState(() =>
                      _ctrl.text = v.toDouble().toStringAsFixed(2)),
                  backgroundColor: AppColors.primary.withOpacity(0.08),
                  labelStyle: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w500),
                  side: const BorderSide(color: AppColors.border),
                ),
              ).toList(),
            ),
            const SizedBox(height: 24),

            // Save button
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Enregistrer le budget'),
            ),
          ],
        ),
      ),
    );
  }
}