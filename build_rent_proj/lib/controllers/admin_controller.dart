
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/booking_model.dart';
import '../model/equipment_model.dart';
import 'auth_controller.dart';
import 'home_controller.dart';

class AdminController extends GetxController {
  final auth = AuthController.instance;

  final tab = 0.obs;
  final requestFilter = 'Pending'.obs;
  final rentalFilter = 'All'.obs;
  final search = ''.obs;

  final equipmentCount = 0.obs;
  final pendingRequests = 0.obs;
  final activeRentals = 0.obs;

  final bookingsByStatus = <String, int>{}.obs;
  final recentRequests = <Booking>[].obs;

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  final vendorEquipment = <Equipment>[].obs;
  final isEquipmentLoading = false.obs;
  final equipmentError = ''.obs;
  final busyEquipment = <String>{}.obs;

  final vendorBookings = <Booking>[].obs;
  final isBookingsLoading = false.obs;
  final bookingError = ''.obs;
  final busyBookings = <String>{}.obs;

  late final Worker tabWorker;

  int _dashboardRequest = 0;
  int _equipmentRequest = 0;
  int _bookingRequest = 0;

  @override
  void onInit() {
    super.onInit();

    fetchDashboard();

    tabWorker = ever(tab, (value) {
      if (value == 0 || value == 3) {
        fetchDashboard();
      } else if (value == 1) {
        fetchVendorEquipment();
      } else if (value == 2) {
        fetchVendorBookings();
      }
    });
  }

  @override
  void onClose() {
    tabWorker.dispose();
    super.onClose();
  }

  bool _isCurrentSession(int version) {
    return !isClosed && version == auth.sessionVersion;
  }

