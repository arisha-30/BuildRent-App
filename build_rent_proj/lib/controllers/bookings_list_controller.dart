
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/booking_model.dart';
import '../model/equipment_model.dart';
import 'auth_controller.dart';

class BookingsListController extends GetxController {
  static BookingsListController get instance =>
      Get.isRegistered<BookingsListController>()
          ? Get.find<BookingsListController>()
          : Get.put(BookingsListController(), permanent: true);

  static const filters = [
    'All',
    'Pending',
    'Confirmed',
    'Active',
    'Completed',
    'Rejected',
    'Cancelled',
  ];

  final selectedFilter = 'All'.obs;
  final bookings = <Booking>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final busyBookings = <String>{}.obs;

  final auth = AuthController.instance;

  late final Worker accountWorker;

  int _requestNumber = 0;
  int? _loadedSession;

  @override
  void onInit() {
    super.onInit();

    _loadedSession = auth.sessionVersion;

    accountWorker = ever(auth.currentAccount, (_) {
      if (_loadedSession == auth.sessionVersion) return;

      _loadedSession = auth.sessionVersion;
      _requestNumber++;

      bookings.clear();
      busyBookings.clear();

      selectedFilter.value = 'All';
      errorMessage.value = '';
      isLoading.value = false;
    });
  }

  @override
  void onClose() {
    accountWorker.dispose();
    super.onClose();
  }

  Map<String, String> headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
    'ngrok-skip-browser-warning': 'true',
  };

  String dateKey(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  String getApiError(http.Response response) {
    if (response.statusCode == 401) {
      return 'Session expired. Please sign in again.';
    }

    try {
      return jsonDecode(response.body)['error']['message'].toString();
    } catch (_) {
      return 'Request failed (${response.statusCode}).';
    }
  }

  void updateBooking(Booking booking) {
    final index = bookings.indexWhere((b) => b.id == booking.id);

    if (index == -1) {
      bookings.insert(0, booking);
    } else {
      bookings[index] = booking;
    }
  }

  Future<void> fetchBookings() async {
    final version = auth.sessionVersion;
    final requestNumber = ++_requestNumber;

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final items = <Booking>[];

      int page = 1;
      int totalPages = 1;

      do {
        final response = await auth.authorizedRequest(
          (token) => http.get(
            Uri.parse(ApiConstants.customerBookings).replace(
              queryParameters: {
                'page': page.toString(),
                'limit': '100',
              },
            ),
            headers: headers(token),
          ).timeout(const Duration(seconds: 15)),
        );

        if (version != auth.sessionVersion ||
            requestNumber != _requestNumber) {
          return;
        }

        if (response.statusCode != 200) {
          throw Exception(getApiError(response));
        }

        final json = jsonDecode(response.body);
        final List data = json['data'];

        items.addAll(
          data.map(
            (item) => Booking.fromJson(
              Map<String, dynamic>.from(item),
            ),
          ),
        );

        totalPages = json['meta']['totalPages'] as int;
        page++;
      } while (page <= totalPages);

      bookings.assignAll(items);
    } catch (e) {
      if (version == auth.sessionVersion &&
          requestNumber == _requestNumber) {
        errorMessage.value = cleanError(e);
      }
    } finally {
      if (requestNumber == _requestNumber) {
        isLoading.value = false;
      }
    }
  }

  Future<Booking> addBooking({
    required Equipment equipment,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final version = auth.sessionVersion;

    final response = await auth.authorizedRequest(
      (token) => http.post(
        Uri.parse(ApiConstants.customerBookings),
        headers: headers(token),
        body: jsonEncode({
          'equipmentId': equipment.id,
          'startDate': dateKey(startDate),
          'endDate': dateKey(endDate),
        }),
      ).timeout(const Duration(seconds: 15)),
    );

    if (version != auth.sessionVersion) {
      throw Exception('Your session has changed.');
    }

    if (response.statusCode != 201) {
      throw Exception(getApiError(response));
    }

    final booking = Booking.fromJson(
      Map<String, dynamic>.from(
        jsonDecode(response.body)['data'],
      ),
    );

    updateBooking(booking);
    await fetchBookings();

    return booking;
  }

  Future<Booking> fetchBookingDetails(String id) async {
    final response = await auth.authorizedRequest(
      (token) => http.get(
        Uri.parse(ApiConstants.bookingDetails(id)),
        headers: headers(token),
      ).timeout(const Duration(seconds: 15)),
    );

    if (response.statusCode != 200) {
      throw Exception(getApiError(response));
    }

    final booking = Booking.fromJson(
      Map<String, dynamic>.from(
        jsonDecode(response.body)['data'],
      ),
    );

    updateBooking(booking);

    return booking;
  }

  Future<void> cancelBooking(String id) async {
    if (busyBookings.contains(id)) return;

    busyBookings.add(id);

    final version = auth.sessionVersion;

    try {
      final response = await auth.authorizedRequest(
        (token) => http.post(
          Uri.parse(ApiConstants.cancelBooking(id)),
          headers: headers(token),
        ).timeout(const Duration(seconds: 15)),
      );

      if (version != auth.sessionVersion) return;

      if (response.statusCode != 200) {
        throw Exception(getApiError(response));
      }

      final booking = Booking.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(response.body)['data'],
        ),
      );

      updateBooking(booking);

      Get.snackbar(
        'BuildRent',
        'Booking cancelled successfully.',
      );

      await fetchBookings();
    } catch (e) {
      if (version == auth.sessionVersion) {
        Get.snackbar('Unable to cancel', cleanError(e));
      }
    } finally {
      if (version == auth.sessionVersion) {
        busyBookings.remove(id);
      }
    }
  }

  List<Booking> get customerBookings {
    final accountId = auth.currentAccount.value?.id;

    return bookings
        .where((booking) => booking.customerId == accountId)
        .toList();
  }

  List<Booking> get visibleBookings {
    return customerBookings
        .where(
          (booking) =>
              selectedFilter.value == 'All' ||
              booking.status == selectedFilter.value,
        )
        .toList();
  }
}
