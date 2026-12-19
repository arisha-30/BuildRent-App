import 'package:get/get.dart';

import '../model/equipment_model.dart';
import 'auth_controller.dart';
import 'bookings_list_controller.dart';

class ProfileController extends GetxController {
  final auth = AuthController.instance;
  final bookingsController = BookingsListController.instance;

  final isLoading = false.obs;
  final errorMessage = ''.obs;

  String get name {
    return auth.currentAccount.value?.name ?? 'Customer';
  }

  String get email {
    return auth.currentAccount.value?.email ?? '';
  }

  String get initial {
    final value = name.trim();

    if (value.isEmpty) {
      return 'C';
    } else {
      return value[0].toUpperCase();
    }
  }

  int get bookings {
    return bookingsController.customerBookings.length;
  }

  int get approvedAmount {
    int total = 0;

    for (final booking in bookingsController.customerBookings) {
      if (booking.status == 'Confirmed' ||
          booking.status == 'Active' ||
          booking.status == 'Completed') {
        total = total + booking.totalAmount;
      }
    }

    return total;
  }

  String get totalSpent {
    return Equipment.money(approvedAmount);
  }

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    if (isLoading.value) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    final version = auth.sessionVersion;

    try {
      await auth.fetchProfile();

      if (isClosed || version != auth.sessionVersion) {
        return;
      }

      await bookingsController.fetchBookings();

      if (isClosed || version != auth.sessionVersion) {
        return;
      }

      errorMessage.value = bookingsController.errorMessage.value;

    } catch (e) {
      if (!isClosed && version == auth.sessionVersion) {
        errorMessage.value = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      }
    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }
}