  Map<String, String> headers(String token) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'ngrok-skip-browser-warning': 'true',
    };
  }

  String cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  String getApiError(http.Response response) {
    try {
      final result = jsonDecode(response.body);
      return result['error']['message'].toString();
    } catch (e) {
      return 'Request failed (${response.statusCode}).';
    }
  }

  Future<void> fetchDashboard() async {
    if (!auth.isVendor || isClosed) {
      return;
    }

    _dashboardRequest++;
    final request = _dashboardRequest;
    final version = auth.sessionVersion;

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final response = await auth.authorizedRequest(
        (token) => http.get(
          Uri.parse(ApiConstants.vendorDashboard),
          headers: headers(token),
        ).timeout(const Duration(seconds: 15)),
      );

      if (!_isCurrentSession(version) ||
          request != _dashboardRequest) {
        return;
      }

      if (response.statusCode != 200) {
        throw Exception(getApiError(response));
      }

      final result = jsonDecode(response.body);
      final data = result['data'];

      equipmentCount.value = data['equipmentCount'] as int;
      pendingRequests.value = data['pendingRequests'] as int;
      activeRentals.value = data['activeRentals'] as int;

      bookingsByStatus.assignAll(
        Map<String, int>.from(data['bookingsByStatus']),
      );

      final requests = <Booking>[];
      final List recentData = data['recentRequests'];

      for (final item in recentData) {
        final booking = Booking.fromJson(
          Map<String, dynamic>.from(item),
        );

        requests.add(booking);
      }

      recentRequests.assignAll(requests);

    } catch (e) {
      if (_isCurrentSession(version) &&
          request == _dashboardRequest) {
        errorMessage.value = cleanError(e);
      }

    } finally {
      if (_isCurrentSession(version) &&
          request == _dashboardRequest) {
        isLoading.value = false;
      }
    }
  }

  int get totalBookings {
    int total = 0;

    for (final count in bookingsByStatus.values) {
      total = total + count;
    }

    return total;
  }

  Future<void> fetchVendorEquipment() async {
    if (!auth.isVendor || isClosed) {
      return;
    }

    _equipmentRequest++;
    final request = _equipmentRequest;
    final version = auth.sessionVersion;

    isEquipmentLoading.value = true;
    equipmentError.value = '';

    try {
      final items = <Equipment>[];

      int page = 1;
      int totalPages = 1;

      while (page <= totalPages) {
        final response = await auth.authorizedRequest(
          (token) => http.get(
            Uri.parse(ApiConstants.vendorEquipment).replace(
              queryParameters: {
                'page': page.toString(),
                'limit': '100',
                'archived': 'false',
              },
            ),
            headers: headers(token),
          ).timeout(const Duration(seconds: 15)),
        );

        if (!_isCurrentSession(version) ||
            request != _equipmentRequest) {
          return;
        }

        if (response.statusCode != 200) {
          throw Exception(getApiError(response));
        }

        final json = jsonDecode(response.body);
        final List data = json['data'];

        for (final item in data) {
          final equipment = Equipment.fromJson(
            Map<String, dynamic>.from(item),
          );

          items.add(equipment);
        }

        totalPages = json['meta']['totalPages'] as int;

        page++;
      }

      vendorEquipment.assignAll(items);

    } catch (e) {
      if (_isCurrentSession(version) &&
          request == _equipmentRequest) {
        equipmentError.value = cleanError(e);
      }

    } finally {
      if (_isCurrentSession(version) &&
          request == _equipmentRequest) {
        isEquipmentLoading.value = false;
      }
    }
  }

  Equipment? findEquipment(String id) {
    for (final item in vendorEquipment) {
      if (item.id == id) {
        return item;
      }
    }

    return null;
  }

  void updateEquipmentList(Equipment item) {
    for (int i = 0; i < vendorEquipment.length; i++) {
      if (vendorEquipment[i].id == item.id) {
        vendorEquipment[i] = item;
        return;
      }
    }

    vendorEquipment.insert(0, item);
  }

  Future<Equipment> fetchEquipmentDetails(String id) async {
    final version = auth.sessionVersion;

    final response = await auth.authorizedRequest(
      (token) => http.get(
        Uri.parse(ApiConstants.vendorEquipmentDetails(id)),
        headers: headers(token),
      ).timeout(const Duration(seconds: 15)),
    );

    if (!_isCurrentSession(version)) {
      throw Exception('Your session has changed.');
    }

    if (response.statusCode != 200) {
      throw Exception(getApiError(response));
    }

    final result = jsonDecode(response.body);
    final data = Map<String, dynamic>.from(result['data']);

    final item = Equipment.fromJson(data);

    updateEquipmentList(item);

    return item;
  }

  Future<Equipment> saveEquipment({
    String? id,
    required Map<String, dynamic> data,
  }) async {
    final version = auth.sessionVersion;
    final body = jsonEncode(data);

    final response = await auth.authorizedRequest(
      (token) {
        if (id == null) {
          return http.post(
            Uri.parse(ApiConstants.vendorEquipment),
            headers: headers(token),
            body: body,
          ).timeout(const Duration(seconds: 15));
        } else {
          return http.patch(
            Uri.parse(ApiConstants.vendorEquipmentDetails(id)),
            headers: headers(token),
            body: body,
          ).timeout(const Duration(seconds: 15));
        }
      },
    );

    if (!_isCurrentSession(version)) {
      throw Exception('Your session has changed.');
    }

    int expectedStatus;

    if (id == null) {
      expectedStatus = 201;
    } else {
      expectedStatus = 200;
    }

    if (response.statusCode != expectedStatus) {
      throw Exception(getApiError(response));
    }

    final result = jsonDecode(response.body);
    final equipmentData = Map<String, dynamic>.from(
      result['data'],
    );

    final item = Equipment.fromJson(equipmentData);

    updateEquipmentList(item);

    await refreshAfterEquipmentChange();

    return item;
  }

  Future<void> toggleAvailability(
    Equipment item,
    bool available,
  ) async {
    if (busyEquipment.contains(item.id)) {
      return;
    }

    final version = auth.sessionVersion;

    busyEquipment.add(item.id);

    try {
      await saveEquipment(
        id: item.id,
        data: {'available': available},
      );

      if (_isCurrentSession(version)) {
        String message;

        if (available) {
          message = 'Equipment is now available.';
        } else {
          message = 'Equipment is now unavailable.';
        }

        Get.snackbar(
          'Equipment updated',
          message,
        );
      }

    } catch (e) {
      if (_isCurrentSession(version)) {
        Get.snackbar(
          'Unable to update',
          cleanError(e),
        );
      }

    } finally {
      if (_isCurrentSession(version)) {
        busyEquipment.remove(item.id);
      }
    }
  }

  Future<void> refreshAfterEquipmentChange() async {
  final version = auth.sessionVersion;

  await fetchVendorEquipment();

  if (!_isCurrentSession(version)) {
    return;
  }

  await fetchDashboard();

  if (!_isCurrentSession(version)) {
    return;
  }

  if (Get.isRegistered<HomeController>()) {
    final home = Get.find<HomeController>();
    await home.fetchEquipment();
  }
}

