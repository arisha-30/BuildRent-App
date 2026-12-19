import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';
import '../widgets/theme_toggle.dart';
import 'bookings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProfileController());
    final auth = AuthController.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            onPressed: controller.fetchProfile,
            icon: const Icon(Icons.refresh),
          ),
          const ThemeToggle(),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchProfile,
          child: SingleChildScrollView(
  physics: const AlwaysScrollableScrollPhysics(),
  padding: const EdgeInsets.all(16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: CircleAvatar(
          radius: 32,
          child: Text(controller.initial),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        controller.name,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      Text(
        controller.email,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          controller.errorMessage.value.isNotEmpty ||
                  controller.bookingsController
                      .errorMessage.value.isNotEmpty
              ? 'Unable to load booking statistics'
              : '${controller.bookings} Bookings\n'
                '${controller.totalSpent} in approved rentals',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.lightSurface,
            fontSize: 18,
            height: 1.8,
          ),
        ),
      ),
      if (controller.errorMessage.value.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            controller.errorMessage.value,
            textAlign: TextAlign.center,
          ),
        ),
      const SizedBox(height: 16),
      ListTile(
        leading: const Icon(Icons.calendar_month),
        title: const Text('My Bookings'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Get.to(
          () => const BookingsScreen(),
        ),
      ),
      const SizedBox(height: 24),
      OutlinedButton(
          style: OutlinedButton.styleFrom(
    side: BorderSide(
      color: Theme.of(context).colorScheme.primary,
    ),
    foregroundColor: Theme.of(context).colorScheme.secondary,
  ),
        onPressed: auth.isLoggingOut.value
            ? null
            : auth.logout,
        child: auth.isLoggingOut.value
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
  ),
),
        );
      }),
    );
  }
}