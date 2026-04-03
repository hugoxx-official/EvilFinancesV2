import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/neon_card.dart';
import '../../../core/providers/database_providers.dart';
import '../../../core/utils/icon_color_mapper.dart';
import '../../../data/models/category.dart';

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
