import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/execution_provider.dart';
import '../providers/sop_provider.dart';
import '../providers/category_provider.dart';
import '../utils/constants.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<ExecutionProvider>().loadExecutions(),
      context.read<SopProvider>().loadSops(),
      context.read<CategoryProvider>().loadCategories(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final executionProvider = context.watch<ExecutionProvider>();
    final sopProvider = context.watch<SopProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final executions = executionProvider.executions;
    final completedExecutions = executions
        .where((e) => e.status == ExecutionStatus.completed)
        .toList();

    // Calculate statistics
    final totalSops = sopProvider.sops.length;
    final totalExecutions = executions.length;
    final completedCount = completedExecutions.length;
    final completionRate = totalExecutions > 0
        ? (completedCount / totalExecutions * 100).toInt()
        : 0;

    // SOPs by category
    final Map<int, int> sopsByCategory = {};
    for (var sop in sopProvider.sops) {
      sopsByCategory[sop.categoryId] =
          (sopsByCategory[sop.categoryId] ?? 0) + 1;
    }

    // Executions in last 7 days
    final now = DateTime.now();
    final last7Days = List.generate(7, (index) {
      return now.subtract(Duration(days: 6 - index));
    });

    final executionsByDay = <DateTime, int>{};
    for (var day in last7Days) {
      executionsByDay[day] = completedExecutions.where((e) {
        return e.completedAt != null &&
            e.completedAt!.year == day.year &&
            e.completedAt!.month == day.month &&
            e.completedAt!.day == day.day;
      }).length;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          children: [
            // Summary Cards
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Total SOP',
                    value: totalSops.toString(),
                    icon: Icons.list_alt,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(
                  child: _StatCard(
                    title: 'Total Eksekusi',
                    value: totalExecutions.toString(),
                    icon: Icons.play_circle,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingM),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Selesai',
                    value: completedCount.toString(),
                    icon: Icons.check_circle,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(
                  child: _StatCard(
                    title: 'Completion Rate',
                    value: '$completionRate%',
                    icon: Icons.trending_up,
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingL),

            // Executions Chart (Last 7 Days)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Eksekusi 7 Hari Terakhir',
                      style: TextStyle(
                        fontSize: AppConstants.fontL,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY:
                              (executionsByDay.values.isEmpty
                                      ? 1
                                      : executionsByDay.values.reduce(
                                              (a, b) => a > b ? a : b,
                                            ) +
                                            2)
                                  .toDouble(),
                          barTouchData: BarTouchData(enabled: false),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  if (value.toInt() >= 0 &&
                                      value.toInt() < last7Days.length) {
                                    final day = last7Days[value.toInt()];
                                    return Text(
                                      '${day.day}/${day.month}',
                                      style: const TextStyle(fontSize: 10),
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    value.toInt().toString(),
                                    style: const TextStyle(fontSize: 10),
                                  );
                                },
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: const FlGridData(show: true),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(last7Days.length, (index) {
                            final day = last7Days[index];
                            final count = executionsByDay[day] ?? 0;
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: count.toDouble(),
                                  color: Colors.blue,
                                  width: 16,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingL),

            // SOPs by Category
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SOP per Kategori',
                      style: TextStyle(
                        fontSize: AppConstants.fontL,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    if (sopsByCategory.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppConstants.spacingL),
                          child: Text('Belum ada data'),
                        ),
                      )
                    else
                      ...sopsByCategory.entries.map((entry) {
                        final category = categoryProvider.getCategoryById(
                          entry.key,
                        );
                        if (category == null) return const SizedBox.shrink();

                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppConstants.spacingS,
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: Color(
                                  int.parse('0x${category.color}'),
                                ),
                                child: Icon(
                                  _getIconData(category.icon),
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: AppConstants.spacingM),
                              Expanded(child: Text(category.name)),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(
                                    int.parse('0x${category.color}'),
                                  ).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${entry.value} SOP',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(
                                      int.parse('0x${category.color}'),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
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
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingM),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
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
              title,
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
