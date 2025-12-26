import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:community_charts_flutter/community_charts_flutter.dart'
    as charts;
import '../../providers/dashboard_provider.dart';
import '../../providers/chat_message_provider.dart';
import '../../providers/navigation_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todaySummaryAsync = ref.watch(todaySummaryProvider);
    final recentActivitiesAsync = ref.watch(recentActivitiesProvider);
    final dailyChartDataAsync = ref.watch(dailyChartDataProvider);
    final upcomingRemindersAsync = ref.watch(upcomingRemindersProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(todaySummaryProvider);
        ref.invalidate(recentActivitiesProvider);
        ref.invalidate(dailyChartDataProvider);
        ref.invalidate(upcomingRemindersProvider);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Header
            _buildWelcomeHeader(context),
            const SizedBox(height: 24),

            // Today's Summary Cards
            _buildSectionTitle(context, "Today's Summary"),
            const SizedBox(height: 12),
            todaySummaryAsync.when(
              data: (summary) => _buildTodaySummaryCards(context, summary),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Text('Error: $error'),
            ),
            const SizedBox(height: 24),

            // Weekly Trend Chart
            _buildSectionTitle(context, 'Weekly Trend'),
            const SizedBox(height: 12),
            dailyChartDataAsync.when(
              data: (chartData) => _buildWeeklyChart(context, chartData),
              loading: () => const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text('Error: $error'),
            ),
            const SizedBox(height: 24),

            // Activity Type Cards
            _buildSectionTitle(context, 'Activities'),
            const SizedBox(height: 12),
            todaySummaryAsync.when(
              data: (summary) => _buildActivityCards(context, summary),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),

            // Recent Activities
            _buildSectionTitle(context, 'Recent Activities'),
            const SizedBox(height: 12),
            recentActivitiesAsync.when(
              data: (activities) => activities.isEmpty
                  ? _buildEmptyState(context, 'No activities yet')
                  : _buildRecentActivitiesList(context, activities),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Text('Error: $error'),
            ),
            const SizedBox(height: 24),

            // Upcoming Reminders
            _buildSectionTitle(context, 'Upcoming Reminders'),
            const SizedBox(height: 12),
            upcomingRemindersAsync.when(
              data: (reminders) => reminders.isEmpty
                  ? _buildEmptyState(context, 'No upcoming reminders')
                  : _buildUpcomingRemindersList(context, reminders),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Text('Error: $error'),
            ),
            const SizedBox(height: 24),

            // Quick Actions
            _buildSectionTitle(context, 'Quick Actions'),
            const SizedBox(height: 12),
            _buildQuickActions(context, ref),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome Back!',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          DateFormat('EEEE, MMMM d').format(DateTime.now()),
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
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

  Widget _buildTodaySummaryCards(
    BuildContext context,
    Map<String, dynamic> summary,
  ) {
    final nutrition = summary['nutrition'] as Map<String, dynamic>? ?? {};
    final workout = summary['workout'] as Map<String, dynamic>? ?? {};
    final study = summary['study'] as Map<String, dynamic>? ?? {};
    final habits = summary['habits'] as Map<String, dynamic>? ?? {};

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                icon: Icons.restaurant,
                title: 'Calories',
                value: '${(nutrition['calories'] as num?)?.toInt() ?? 0}',
                subtitle: 'kcal',
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                icon: Icons.fitness_center,
                title: 'Workout',
                value: '${(workout['duration'] as num?)?.toInt() ?? 0}',
                subtitle: 'min',
                color: Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                icon: Icons.school,
                title: 'Study',
                value: '${(study['hours'] as num?)?.toStringAsFixed(1) ?? '0'}',
                subtitle: 'hours',
                color: Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                icon: Icons.check_circle,
                title: 'Habits',
                value: '${(habits['completed'] as num?)?.toInt() ?? 0}',
                subtitle: '/${(habits['total'] as num?)?.toInt() ?? 0}',
                color: Colors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart(
    BuildContext context,
    List<Map<String, dynamic>> chartData,
  ) {
    if (chartData.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('No data to display')),
      );
    }

    final series = [
      charts.Series<Map<String, dynamic>, int>(
        id: 'Calories',
        colorFn: (_, __) => charts.MaterialPalette.red.shadeDefault,
        domainFn: (data, index) => index ?? 0,
        measureFn: (data, _) => data['calories'] as double,
        data: chartData,
        labelAccessorFn: (data, _) {
          final date = data['dateObj'] as DateTime;
          return DateFormat('MMM d').format(date);
        },
      ),
      charts.Series<Map<String, dynamic>, int>(
        id: 'Study Hours',
        colorFn: (_, __) => charts.MaterialPalette.purple.shadeDefault,
        domainFn: (data, index) => index ?? 0,
        measureFn: (data, _) => (data['studyHours'] as double) * 100,
        data: chartData,
        labelAccessorFn: (data, _) {
          final date = data['dateObj'] as DateTime;
          return DateFormat('MMM d').format(date);
        },
      ),
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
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
                zeroBound: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityCards(
    BuildContext context,
    Map<String, dynamic> summary,
  ) {
    final nutrition = summary['nutrition'] as Map<String, dynamic>? ?? {};
    final workout = summary['workout'] as Map<String, dynamic>? ?? {};
    final study = summary['study'] as Map<String, dynamic>? ?? {};
    final habits = summary['habits'] as Map<String, dynamic>? ?? {};

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildActivityCard(
                context,
                icon: Icons.restaurant,
                title: 'Nutrition',
                value: '${(nutrition['count'] as num?)?.toInt() ?? 0} meals',
                subtitle:
                    '${(nutrition['calories'] as num?)?.toInt() ?? 0} kcal',
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActivityCard(
                context,
                icon: Icons.fitness_center,
                title: 'Workout',
                value: '${(workout['duration'] as num?)?.toInt() ?? 0} minutes',
                subtitle:
                    '${(workout['caloriesBurned'] as num?)?.toInt() ?? 0} kcal',
                color: Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActivityCard(
                context,
                icon: Icons.school,
                title: 'Study',
                value:
                    '${(study['hours'] as num?)?.toStringAsFixed(1) ?? '0'} hours',
                subtitle: '${(study['count'] as num?)?.toInt() ?? 0} sessions',
                color: Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActivityCard(
                context,
                icon: Icons.check_circle,
                title: 'Habits',
                value: '${((habits['completionRate'] as num?)?.toInt() ?? 0)}%',
                subtitle:
                    '${(habits['completed'] as num?)?.toInt() ?? 0}/${(habits['total'] as num?)?.toInt() ?? 0}',
                color: Colors.green,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActivityCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitiesList(
    BuildContext context,
    List<Map<String, dynamic>> activities,
  ) {
    return Card(
      elevation: 2,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: activities.length > 5 ? 5 : activities.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final activity = activities[index];
          return _buildActivityListItem(context, activity);
        },
      ),
    );
  }

  Widget _buildActivityListItem(
    BuildContext context,
    Map<String, dynamic> activity,
  ) {
    final type = (activity['type'] as String? ?? '').toLowerCase();
    final data = activity['data'] as Map<String, dynamic>? ?? {};
    final timestamp = activity['timestamp'] as Timestamp?;

    IconData icon;
    String title;
    String subtitle;
    Color color;

    switch (type) {
      case 'nutrition':
        icon = Icons.restaurant;
        title = data['food'] as String? ?? 'Food';
        subtitle = '${data['calories'] as num? ?? 0} kcal';
        color = Colors.orange;
        break;
      case 'workout':
        icon = Icons.fitness_center;
        title = data['exercise'] as String? ?? 'Exercise';
        subtitle = '${data['duration'] as num? ?? 0} min';
        color = Colors.blue;
        break;
      case 'study':
        icon = Icons.school;
        title = data['subject'] as String? ?? 'Study';
        subtitle = '${data['duration'] as num? ?? 0} hours';
        color = Colors.purple;
        break;
      case 'habits':
        icon = Icons.check_circle;
        title = data['habitName'] as String? ?? 'Habit';
        subtitle = data['completed'] == true ? 'Completed' : 'Not completed';
        color = Colors.green;
        break;
      default:
        icon = Icons.circle;
        title = 'Activity';
        subtitle = '';
        color = Colors.grey;
    }

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.1),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: timestamp != null
          ? Text(
              _formatTime(timestamp.toDate()),
              style: Theme.of(context).textTheme.bodySmall,
            )
          : null,
    );
  }

  Widget _buildUpcomingRemindersList(
    BuildContext context,
    List<Map<String, dynamic>> reminders,
  ) {
    return Card(
      elevation: 2,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: reminders.length > 3 ? 3 : reminders.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final reminder = reminders[index];
          return _buildReminderListItem(context, reminder);
        },
      ),
    );
  }

  Widget _buildReminderListItem(
    BuildContext context,
    Map<String, dynamic> reminder,
  ) {
    final title = reminder['title'] as String? ?? 'Reminder';
    final body = reminder['body'] as String? ?? '';
    final scheduledDateTime = reminder['scheduledDateTime'] as Timestamp?;

    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: Colors.blue,
        child: Icon(Icons.notifications, color: Colors.white, size: 20),
      ),
      title: Text(title),
      subtitle: body.isNotEmpty ? Text(body) : null,
      trailing: scheduledDateTime != null
          ? Text(
              _formatDateTime(scheduledDateTime.toDate()),
              style: Theme.of(context).textTheme.bodySmall,
            )
          : null,
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: _buildQuickActionButton(
            context,
            icon: Icons.restaurant,
            label: 'Log Meal',
            color: Colors.orange,
            onTap: () => _openChatWithMessage(context, ref, 'I ate '),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildQuickActionButton(
            context,
            icon: Icons.fitness_center,
            label: 'Log Workout',
            color: Colors.blue,
            onTap: () => _openChatWithMessage(context, ref, 'I worked out '),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildQuickActionButton(
            context,
            icon: Icons.school,
            label: 'Study',
            color: Colors.purple,
            onTap: () => _openChatWithMessage(context, ref, 'I studied '),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildQuickActionButton(
            context,
            icon: Icons.chat,
            label: 'Chat',
            color: Colors.green,
            onTap: () => _navigateToChat(context, ref),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.inbox, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(dateTime);
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays == 0) {
      return 'Today at ${DateFormat('h:mm a').format(dateTime)}';
    } else if (difference.inDays == 1) {
      return 'Tomorrow at ${DateFormat('h:mm a').format(dateTime)}';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE at h:mm a').format(dateTime);
    } else {
      return DateFormat('MMM d at h:mm a').format(dateTime);
    }
  }

  void _openChatWithMessage(
    BuildContext context,
    WidgetRef ref,
    String message,
  ) {
    // Set the message in the provider
    ref.read(chatMessageProvider.notifier).setMessage(message);

    // Navigate to chat tab (index 2) using navigation provider
    ref.read(navigationIndexProvider.notifier).setIndex(2);
  }

  void _navigateToChat(BuildContext context, WidgetRef ref) {
    // Clear any previous message and navigate to chat
    ref.read(chatMessageProvider.notifier).setMessage(null);

    // Navigate to chat tab (index 2) using navigation provider
    ref.read(navigationIndexProvider.notifier).setIndex(2);
  }
}
