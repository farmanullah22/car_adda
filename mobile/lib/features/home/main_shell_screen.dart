import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/responsive_layout.dart';
import '../management/driver_expenses_screen.dart';
import '../management/driver_trips_screen.dart';
import '../management/manager_dashboard_screen.dart';
import '../management/manager_fleet_screen.dart';
import '../management/manager_hisab_screen.dart';
import '../management/manager_staff_screen.dart';
import '../management/monshi_bookings_screen.dart';
import '../management/monshi_queue_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class _ShellTab {
  final Widget page;
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _ShellTab({
    required this.page,
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  List<_ShellTab> _tabsForRole(String role, dynamic s) {
    if (role == 'driver') {
      return [
        _ShellTab(
          page: const DriverTripsScreen(),
          icon: Icons.directions_bus_outlined,
          activeIcon: Icons.directions_bus_rounded,
          label: s.navMyTrips,
        ),
        _ShellTab(
          page: const DriverExpensesScreen(),
          icon: Icons.local_gas_station_outlined,
          activeIcon: Icons.local_gas_station_rounded,
          label: s.navExpenses,
        ),
        _ShellTab(
          page: const ProfileScreen(),
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: s.navProfile,
        ),
      ];
    }

    if (role == 'monshi') {
      return [
        _ShellTab(
          page: const MonshiQueueScreen(),
          icon: Icons.format_list_numbered_rounded,
          activeIcon: Icons.format_list_numbered_rtl_rounded,
          label: s.navQueue,
        ),
        _ShellTab(
          page: const HomeScreen(),
          icon: Icons.confirmation_number_outlined,
          activeIcon: Icons.confirmation_number_rounded,
          label: s.navCounter,
        ),
        _ShellTab(
          page: const MonshiBookingsScreen(),
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long_rounded,
          label: s.navBookings,
        ),
        _ShellTab(
          page: const ProfileScreen(),
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: s.navProfile,
        ),
      ];
    }

    // Manager / Admin default
    return [
      _ShellTab(
        page: const ManagerDashboardScreen(),
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: s.navDashboard,
      ),
      _ShellTab(
        page: const ManagerFleetScreen(),
        icon: Icons.directions_bus_outlined,
        activeIcon: Icons.directions_bus_rounded,
        label: s.navFleet,
      ),
      _ShellTab(
        page: const ManagerStaffScreen(),
        icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
        label: s.navStaff,
      ),
      _ShellTab(
        page: const ManagerHisabScreen(),
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        label: s.navHisab,
      ),
      _ShellTab(
        page: const ProfileScreen(),
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: s.navProfile,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final s = ref.watch(stringsProvider);
    final role = user?.role ?? 'monshi';
    final tabs = _tabsForRole(role, s);
    final safeIndex = _currentIndex >= tabs.length ? 0 : _currentIndex;
    final useRail = ResponsiveBreakpoints.useSideRail(context);

    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: IndexedStack(
        key: ValueKey('$role-$safeIndex'),
        index: safeIndex,
        children: tabs.map((t) => RepaintBoundary(child: t.page)).toList(),
      ),
    );

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex,
              onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
              extended: MediaQuery.sizeOf(context).width >= 1150,
              indicatorColor: AppColors.royalBlue.withValues(alpha: 0.14),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: AppColors.navyHeroGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.directions_bus_filled_rounded,
                        color: AppColors.goldenAccent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.appName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      s.roleLabel(role),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        color: AppColors.royalBlue,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: tabs
                  .map(
                    (t) => NavigationRailDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.activeIcon, color: AppColors.royalBlue),
                      label: Text(t.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      body: content,
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        indicatorColor: AppColors.royalBlue.withValues(alpha: 0.14),
        destinations: tabs
            .map(
              (t) => NavigationDestination(
                icon: Icon(t.icon),
                selectedIcon: Icon(t.activeIcon, color: AppColors.royalBlue),
                label: t.label,
              ),
            )
            .toList(),
      ),
    );
  }
}
