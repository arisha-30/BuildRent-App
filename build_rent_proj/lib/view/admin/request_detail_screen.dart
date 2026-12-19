import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../controllers/admin_controller.dart';
import '../../model/booking_model.dart';
import '../../model/equipment_model.dart';
import 'admin_widgets.dart';
import 'rentals_screen.dart';

class RequestDetailScreen extends StatefulWidget {
  const RequestDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  final controller = Get.find<AdminController>();

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  @override
  void initState() {
    super.initState();
    fetchDetails();
  }

  Future<void> fetchDetails() async {
    if (controller.busyBookings.contains(widget.bookingId)) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    try {
      await controller.fetchBookingDetails(widget.bookingId);
    } catch (e) {
      if (mounted) {
        errorMessage.value = controller.cleanError(e);
      }
    } finally {
      if (mounted) {
        isLoading.value = false;
      }
    }
  }

  Future<void> changeStatus(String status) async {
    if (controller.busyBookings.contains(widget.bookingId)) {
      return;
    }

    final version = controller.auth.sessionVersion;

    try {
      final booking = await controller.updateBooking(widget.bookingId, status);

      if (!mounted || version != controller.auth.sessionVersion) {
        return;
      }

      if (status == 'Confirmed' || status == 'Rejected') {
        Get.off(
          () => BookingResultScreen(
            booking: booking,
            approved: status == 'Confirmed',
          ),
        );
      } else {
        Get.snackbar(
          'Booking updated',
          'Rental is now ${booking.status.toLowerCase()}.',
        );
      }
    } catch (e) {
      if (!mounted || version != controller.auth.sessionVersion) {
        return;
      }

      Get.snackbar('Unable to update booking', controller.cleanError(e));

      await fetchDetails();
    }
  }

  Future<void> rejectBooking() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Reject this request?'),
        content: const Text('The customer will see this booking as rejected.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep Request'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await changeStatus('Rejected');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Request'),
        actions: [
          Obx(
            () => IconButton(
              onPressed:
                  controller.busyBookings.contains(widget.bookingId) ||
                      isLoading.value
                  ? null
                  : fetchDetails,
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (errorMessage.value.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(errorMessage.value, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: fetchDetails,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final booking = controller.findBooking(widget.bookingId);

        if (booking == null) {
          return const Center(child: Text('Booking not found'));
        }

        final busy = controller.busyBookings.contains(booking.id);

        final duration =
            booking.endDate.difference(booking.startDate).inDays + 1;

        final dailyPrice = duration > 0
            ? booking.totalAmount ~/ duration
            : booking.equipment.pricePerDay;

        return PopScope(
          canPop: !busy,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: booking.equipment.isNetworkImage
                      ? Image.network(
                          booking.equipment.photo,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          webHtmlElementStrategy:
                              WebHtmlElementStrategy.fallback,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox(
                              height: 220,
                              child: Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 60,
                                ),
                              ),
                            );
                          },
                        )
                      : Image.asset(
                          booking.equipment.image,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                const SizedBox(height: 16),
                Text(
                  booking.equipment.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${Equipment.money(dailyPrice)} / day',
                      style: const TextStyle(
                        color: AppColors.orange,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    StatusBadge(booking.status),
                  ],
                ),
                const SizedBox(height: 20),
                AdminPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Requested by',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(booking.customerEmail),
                    ],
                  ),
                ),
                AdminPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Booking Dates',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${rentalDate(booking.startDate)} – '
                        '${rentalDate(booking.endDate)}',
                      ),
                      const SizedBox(height: 12),
                      Text('Duration: $duration days'),
                      const SizedBox(height: 12),
                      Text('Location: ${booking.equipment.location}'),
                      const SizedBox(height: 12),
                      const Text('Total rental amount'),
                      Text(
                        Equipment.money(booking.totalAmount),
                        style: const TextStyle(
                          color: AppColors.orange,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                AdminPanel(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timeline),
                    title: Text(booking.status),
                    subtitle: Text(switch (booking.status) {
                      'Pending' => 'Waiting for owner approval.',
                      'Confirmed' => 'Approved. Ready for rental handover.',
                      'Active' => 'Equipment is with the customer.',
                      'Completed' => 'Equipment returned. Rental completed.',
                      'Rejected' => 'The owner declined this request.',
                      'Cancelled' => 'The customer cancelled this booking.',
                      _ => 'Booking status: ${booking.status}',
                    }),
                  ),
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (booking.status == 'Pending') ...[
                  ElevatedButton(
                    onPressed: busy ? null : () => changeStatus('Confirmed'),
                    child: const Text('Approve Request'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: busy ? null : rejectBooking,
                    child: const Text('Reject Request'),
                  ),
                ],
                if (booking.status == 'Confirmed')
                  ElevatedButton(
                    onPressed: busy ? null : () => changeStatus('Active'),
                    child: const Text('Start Rental'),
                  ),
                if (booking.status == 'Active')
                  ElevatedButton(
                    onPressed: busy ? null : () => changeStatus('Completed'),
                    child: const Text('Mark Returned / Complete'),
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class BookingResultScreen extends StatelessWidget {
  const BookingResultScreen({
    super.key,
    required this.booking,
    required this.approved,
  });

  final Booking booking;
  final bool approved;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(
            approved ? Icons.check_circle : Icons.cancel,
            color: approved ? AppColors.success : AppColors.error,
            size: 84,
          ),
          const SizedBox(height: 20),
          Text(
            approved ? 'Booking Approved!' : 'Request Rejected',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'The customer’s booking status has been updated.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: booking.equipment.isNetworkImage
                ? Image.network(
                    booking.equipment.photo,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        height: 200,
                        child: Center(
                          child: Icon(Icons.broken_image_outlined, size: 50),
                        ),
                      );
                    },
                  )
                : Image.asset(
                    booking.equipment.image,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(height: 16),
          AdminPanel(
            child: Column(
              children: [
                Text(
                  booking.equipment.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  '${rentalDate(booking.startDate)} – '
                  '${rentalDate(booking.endDate)}',
                ),
                const SizedBox(height: 12),
                Text(Equipment.money(booking.totalAmount)),
                const SizedBox(height: 12),
                StatusBadge(booking.status),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final controller = Get.find<AdminController>();

              if (controller.tab.value == 0) {
                controller.fetchDashboard();
              } else {
                controller.tab.value = 0;
              }

              Get.until((route) => route.isFirst);
            },
            child: const Text('Back to Dashboard'),
          ),
          if (approved) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Get.off(() => const RentalsScreen()),
              child: const Text('View My Rentals'),
            ),
          ],
        ],
      ),
    );
  }
}
