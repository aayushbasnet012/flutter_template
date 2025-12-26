import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:community_charts_flutter/community_charts_flutter.dart'
    as charts;
import '../../providers/analytics_provider.dart';
import '../../services/analytics_service.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-select first storage type when types are loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final typesAsync = ref.read(storageTypesProvider);
      typesAsync.whenData((types) {
        final currentType = ref.read(selectedStorageTypeProvider);
        if (types.isNotEmpty && currentType == null) {
          ref
              .read(selectedStorageTypeProvider.notifier)
              .setType(types.first['name'] as String);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final storageTypesAsync = ref.watch(storageTypesProvider);
    final selectedType = ref.watch(selectedStorageTypeProvider);
    final selectedTimeframe = ref.watch(selectedTimeframeProvider);
    final analyticsDataAsync = ref.watch(analyticsDataProvider);
    final comparisonDataAsync = ref.watch(comparisonDataProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(storageTypesProvider);
        ref.invalidate(analyticsDataProvider);
        ref.invalidate(comparisonDataProvider);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(context),
            const SizedBox(height: 24),

            // Storage Type Dropdown
            _buildSectionTitle(context, 'Select Storage Type'),
            const SizedBox(height: 12),
            storageTypesAsync.when(
              data: (types) => types.isEmpty
                  ? _buildEmptyState(context, 'No storage types found')
                  : _buildStorageTypeDropdown(context, types, selectedType),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Text('Error: $error'),
            ),
            const SizedBox(height: 24),

            // Timeframe Selector
            if (selectedType != null) ...[
              _buildSectionTitle(context, 'Select Timeframe'),
              const SizedBox(height: 12),
              _buildTimeframeSelector(context, selectedTimeframe),
              const SizedBox(height: 24),
            ],

            // Analytics Data
            if (selectedType != null)
              analyticsDataAsync.when(
                data: (data) => comparisonDataAsync.when(
                  data: (comparison) =>
                      _buildAnalyticsContent(context, data, comparison),
                  loading: () => _buildAnalyticsContent(context, data, null),
                  error: (_, __) => _buildAnalyticsContent(context, data, null),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Text('Error: $error'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.analytics,
          size: 32,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Text(
          'Analytics',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          children: [
            Icon(
              Icons.inbox,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageTypeDropdown(
    BuildContext context,
    List<Map<String, dynamic>> types,
    String? selected,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<String>(
        value: selected,
        isExpanded: true,
        underline: const SizedBox(),
        hint: const Text('Select storage type'),
        items: types.map((type) {
          final name = type['name'] as String;
          return DropdownMenuItem<String>(
            value: name,
            child: Row(
              children: [
                Icon(
                  _getTypeIcon(name),
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (type['description'] != null)
                        Text(
                          type['description'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            ref.read(selectedStorageTypeProvider.notifier).setType(value);
          }
        },
      ),
    );
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'nutrition':
        return Icons.restaurant;
      case 'workout':
        return Icons.fitness_center;
      case 'study':
        return Icons.school;
      case 'habits':
        return Icons.check_circle;
      default:
        return Icons.category;
    }
  }

  Widget _buildTimeframeSelector(BuildContext context, TimeFrame selected) {
    final timeframes = [
      TimeFrame.last7Days,
      TimeFrame.last30Days,
      TimeFrame.last90Days,
      TimeFrame.thisMonth,
      TimeFrame.lastMonth,
      TimeFrame.thisYear,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: timeframes.map((timeframe) {
          final isSelected = timeframe == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(_getTimeframeLabel(timeframe)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  ref
                      .read(selectedTimeframeProvider.notifier)
                      .setTimeframe(timeframe);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getTimeframeLabel(TimeFrame timeframe) {
    switch (timeframe) {
      case TimeFrame.last7Days:
        return 'Last 7 Days';
      case TimeFrame.last30Days:
        return 'Last 30 Days';
      case TimeFrame.last90Days:
        return 'Last 90 Days';
      case TimeFrame.thisMonth:
        return 'This Month';
      case TimeFrame.lastMonth:
        return 'Last Month';
      case TimeFrame.thisYear:
        return 'This Year';
      case TimeFrame.custom:
        return 'Custom';
    }
  }

  Widget _buildAnalyticsContent(
    BuildContext context,
    Map<String, dynamic> data,
    Map<String, dynamic>? comparison,
  ) {
    final totalCount = data['totalCount'] as int;
    final totals = data['totals'] as Map<String, double>;
    final averages = data['averages'] as Map<String, double>;
    final numericFields = data['numericFields'] as List<String>;
    final dailyAggregates =
        data['dailyAggregates'] as Map<String, Map<String, double>>;
    final sortedDates = data['sortedDates'] as List<String>;

    if (totalCount == 0) {
      return _buildEmptyState(
        context,
        'No data available for selected timeframe',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary Cards
        _buildSectionTitle(context, 'Summary'),
        const SizedBox(height: 12),
        _buildSummaryCards(context, totalCount, totals, averages),
        const SizedBox(height: 24),

        // Comparison Section
        if (comparison != null) ...[
          _buildSectionTitle(context, 'Comparison'),
          const SizedBox(height: 12),
          _buildComparisonSection(context, comparison),
          const SizedBox(height: 24),
        ],

        // Charts for each numeric field
        if (numericFields.isNotEmpty) ...[
          _buildSectionTitle(context, 'Trends'),
          const SizedBox(height: 12),
          ...numericFields.map(
            (field) => Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _buildFieldChart(
                context,
                field,
                sortedDates,
                dailyAggregates,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    int totalCount,
    Map<String, double> totals,
    Map<String, double> averages,
  ) {
    final cards = <Widget>[
      _buildSummaryCard(
        context,
        'Total Entries',
        totalCount.toString(),
        Icons.list_alt,
        Colors.blue,
      ),
    ];

    totals.forEach((field, value) {
      cards.add(
        _buildSummaryCard(
          context,
          _formatFieldName(field),
          _formatNumber(value),
          _getFieldIcon(field),
          _getFieldColorForUI(field),
          subtitle: 'Avg: ${_formatNumber(averages[field] ?? 0)}',
        ),
      );
    });

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.3,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) => cards[index],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color, {
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 9,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComparisonSection(
    BuildContext context,
    Map<String, dynamic> comparison,
  ) {
    final fieldChanges = comparison['fieldChanges'] as Map<String, dynamic>;
    final countChange = comparison['countChange'] as double;
    final countAbsoluteChange = comparison['countAbsoluteChange'] as int;

    return Column(
      children: [
        // Count comparison
        _buildComparisonCard(
          context,
          'Total Entries',
          countAbsoluteChange.toDouble(),
          countChange,
        ),
        // Field comparisons
        ...fieldChanges.entries.map((entry) {
          final field = entry.key;
          final change = entry.value as Map<String, dynamic>;
          return _buildComparisonCard(
            context,
            _formatFieldName(field),
            change['absoluteChange'] as double,
            change['change'] as double,
            currentValue: change['current'] as double,
            previousValue: change['previous'] as double,
          );
        }),
      ],
    );
  }

  Widget _buildComparisonCard(
    BuildContext context,
    String title,
    double absoluteChange,
    double percentageChange, {
    double? currentValue,
    double? previousValue,
  }) {
    final isPositive = absoluteChange >= 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    Icon(
                      isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                      color: color,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${isPositive ? '+' : ''}${percentageChange.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (currentValue != null && previousValue != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Previous: ${_formatNumber(previousValue)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  Text(
                    'Current: ${_formatNumber(currentValue)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFieldChart(
    BuildContext context,
    String field,
    List<String> sortedDates,
    Map<String, Map<String, double>> dailyAggregates,
  ) {
    final chartData = sortedDates.map((date) {
      final value = dailyAggregates[date]?[field] ?? 0.0;
      return charts.Series<TimeSeriesData, String>(
        id: field,
        data: [TimeSeriesData(date, value)],
        domainFn: (TimeSeriesData data, _) => _formatDateForChart(data.date),
        measureFn: (TimeSeriesData data, _) => data.value,
        colorFn: (_, __) => _getFieldColor(field),
      );
    }).toList();

    if (chartData.isEmpty) {
      return const SizedBox.shrink();
    }

    // Combine all series into one
    final combinedData = sortedDates.map((date) {
      final value = dailyAggregates[date]?[field] ?? 0.0;
      return TimeSeriesData(date, value);
    }).toList();

    final series = [
      charts.Series<TimeSeriesData, int>(
        id: field,
        data: combinedData,
        domainFn: (TimeSeriesData data, _) => combinedData.indexOf(data),
        measureFn: (TimeSeriesData data, _) => data.value,
        colorFn: (_, __) => _getFieldColor(field),
        labelAccessorFn: (TimeSeriesData data, _) =>
            _formatDateForChart(data.date),
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getFieldIcon(field),
                  color: _getFieldColorForUI(field),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _formatFieldName(field),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: charts.LineChart(
                series,
                animate: true,
                defaultRenderer: charts.LineRendererConfig(
                  includeArea: true,
                  stacked: false,
                ),
                primaryMeasureAxis: const charts.NumericAxisSpec(
                  tickProviderSpec: charts.BasicNumericTickProviderSpec(
                    desiredMinTickCount: 5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatFieldName(String field) {
    // Convert camelCase or snake_case to Title Case
    return field
        .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(1)}')
        .replaceAll('_', ' ')
        .trim()
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : word[0].toUpperCase() + word.substring(1).toLowerCase(),
        )
        .join(' ');
  }

  String _formatNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    } else if (value == value.toInt()) {
      return value.toInt().toString();
    } else {
      return value.toStringAsFixed(1);
    }
  }

  String _formatDateForChart(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM d').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  IconData _getFieldIcon(String field) {
    final lower = field.toLowerCase();
    if (lower.contains('calorie')) return Icons.local_fire_department;
    if (lower.contains('protein')) return Icons.fitness_center;
    if (lower.contains('duration') || lower.contains('hour'))
      return Icons.timer;
    if (lower.contains('weight')) return Icons.monitor_weight;
    if (lower.contains('count') || lower.contains('quantity'))
      return Icons.numbers;
    return Icons.analytics;
  }

  charts.Color _getFieldColor(String field) {
    final lower = field.toLowerCase();
    if (lower.contains('calorie')) {
      return charts.Color(r: 244, g: 67, b: 54);
    }
    if (lower.contains('protein')) {
      return charts.Color(r: 33, g: 150, b: 243);
    }
    if (lower.contains('duration') || lower.contains('hour')) {
      return charts.Color(r: 76, g: 175, b: 80);
    }
    if (lower.contains('weight')) {
      return charts.Color(r: 156, g: 39, b: 176);
    }
    return charts.Color(r: 33, g: 150, b: 243);
  }

  Color _getFieldColorForUI(String field) {
    final lower = field.toLowerCase();
    if (lower.contains('calorie')) return Colors.red;
    if (lower.contains('protein')) return Colors.blue;
    if (lower.contains('duration') || lower.contains('hour'))
      return Colors.green;
    if (lower.contains('weight')) return Colors.purple;
    return Colors.blue;
  }
}

class TimeSeriesData {
  final String date;
  final double value;

  TimeSeriesData(this.date, this.value);
}
