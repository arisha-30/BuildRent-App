
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/bookings_list_controller.dart';
import '../model/booking_model.dart';
import '../model/equipment_model.dart';
import 'admin/admin_widgets.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final controller = BookingsListController.instance;

  @override
  void initState() {
    super.initState();
    controller.fetchBookings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.lightSurface,
        title: const Text('My Bookings'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: controller.fetchBookings,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: BookingsListController.filters.length,
              itemBuilder: (context, index) {
                final filter = BookingsListController.filters[index];

                return Padding(
                  padding: const EdgeInsets.only(
                    right: 6,
                    bottom: 6,
                  ),
                  child: Obx(
                    () => TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.lightSurface,
                        backgroundColor:
                            controller.selectedFilter.value == filter
                                ? AppColors.orange
                                : AppColors.darkSurface2,
                      ),
                      onPressed: () =>
                          controller.selectedFilter.value = filter,
                      child: Text(filter),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      body: Obx(() {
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
                    onPressed: controller.fetchBookings,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final bookings = controller.visibleBookings;

        return RefreshIndicator(
          onRefresh: controller.fetchBookings,
          child: bookings.isEmpty
              ?SingleChildScrollView(
  physics: const AlwaysScrollableScrollPhysics(),
  child: const Column(
    children: [
      SizedBox(height: 150),
      Center(
        child: Text('No bookings found'),
      ),
    ],
  ),
)
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: bookings.length,
                  itemBuilder: (context, index) => _BookingCard(
                    key: ValueKey(bookings[index].id),
                    booking: bookings[index],
                  ),
                ),
        );
      }),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    super.key,
    required this.booking,
  });

  final Booking booking;

  String _date(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get dates =>
      '${_date(booking.startDate)} – ${_date(booking.endDate)}';

  String get amount => Equipment.money(booking.totalAmount);

  @override
  Widget build(BuildContext context) {
    final controller = BookingsListController.instance;
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.surfaceContainerHighest,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              booking.equipment.isNetworkImage
                  ? Image.network(
                      booking.equipment.photo,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          booking.equipment.image,
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        );
                      },
                    )
                  : Image.asset(
                      booking.equipment.image,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          booking.equipment.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        StatusBadge(booking.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(dates),
                    const SizedBox(height: 8),
                    Text(
                      amount,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            spacing: 8,
            children: [
              if (['Pending', 'Confirmed'].contains(booking.status))
                Obx(
                  () => OutlinedButton(
                    onPressed: controller.busyBookings.contains(booking.id)
                        ? null
                        : () async {
                            final confirm = await Get.dialog<bool>(
                              AlertDialog(
                                title: const Text('Cancel booking?'),
                                content: const Text(
                                  'This request will also be cancelled for the owner.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Get.back(result: false),
                                    child: const Text('Keep Booking'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Get.back(result: true),
                                    child: const Text('Cancel Booking'),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await controller.cancelBooking(booking.id);
                            }
                          },
                    child: Text(
                      controller.busyBookings.contains(booking.id)
                          ? 'Cancelling...'
                          : 'Cancel',
                    ),
                  ),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: AppColors.lightSurface,
                ),
                onPressed: () async {
                  try {
                    final details = await controller.fetchBookingDetails(
                      booking.id,
                    );

                    if (!context.mounted) return;

                    await showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(details.equipment.name),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start Date: ${_date(details.startDate)}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'End Date: ${_date(details.endDate)}',
                            ),
                            const SizedBox(height: 8),
                            Text('Status: ${details.status}'),
                            const SizedBox(height: 8),
                            Text(
                              'Price per day: ${details.equipment.price}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Total: ${Equipment.money(details.totalAmount)}',
                            ),
                            const SizedBox(height: 8),
                            Text('Customer: ${details.customerEmail}'),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;

                    Get.snackbar(
                      'Unable to load details',
                      e.toString().replaceFirst('Exception: ', ''),
                    );
                  }
                },
                child: const Text('View Details'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
