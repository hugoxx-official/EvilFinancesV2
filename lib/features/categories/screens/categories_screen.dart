import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/category.dart';
import '../../../data/repositories/investment_repository.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(context).openDrawer()),
          title: const Text('Categorías'),
          actions: [
            IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddCategory(context, ref)),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Gastos'), Tab(text: 'Ingresos')]),
        ),
        body: categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.neonCyan)),
          error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.neonRed))),
          data: (categories) {
            final expenses = categories.where((c) => c.type == 'expense').toList();
            final incomes = categories.where((c) => c.type == 'income').toList();
            return TabBarView(children: [
              _buildCategoryList(context, ref, expenses),
              _buildCategoryList(context, ref, incomes),
            ]);
          },
        ),
      ),
    );
  }

  Widget _buildCategoryList(BuildContext context, WidgetRef ref, List<Category> categories) {
    if (categories.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.category_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: AppSizes.md),
          Text('Sin categorías', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted)),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final catColor = ColorMapper.getColor(cat.color, fallback: AppColors.neonCyan);
        final catIcon = IconMapper.getIcon(cat.icon);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: NeonCard(
            glowColor: catColor,
            onTap: () => _showEditCategory(context, ref, cat),
            padding: const EdgeInsets.all(AppSizes.md),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: catColor.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(catIcon, color: catColor, size: 22),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(cat.name, style: Theme.of(context).textTheme.titleSmall),
                  if (cat.keywords.isNotEmpty)
                    Text(cat.keywords.join(', '), style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ]),
              ),
              if (cat.hasInvestmentLink)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.neonPurple.withOpacity(0.12), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: const [
                      Icon(Icons.trending_up_rounded, color: AppColors.neonPurple, size: 11),
                      SizedBox(width: 3),
                      Text('Portfolio', style: TextStyle(color: AppColors.neonPurple, fontSize: 10, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              if (cat.isSystem)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: catColor.withOpacity(0.1), borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                  child: Text('Sistema', style: TextStyle(color: catColor, fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              const SizedBox(width: AppSizes.sm),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
            ]),
          ),
        );
      },
    );
  }

  void _showAddCategory(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final keywordsController = TextEditingController();
    String selectedType = 'expense';
    Color selectedColor = AppColors.neonCyan;
    IconData selectedIcon = Icons.category_rounded;

    final availableIcons = [
      Icons.restaurant_rounded, Icons.directions_car_rounded, Icons.home_rounded,
      Icons.electrical_services_rounded, Icons.favorite_rounded, Icons.sports_esports_rounded,
      Icons.shopping_bag_rounded, Icons.school_rounded, Icons.subscriptions_rounded,
      Icons.work_rounded, Icons.laptop_rounded, Icons.trending_up_rounded,
      Icons.payments_rounded, Icons.savings_rounded, Icons.flight_rounded,
      Icons.pets_rounded, Icons.child_care_rounded, Icons.fitness_center_rounded,
      Icons.coffee_rounded, Icons.local_gas_station_rounded,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: AppSizes.xl),
              Text('Nueva categoría', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSizes.xl),

              // Type selector
              Row(children: [
                _typeChip('Gasto', 'expense', selectedType, AppColors.neonPink, () => setModalState(() => selectedType = 'expense')),
                const SizedBox(width: 8),
                _typeChip('Ingreso', 'income', selectedType, AppColors.neonGreen, () => setModalState(() => selectedType = 'income')),
              ]),
              const SizedBox(height: AppSizes.lg),

              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.label_rounded))),
              const SizedBox(height: AppSizes.lg),

              Text('Icono', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: availableIcons.map((icon) => GestureDetector(
                  onTap: () => setModalState(() => selectedIcon = icon),
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: selectedIcon == icon ? selectedColor.withOpacity(0.2) : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: selectedIcon == icon ? selectedColor : AppColors.borderSubtle, width: selectedIcon == icon ? 2 : 1),
                    ),
                    child: Icon(icon, color: selectedIcon == icon ? selectedColor : AppColors.textMuted, size: 20),
                  ),
                )).toList(),
              ),
              const SizedBox(height: AppSizes.lg),

              Text('Color', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: AppColors.categoryColors.map((c) => GestureDetector(
                  onTap: () => setModalState(() => selectedColor = c),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: selectedColor == c ? Colors.white : Colors.white24, width: selectedColor == c ? 3 : 1),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: AppSizes.lg),

              TextField(controller: keywordsController, decoration: const InputDecoration(labelText: 'Palabras clave (separadas por coma)', prefixIcon: Icon(Icons.key_rounded))),
              const SizedBox(height: AppSizes.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty) return;
                    final keywords = keywordsController.text.isEmpty
                        ? <String>[]
                        : keywordsController.text.split(',').map((k) => k.trim().toLowerCase()).where((k) => k.isNotEmpty).toList();
                    final newCat = Category(
                      id: const Uuid().v4(),
                      name: nameController.text.trim(),
                      type: selectedType,
                      icon: IconMapper.getIconName(selectedIcon),
                      color: ColorMapper.toHex(selectedColor),
                      keywords: keywords,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(categoryRepositoryProvider).insertCategory(newCat);
                    ref.invalidate(categoriesProvider);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Crear categoría'),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String label, String value, String selected, Color color, VoidCallback onTap) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AppColors.borderSubtle),
        ),
        child: Text(label, style: TextStyle(color: isSelected ? color : AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 13)),
      ),
    );
  }

  void _showEditCategory(BuildContext context, WidgetRef ref, Category cat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: AppSizes.xl),
            ListTile(
              leading: Icon(Icons.edit_rounded, color: AppColors.neonCyan),
              title: const Text('Editar categoría'),
              onTap: () {
                Navigator.pop(context);
                _showEditForm(context, ref, cat);
              },
            ),
            ListTile(
              leading: Icon(Icons.trending_up_rounded, color: AppColors.neonPurple),
              title: Text(cat.hasInvestmentLink ? 'Cambiar/quitar vínculo portfolio' : 'Vincular a inversión'),
              subtitle: cat.hasInvestmentLink
                  ? const Text('Activo vinculado — movimientos se registran en portfolio', style: TextStyle(fontSize: 11))
                  : const Text('Los movimientos de esta categoría se añadirán al portfolio', style: TextStyle(fontSize: 11)),
              onTap: () {
                Navigator.pop(context);
                _showInvestmentLinkSheet(context, ref, cat);
              },
            ),
            ListTile(
              leading: Icon(Icons.copy_rounded, color: AppColors.neonPurple),
              title: const Text('Duplicar'),
              onTap: () async {
                final dup = Category(
                  id: const Uuid().v4(),
                  name: '${cat.name} (copia)',
                  type: cat.type,
                  icon: cat.icon,
                  color: cat.color,
                  keywords: List.from(cat.keywords),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                );
                await ref.read(categoryRepositoryProvider).insertCategory(dup);
                ref.invalidate(categoriesProvider);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(cat.isActive ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.neonOrange),
              title: Text(cat.isActive ? 'Desactivar' : 'Activar'),
              onTap: () async {
                final updated = cat.copyWith(isActive: !cat.isActive);
                await ref.read(categoryRepositoryProvider).updateCategory(updated);
                ref.invalidate(categoriesProvider);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (!cat.isSystem) ListTile(
              leading: Icon(Icons.delete_rounded, color: AppColors.neonRed),
              title: Text('Eliminar', style: TextStyle(color: AppColors.neonRed)),
              onTap: () async {
                await ref.read(categoryRepositoryProvider).deleteCategory(cat.id);
                ref.invalidate(categoriesProvider);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ]),
        );
      },
    );
  }

  void _showInvestmentLinkSheet(BuildContext context, WidgetRef ref, Category cat) {
    final investmentsAsync = ref.read(investmentsProvider);
    final investments = investmentsAsync.valueOrNull ?? [];
    final nameController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: AppSizes.xl),
              Row(children: [
                const Icon(Icons.trending_up_rounded, color: AppColors.neonPurple, size: 22),
                const SizedBox(width: 10),
                Text('Vincular a Inversión', style: Theme.of(ctx).textTheme.headlineSmall),
              ]),
              const SizedBox(height: 8),
              Text(
                'Al categorizar un movimiento como "${cat.name}", se añadirá automáticamente una operación en el portfolio.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSizes.xl),

              // Existing investments
              if (investments.isNotEmpty) ...[
                Text('Seleccionar inversión existente', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: AppSizes.sm),
                ...investments.map((inv) {
                  final isLinked = cat.investmentLinkId == inv.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.sm),
                    child: GestureDetector(
                      onTap: () async {
                        final updated = cat.copyWith(investmentLinkId: isLinked ? null : inv.id);
                        await ref.read(categoryRepositoryProvider).updateCategory(updated);
                        ref.invalidate(categoriesProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: isLinked ? AppColors.neonPurple.withOpacity(0.12) : AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                          border: Border.all(color: isLinked ? AppColors.neonPurple : AppColors.borderSubtle),
                        ),
                        child: Row(children: [
                          Icon(Icons.trending_up_rounded, color: isLinked ? AppColors.neonPurple : AppColors.textMuted, size: 18),
                          const SizedBox(width: AppSizes.sm),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(inv.name, style: TextStyle(color: isLinked ? AppColors.neonPurple : AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                            Text('${inv.type} · ${inv.currentValue.toStringAsFixed(0)} €', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                          ])),
                          if (isLinked) const Icon(Icons.check_circle_rounded, color: AppColors.neonPurple, size: 18),
                        ]),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppSizes.lg),
                const Divider(color: AppColors.borderSubtle),
                const SizedBox(height: AppSizes.lg),
              ],

              // Create new investment
              Text('Crear nueva inversión', style: Theme.of(ctx).textTheme.labelMedium),
              const SizedBox(height: AppSizes.sm),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del activo (ej: Vanguard S&P500)',
                  prefixIcon: Icon(Icons.add_chart_rounded),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.trending_up_rounded, size: 18),
                  label: const Text('Crear y vincular'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.neonPurple),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    final now = DateTime.now();
                    final newId = 'inv_cat_${cat.id}';
                    final newInv = Investment(
                      id: newId,
                      name: name,
                      type: 'fund',
                      createdAt: now,
                      updatedAt: now,
                    );
                    await ref.read(investmentRepositoryProvider).insertInvestment(newInv);
                    final updated = cat.copyWith(investmentLinkId: newId);
                    await ref.read(categoryRepositoryProvider).updateCategory(updated);
                    ref.invalidate(categoriesProvider);
                    ref.invalidate(investmentsProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                        content: Text('Inversión "$name" creada y vinculada a "${cat.name}"'),
                        backgroundColor: AppColors.neonPurple,
                      ));
                    }
                  },
                ),
              ),

              // Remove link (if currently linked)
              if (cat.hasInvestmentLink) ...[
                const SizedBox(height: AppSizes.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.link_off_rounded, size: 18),
                    label: const Text('Quitar vínculo'),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.neonRed),
                    onPressed: () async {
                      final updated = cat.copyWith(investmentLinkId: null);
                      await ref.read(categoryRepositoryProvider).updateCategory(updated);
                      ref.invalidate(categoriesProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
              ],
              const SizedBox(height: AppSizes.lg),
            ]),
          ),
        ),
      ),
    );
  }

  void _showEditForm(BuildContext context, WidgetRef ref, Category cat) {
    final nameController = TextEditingController(text: cat.name);
    final keywordsController = TextEditingController(text: cat.keywords.join(', '));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textMuted, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: AppSizes.xl),
            Text('Editar: ${cat.name}', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSizes.xl),
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.label_rounded))),
            const SizedBox(height: AppSizes.lg),
            TextField(controller: keywordsController, decoration: const InputDecoration(labelText: 'Palabras clave (separadas por coma)', prefixIcon: Icon(Icons.key_rounded))),
            const SizedBox(height: AppSizes.xxl),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameController.text.isEmpty) return;
                  final keywords = keywordsController.text.isEmpty
                      ? <String>[]
                      : keywordsController.text.split(',').map((k) => k.trim().toLowerCase()).where((k) => k.isNotEmpty).toList();
                  final updated = cat.copyWith(name: nameController.text.trim(), keywords: keywords);
                  await ref.read(categoryRepositoryProvider).updateCategory(updated);
                  ref.invalidate(categoriesProvider);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Guardar cambios'),
              ),
            ),
            const SizedBox(height: AppSizes.lg),
          ]),
        ),
      ),
    );
  }
}
