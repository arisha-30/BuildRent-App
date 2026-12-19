
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/admin_controller.dart';
import 'admin_widgets.dart';

class RentalsScreen extends StatefulWidget {
  const RentalsScreen({
    super.key,
    this.history = false,
  });

  final bool history;

  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  final controller = Get.find<AdminController>();

  @override
  void initState() {
    super.initState();

    controller.rentalFilter.value = 'All';
    controller.search.value = '';
    controller.fetchVendorBookings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.history ? 'Rental History' : 'My Rentals',
        ),
        actions: [
          IconButton(
            onPressed: controller.fetchVendorBookings,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => controller.search.value = v,
              decoration: const InputDecoration(
                hintText: 'Search equipment or customer',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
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

              final items = controller.rentals.where(
                (booking) =>
                    widget.history ||
                    ['Confirmed', 'Active'].contains(booking.status),
              ).toList();

              return RefreshIndicator(
                onRefresh: controller.fetchVendorBookings,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    FilterChips(
                      items: widget.history
                          ? const [
                              'All',
                              'Pending',
                              'Confirmed',
                              'Active',
                              'Completed',
                              'Rejected',
                              'Cancelled',
                            ]
                          : const [
                              'All',
                              'Confirmed',
                              'Active',
                            ],
                      selected: controller.rentalFilter.value,
                      onSelected: (v) =>
                          controller.rentalFilter.value = v,
                    ),
                    if (items.isEmpty)
                      const AdminPanel(
                        child: Text('No rentals found.'),
                      ),
                    ...items.map(AdminBookingCard.new),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
