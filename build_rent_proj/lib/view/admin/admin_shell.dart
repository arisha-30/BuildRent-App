
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../controllers/admin_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/app_back_scope.dart';
import '../../widgets/theme_toggle.dart';
import 'admin_widgets.dart';
import 'equipment_form_screen.dart';
import 'owner_equipment_screen.dart';
import 'rentals_screen.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AdminController());

    return AppBackScope(
      onRootBack: () {
        if (controller.tab.value != 0) {
          controller.tab.value = 0;
        } else {
          AuthController.instance.logout();
        }
      },
      child: Obx(() {
        final tab = controller.tab.value;

        final refresh = switch (tab) {
          1 => controller.fetchVendorEquipment,
          2 => controller.fetchVendorBookings,
          _ => controller.fetchDashboard,
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(
              [
                'Vendor Dashboard',
                'My Equipment',
                'Booking Requests',
                'Vendor Profile',
              ][tab],
            ),
            actions: [
              IconButton(
                onPressed: () => refresh(),
                icon: const Icon(Icons.refresh),
              ),
              const ThemeToggle(),
            ],
          ),
          body: const [
            AdminDashboard(),
            OwnerEquipmentScreen(),
            BookingRequestsScreen(),
            OwnerProfileScreen(),
          ][tab],
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: tab,
            selectedItemColor: AppColors.orange,
            onTap: (index) {
              if (tab == index) {
                refresh();
              } else {
                controller.tab.value = index;
              }
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.construction),
                label: 'Equipment',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assignment_outlined),
                label: 'Requests',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        );
      }),
    );
  }
}

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (controller.errorMessage.value.isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  controller.errorMessage.value,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: controller.fetchDashboard,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }

      final pending = controller.recentRequests
          .where((booking) => booking.status == 'Pending')
          .toList();

      final name =
          AuthController.instance.currentAccount.value?.name ?? 'Vendor';

      return RefreshIndicator(
        onRefresh: controller.fetchDashboard,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $name',
                    style: const TextStyle(
                      color: AppColors.lightSurface,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Manage your equipment and rentals',
                    style: TextStyle(
                      color: AppColors.darkMuted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _stat(
                          '${controller.equipmentCount.value}',
                          'Equipment',
                        ),
                      ),
                      Expanded(
                        child: _stat(
                          '${controller.pendingRequests.value}',
                          'Requests',
                        ),
                      ),
                      Expanded(
                        child: _stat(
                          '${controller.activeRentals.value}',
                          'Active rentals',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Add Equipment'),
                  onPressed: () => Get.to(
                    () => const EquipmentFormScreen(),
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month, size: 18),
                  label: const Text('My Rentals'),
                  onPressed: () => Get.to(
                    () => const RentalsScreen(),
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.history, size: 18),
                  label: const Text('Rental History'),
                  onPressed: () => Get.to(
                    () => const RentalsScreen(history: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Requests',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    controller.requestFilter.value = 'Pending';
                    controller.tab.value = 2;
                  },
                  child: const Text('View all'),
                ),
              ],
            ),
            if (pending.isEmpty)
              const AdminPanel(
                child: Text(
                  'No pending requests. New customer bookings will appear here.',
                ),
              ),
            ...pending.take(5).map(AdminBookingCard.new),
          ],
        ),
      );
    });
  }

  Widget _stat(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.lightSurface,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.darkMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class BookingRequestsScreen extends StatelessWidget {
  const BookingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return Obx(() {
      if (controller.isBookingsLoading.value) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (controller.bookingError.value.isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  controller.bookingError.value,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: controller.fetchVendorBookings,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }

      final items = controller.requests;

      return RefreshIndicator(
        onRefresh: controller.fetchVendorBookings,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            FilterChips(
              items: const [
                'Pending',
                'Confirmed',
                'Rejected',
                'All',
              ],
              selected: controller.requestFilter.value,
              onSelected: (v) =>
                  controller.requestFilter.value = v,
            ),
            if (items.isEmpty)
              const AdminPanel(
                child: Text('No booking requests found.'),
              ),
            ...items.map(AdminBookingCard.new),
          ],
        ),
      );
    });
  }
}

class OwnerProfileScreen extends StatelessWidget {
  const OwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();
    final auth = AuthController.instance;

    return Obx(() {
      final name = auth.currentAccount.value?.name ?? 'Vendor';
      final email = auth.currentAccount.value?.email ?? '';
      final initial = name.trim().isEmpty
          ? 'V'
          : name.trim()[0].toUpperCase();

      final isLoggingOut = auth.isLoggingOut.value;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.navy,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.lightSurface,
                fontSize: 28,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            email,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          AdminPanel(
            child: controller.isLoading.value
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : controller.errorMessage.value.isNotEmpty
                    ? Text(
                        controller.errorMessage.value,
                        textAlign: TextAlign.center,
                      )
                    : Text(
                        '${controller.equipmentCount.value} equipment • '
                        '${controller.totalBookings} bookings',
                        textAlign: TextAlign.center,
                      ),
          ),
          ListTile(
            leading: const Icon(Icons.construction),
            title: const Text('My Equipment'),
            onTap: () => controller.tab.value = 1,
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('My Rentals'),
            onTap: () => Get.to(
              () => const RentalsScreen(),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Rental History'),
            onTap: () => Get.to(
              () => const RentalsScreen(history: true),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: isLoggingOut ? null : auth.logout,
            child: isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Logout'),
          ),
        ],
      );
    });
  }
}
