import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/pet_management/presentation/screens/home_screen.dart';
import 'features/reminder/presentation/screens/reminder_screen.dart';
import 'features/statistics/presentation/screens/statistics_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/reminder/presentation/providers/reminder_provider.dart';

/// Notifier theo dõi tab hiện tại
class CurrentTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int tab) => state = tab;
}

final currentTabProvider =
    NotifierProvider<CurrentTabNotifier, int>(CurrentTabNotifier.new);

/// MainScreen — wrapper chứa NavigationBar (Material 3)
class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  static const _screens = [
    DashboardScreen(),
    HomeScreen(),
    ReminderScreen(),
    StatisticsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(currentTabProvider);
    final remindersAsync = ref.watch(reminderControllerProvider);
    final upcomingCount = remindersAsync.value?.where((r) => 
      !r.isDone && 
      r.dateTime.isAfter(DateTime.now()) && 
      r.dateTime.isBefore(DateTime.now().add(const Duration(days: 7)))
    ).length ?? 0;

    return Scaffold(
      body: IndexedStack(
        index: currentTab,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentTab,
        onDestinationSelected: (index) {
          ref.read(currentTabProvider.notifier).setTab(index);
        },
        destinations: [
          const NavigationDestination(
            selectedIcon: Icon(Icons.home_rounded),
            icon: Icon(Icons.home_outlined),
            label: 'Tổng quan',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.pets_rounded),
            icon: Icon(Icons.pets_rounded),
            label: 'Thú cưng',
          ),
          NavigationDestination(
            selectedIcon: Badge.count(
              count: upcomingCount,
              isLabelVisible: upcomingCount > 0,
              child: const Icon(Icons.notifications_rounded),
            ),
            icon: Badge.count(
              count: upcomingCount,
              isLabelVisible: upcomingCount > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            label: 'Nhắc nhở',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.bar_chart_rounded),
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Thống kê',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.person_rounded),
            icon: Icon(Icons.person_outline_rounded),
            label: 'Hồ sơ',
          ),
        ],
      ),
    );
  }
}