Future<void> fetchVendorBookings() async {
  if (!auth.isVendor || isClosed) {
    return;
  }

  final version = auth.sessionVersion;

  _bookingRequest++;
  final request = _bookingRequest;

  isBookingsLoading.value = true;
  bookingError.value = '';

  try {
    final items = <Booking>[];

    int page = 1;
    int totalPages = 1;

    while (page <= totalPages) {
      final response = await auth.authorizedRequest(
        (token) => http.get(
          Uri.parse(ApiConstants.vendorBookings).replace(
            queryParameters: {
              'page': page.toString(),
              'limit': '100',
            },
          ),
          headers: headers(token),
        ).timeout(const Duration(seconds: 15)),
      );

      if (!_isCurrentSession(version) ||
          request != _bookingRequest) {
        return;
      }

      if (response.statusCode != 200) {
        throw Exception(getApiError(response));
      }

      final json = jsonDecode(response.body);
      final List data = json['data'];

      for (final item in data) {
        final booking = Booking.fromJson(
          Map<String, dynamic>.from(item),
        );

        items.add(booking);
      }

      totalPages = json['meta']['totalPages'] as int;
      page++;
    }

    vendorBookings.assignAll(items);

  } catch (e) {
    if (_isCurrentSession(version) &&
        request == _bookingRequest) {
      bookingError.value = cleanError(e);
    }

  } finally {
    if (_isCurrentSession(version) &&
        request == _bookingRequest) {
      isBookingsLoading.value = false;
    }
  }
}

Booking? findBooking(String id) {
  for (final booking in vendorBookings) {
    if (booking.id == id) {
      return booking;
    }
  }

  return null;
}

void updateBookingList(Booking booking) {
  for (int i = 0; i < vendorBookings.length; i++) {
    if (vendorBookings[i].id == booking.id) {
      vendorBookings[i] = booking;
      return;
    }
  }

  vendorBookings.insert(0, booking);
}

Future<Booking> fetchBookingDetails(String id) async {
  final version = auth.sessionVersion;

  final response = await auth.authorizedRequest(
    (token) => http.get(
      Uri.parse(ApiConstants.vendorBookingDetails(id)),
      headers: headers(token),
    ).timeout(const Duration(seconds: 15)),
  );

  if (!_isCurrentSession(version)) {
    throw Exception('Your session has changed.');
  }

  if (response.statusCode != 200) {
    throw Exception(getApiError(response));
  }

  final result = jsonDecode(response.body);
  final data = Map<String, dynamic>.from(result['data']);

  final booking = Booking.fromJson(data);

  updateBookingList(booking);

  return booking;
}

List<Booking> get requests {
  final filteredBookings = <Booking>[];

  for (final booking in vendorBookings) {
    if (requestFilter.value == 'All' ||
        booking.status == requestFilter.value) {
      filteredBookings.add(booking);
    }
  }

  return filteredBookings;
}

List<Booking> get rentals {
  final query = search.value.trim().toLowerCase();

  final filteredBookings = <Booking>[];

  for (final booking in vendorBookings) {
    bool matchesStatus =
        rentalFilter.value == 'All' ||
        booking.status == rentalFilter.value;

    String searchText =
        '${booking.equipment.name} ${booking.customerEmail}'
            .toLowerCase();

    bool matchesSearch = searchText.contains(query);

    if (matchesStatus && matchesSearch) {
      filteredBookings.add(booking);
    }
  }

  return filteredBookings;
}

Future<Booking> updateBooking(
  String id,
  String status,
) async {
  if (!auth.isVendor || isClosed) {
    throw Exception('Please sign in as a vendor.');
  }

  if (busyBookings.contains(id)) {
    throw Exception('Booking update already in progress.');
  }

  final version = auth.sessionVersion;

  busyBookings.add(id);

  try {
    final response = await auth.authorizedRequest(
      (token) => http.patch(
        Uri.parse(ApiConstants.updateBookingStatus(id)),
        headers: headers(token),
        body: jsonEncode({
          'status': status,
        }),
      ).timeout(const Duration(seconds: 15)),
    );

    if (!_isCurrentSession(version)) {
      throw Exception('Your session has changed.');
    }

    if (response.statusCode != 200) {
      throw Exception(getApiError(response));
    }

    final result = jsonDecode(response.body);
    final data = Map<String, dynamic>.from(result['data']);

    final booking = Booking.fromJson(data);

    updateBookingList(booking);

    await fetchVendorBookings();

    if (!_isCurrentSession(version)) {
      throw Exception('Your session has changed.');
    }

    await fetchDashboard();

    if (!_isCurrentSession(version)) {
      throw Exception('Your session has changed.');
    }

    final updatedBooking = findBooking(id);

    if (updatedBooking != null) {
      return updatedBooking;
    } else {
      return booking;
    }

  } finally {
    if (_isCurrentSession(version)) {
      busyBookings.remove(id);
    }
  }
}
}