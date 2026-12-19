import 'dart:async';

import 'package:get/get.dart';

import '../model/equipment_model.dart';
import 'bookings_list_controller.dart';

class BookingController extends GetxController {
  BookingController({required this.pricePerDay}) {
    final now = DateTime.now();

    startDate.value = DateTime(now.year, now.month, now.day);
    endDate.value = startDate.value.add(const Duration(days: 2));
  }

  final int pricePerDay;

  final isLoading = false.obs;
  final isSubmitted = false.obs;

  final startDate = DateTime.now().obs;
  final endDate = DateTime.now().obs;

  bool get isDisabled {
    return isLoading.value || isSubmitted.value;
  }

  int get duration {
    final start = DateTime.utc(
      startDate.value.year,
      startDate.value.month,
      startDate.value.day,
    );

    final end = DateTime.utc(
      endDate.value.year,
      endDate.value.month,
      endDate.value.day,
    );

    return end.difference(start).inDays + 1;
  }

  int get totalAmount {
    return duration * pricePerDay;
  }

  String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void updateStartDate(DateTime date) {
    if (isDisabled) {
      return;
    }

    startDate.value = date;

    if (endDate.value.isBefore(date)) {
      endDate.value = date;
    }
  }

  void updateEndDate(DateTime date) {
    if (isDisabled) {
      return;
    }

    if (date.isBefore(startDate.value)) {
      return;
    }

    endDate.value = date;
  }

  Future<void> confirmBooking(Equipment equipment) async {
    if (isDisabled) {
      return;
    }

    if (duration < 1 || duration > 365) {
      Get.snackbar(
        'Invalid dates',
        'Rental duration must be between 1 and 365 days.',
      );
      return;
    }

    isLoading.value = true;

    try {
      final controller = BookingsListController.instance;

      final booking = await controller.addBooking(
        equipment: equipment,
        startDate: startDate.value,
        endDate: endDate.value,
      );

      if (isClosed) {
        return;
      }

      isSubmitted.value = true;

      Get.snackbar(
        'Booking successful',
        'Status: ${booking.status}\n'
        'Total: ${Equipment.money(booking.totalAmount)}',
      );

    } on TimeoutException {
      if (!isClosed) {
        Get.snackbar(
          'Request timed out',
          'Check My Bookings before submitting again.',
        );
      }

    } catch (e) {
      if (!isClosed) {
        Get.snackbar(
          'Unable to book',
          e.toString().replaceFirst('Exception: ', ''),
        );
      }

    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }
}