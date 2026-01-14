import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/category_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/execution_provider.dart';
import '../utils/constants.dart';
import 'sop_detail_screen.dart';
import 'sop_form_screen.dart';
import 'history_screen.dart';
import 'statistics_screen.dart';
import 'settings_screen.dart';
import 'templates_screen.dart';
import 'reminders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<CategoryProvider>().loadCategories(),
      context.read<SopProvider>().loadSops(),
      context.read<ExecutionProvider>().loadExecutions(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final sopProvider = context.watch<SopProvider>();
    final executionProvider = context.watch<ExecutionProvider>();

    final todayExecutions = executionProvider.executions.where((e) {
      final today = DateTime.now();
      return e.startedAt.year == today.year &&
          e.startedAt.month == today.month &&
          e.startedAt.day == today.day &&
          e.status == ExecutionStatus.completed;
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOP Karyawan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.content_copy),
            tooltip: 'Template',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TemplatesScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications),
            tooltip: 'Pengingat',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RemindersScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatisticsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            // Statistics Cards
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingM),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.list_alt,
                      label: 'Total SOP',
                      value: sopProvider.sops.length.toString(),
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingM),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle,
                      label: 'Selesai Hari Ini',
                      value: todayExecutions.toString(),
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingM,
              ),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari SOP...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  sopProvider.setSearchQuery(value);
                },
              ),
            ),
            const SizedBox(height: AppConstants.spacingM),

            // Category Filter
            if (categoryProvider.categories.isNotEmpty)
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingM,
                  ),
                  children: [
                    _CategoryChip(
                      label: 'Semua',
                      isSelected: sopProvider.selectedCategoryId == null,
                      onTap: () => sopProvider.setSelectedCategory(null),
                    ),
                    ...categoryProvider.categories.map((category) {
                      return _CategoryChip(
                        label: category.name,
                        isSelected:
                            sopProvider.selectedCategoryId == category.id,
                        onTap: () =>
                            sopProvider.setSelectedCategory(category.id),
                        color: Color(int.parse('0x${category.color}')),
                      );
                    }),
                  ],
                ),
              ),
            const SizedBox(height: AppConstants.spacingM),

            // SOP List
            Expanded(
              child: sopProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : sopProvider.sops.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: AppConstants.spacingM),
                          Text(
                            'Belum ada SOP',
                            style: TextStyle(
                              fontSize: AppConstants.fontL,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingS),
                          Text(
                            'Tap tombol + untuk menambah SOP baru',
                            style: TextStyle(
                              fontSize: AppConstants.fontM,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingM,
                      ),
                      itemCount: sopProvider.sops.length,
                      itemBuilder: (context, index) {
                        final sop = sopProvider.sops[index];
                        final category = categoryProvider.getCategoryById(
                          sop.categoryId,
                        );

                        return Card(
                          margin: const EdgeInsets.only(
                            bottom: AppConstants.spacingM,
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: category != null
                                  ? Color(int.parse('0x${category.color}'))
                                  : Colors.grey,
                              child: Icon(
                                _getIconData(category?.icon ?? 'work'),
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              sop.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              sop.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SopDetailScreen(sop: sop),
                                ),
                              ).then((_) => _loadData());
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home_fab',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SopFormScreen()),
          ).then((_) => _loadData());
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'work':
        return Icons.work;
      case 'security':
        return Icons.security;
      case 'cleaning_services':
        return Icons.cleaning_services;
      case 'description':
        return Icons.description;
      default:
        return Icons.work;
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingM),
        child: Column(
          children: [
            Icon(icon, color: color, size: AppConstants.iconL),
            const SizedBox(height: AppConstants.spacingS),
            Text(
              value,
              style: TextStyle(
                fontSize: AppConstants.fontXXL,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: AppConstants.fontS,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppConstants.spacingS),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        backgroundColor: color?.withValues(alpha: 0.1),
        selectedColor: color ?? Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
