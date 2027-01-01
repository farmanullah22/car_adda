import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../management/driver_expenses_screen.dart';
import '../management/driver_trips_screen.dart';
import '../management/driver_vehicle_screen.dart';
import '../management/management_providers.dart';
import '../management/manager_dashboard_screen.dart';
import '../management/manager_fleet_screen.dart';
import '../management/manager_hisab_screen.dart';
import '../management/manager_staff_screen.dart';
import '../management/monshi_bookings_screen.dart';
import '../management/monshi_queue_screen.dart';
import '../management/staff_chat_screen.dart';
import '../profile/profile_screen.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _selectedIndex = 0;
  String? _lastRole;

  Widget _chatIcon(IconData icon, int unread) {
    return Badge(
      isLabelVisible: unread > 0,
      label: Text(unread > 99 ? '99+' : '$unread'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(realtimeSyncProvider);
    final role = ref.watch(authProvider).user?.role ?? 'monshi';
    final s = ref.watch(stringsProvider);
    final unreadChat = ref.watch(unreadChatCountProvider);

    if (_lastRole != role) {
      _lastRole = role;
      _selectedIndex = 0;
    }

    late final List<Widget> pages;
    late final List<NavigationDestination> destinations;

    if (role == 'manager' || role == 'admin' || role == 'super_admin') {
      pages = const [
        ManagerDashboardScreen(),
        ManagerFleetScreen(),
        ManagerStaffScreen(),
        ManagerHisabScreen(),
        StaffChatScreen(),
      ];
      destinations = [
        NavigationDestination(
          icon: const Icon(Icons.dashboard_outlined),
          selectedIcon: const Icon(Icons.dashboard_rounded),
          label: s.navDashboard,
        ),
        NavigationDestination(
          icon: const Icon(Icons.directions_bus_outlined),
          selectedIcon: const Icon(Icons.directions_bus_rounded),
          label: s.navFleet,
        ),
        NavigationDestination(
          icon: const Icon(Icons.groups_outlined),
          selectedIcon: const Icon(Icons.groups_rounded),
          label: s.navStaff,
        ),
        NavigationDestination(
          icon: const Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
          label: s.navHisab,
        ),
        NavigationDestination(
          icon: _chatIcon(Icons.chat_bubble_outline_rounded, unreadChat),
          selectedIcon: _chatIcon(Icons.chat_bubble_rounded, unreadChat),
          label: s.navChat,
        ),
      ];
    } else if (role == 'driver') {
      pages = const [
        DriverTripsScreen(),
        DriverVehicleScreen(),
        DriverExpensesScreen(),
        StaffChatScreen(),
        ProfileScreen(),
      ];
      destinations = [
        NavigationDestination(
          icon: const Icon(Icons.alt_route_outlined),
          selectedIcon: const Icon(Icons.alt_route_rounded),
          label: s.navMyTrips,
        ),
        NavigationDestination(
          icon: const Icon(Icons.commute_outlined),
          selectedIcon: const Icon(Icons.commute_rounded),
          label: s.myVehicleTitle,
        ),
        NavigationDestination(
          icon: const Icon(Icons.receipt_long_outlined),
          selectedIcon: const Icon(Icons.receipt_long_rounded),
          label: s.navExpenses,
        ),
        NavigationDestination(
          icon: _chatIcon(Icons.chat_bubble_outline_rounded, unreadChat),
          selectedIcon: _chatIcon(Icons.chat_bubble_rounded, unreadChat),
          label: s.navChat,
        ),
        NavigationDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings_rounded),
          label: s.navSettings,
        ),
      ];
    } else {
      // Monshi (Counter & Queue Master)
      pages = const [
        MonshiQueueScreen(),
        MonshiBookingsScreen(),
        StaffChatScreen(),
        ProfileScreen(),
      ];
      destinations = [
        NavigationDestination(
          icon: const Icon(Icons.format_list_numbered_outlined),
          selectedIcon: const Icon(Icons.format_list_numbered_rounded),
          label: s.navQueue,
        ),
        NavigationDestination(
          icon: const Icon(Icons.confirmation_number_outlined),
          selectedIcon: const Icon(Icons.confirmation_number_rounded),
          label: s.navCounter,
        ),
        NavigationDestination(
          icon: _chatIcon(Icons.chat_bubble_outline_rounded, unreadChat),
          selectedIcon: _chatIcon(Icons.chat_bubble_rounded, unreadChat),
          label: s.navChat,
        ),
        NavigationDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings_rounded),
          label: s.navSettings,
        ),
      ];
    }

    final safeIdx = _selectedIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(index: safeIdx, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIdx,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: destinations,
      ),
    );
  }
}
