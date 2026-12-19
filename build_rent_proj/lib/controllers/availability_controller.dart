import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/booking_model.dart';
import '../model/equipment_model.dart';
import 'admin_controller.dart';

class AvailabilityController extends GetxController {
  AvailabilityController(this.equipmentId);

  final String equipmentId;
  final admin = Get.find<AdminController>();

  final equipment = Rxn<Equipment>();

  final month = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  ).obs;

  final selected = day(DateTime.now()).obs;

  final blocks = <Map<String, dynamic>>[].obs;
  final rentals = <Booking>[].obs;

  final isLoading = true.obs;
  final saving = false.obs;
  final errorMessage = ''.obs;

  bool _disposed = false;
  int _request = 0;

  bool get isDisabled {
    return saving.value ||
        isLoading.value ||
        _disposed ||
        errorMessage.value.isNotEmpty;
  }

  static DateTime day(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static String dateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  void moveMonth(int change) {
    month.value = DateTime(
      month.value.year,
      month.value.month + change,
    );

    selected.value = month.value;
  }

  bool isCurrentSession(int version) {
    return !_disposed &&
        admin.auth.isVendor &&
        version == admin.auth.sessionVersion;
  }

  Future<List<Map<String, dynamic>>> fetchList(
    String url, {
    Map<String, String> filters = const {},
  }) async {
    final version = admin.auth.sessionVersion;

    final items = <Map<String, dynamic>>[];

    int page = 1;
    int totalPages = 1;

    while (page <= totalPages) {
      if (!isCurrentSession(version)) {
        throw Exception('Your session has changed.');
      }

      final response = await admin.auth.authorizedRequest(
        (token) => http.get(
          Uri.parse(url).replace(
            queryParameters: {
              ...filters,
              'page': page.toString(),
              'limit': '100',
            },
          ),
          headers: admin.headers(token),
        ).timeout(const Duration(seconds: 15)),
      );

      if (!isCurrentSession(version)) {
        throw Exception('Your session has changed.');
      }

      if (response.statusCode != 200) {
        throw Exception(admin.getApiError(response));
      }

      final json = jsonDecode(response.body);
      final List data = json['data'];

      for (final item in data) {
        items.add(Map<String, dynamic>.from(item));
      }

      totalPages = json['meta']['totalPages'] as int;
      page++;
    }

    return items;
  }

  Future<void> loadAvailability() async {
    if (_disposed || !admin.auth.isVendor) {
      return;
    }

    final version = admin.auth.sessionVersion;
    final request = ++_request;

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final item = await admin.fetchEquipmentDetails(
        equipmentId,
      );

      final blockedDates = await fetchList(
        ApiConstants.availabilityBlocks(equipmentId),
      );

      final bookingData = await fetchList(
        ApiConstants.vendorBookings,
        filters: {'view': 'rentals'},
      );

      final approvedRentals = <Booking>[];

      for (final data in bookingData) {
        final booking = Booking.fromJson(data);

        if (booking.equipment.id == equipmentId &&
            (booking.status == 'Confirmed' ||
                booking.status == 'Active')) {
          approvedRentals.add(booking);
        }
      }

      if (!isCurrentSession(version) || request != _request) {
        return;
      }

      equipment.value = item;
      blocks.assignAll(blockedDates);
      rentals.assignAll(approvedRentals);

    } catch (e) {
      if (isCurrentSession(version) && request == _request) {
        errorMessage.value = admin.cleanError(e);
      }
    } finally {
      if (isCurrentSession(version) && request == _request) {
        isLoading.value = false;
      }
    }
  }

  bool isDateInRange(
    DateTime date,
    DateTime start,
    DateTime end,
  ) {
    return !date.isBefore(start) && !date.isAfter(end);
  }

  Map<String, dynamic>? findBlock(DateTime date) {
    final currentDate = day(date);

    for (final block in blocks) {
      final start = day(DateTime.parse(block['startDate']));
      final end = day(DateTime.parse(block['endDate']));

      if (isDateInRange(currentDate, start, end)) {
        return block;
      }
    }

    return null;
  }

  String status(DateTime date) {
    final currentDate = day(date);

    if (findBlock(currentDate) != null) {
      return 'Blocked';
    }

    for (final booking in rentals) {
      final start = day(booking.startDate);
      final end = day(booking.endDate);

      if (isDateInRange(currentDate, start, end)) {
        return 'Booked';
      }
    }

    return 'Available';
  }

  Future<void> blockDates(
    DateTime start,
    DateTime end, {
    String reason = '',
  }) async {
    if (isDisabled) {
      return;
    }

    start = day(start);
    end = day(end);

    final today = day(DateTime.now());

    if (start.isBefore(today)) {
      Get.snackbar(
        'Invalid dates',
        'Past dates cannot be blocked.',
      );
      return;
    }

    if (end.isBefore(start)) {
      Get.snackbar(
        'Invalid dates',
        'End date must be after or equal to start date.',
      );
      return;
    }

    final startUtc = DateTime.utc(
      start.year,
      start.month,
      start.day,
    );

    final endUtc = DateTime.utc(
      end.year,
      end.month,
      end.day,
    );

    final duration = endUtc.difference(startUtc).inDays + 1;

    if (duration > 365) {
      Get.snackbar(
        'Invalid date range',
        'You can block a maximum of 365 days.',
      );
      return;
    }

    DateTime date = start;

    while (!date.isAfter(end)) {
      if (status(date) != 'Available') {
        Get.snackbar(
          'Unable to block dates',
          '${dateKey(date)} is already booked or blocked.',
        );
        return;
      }

      date = DateTime(
        date.year,
        date.month,
        date.day + 1,
      );
    }

    final version = admin.auth.sessionVersion;

    saving.value = true;

    try {
      final response = await admin.auth.authorizedRequest(
        (token) => http.post(
          Uri.parse(
            ApiConstants.availabilityBlocks(equipmentId),
          ),
          headers: admin.headers(token),
          body: jsonEncode({
            'startDate': dateKey(start),
            'endDate': dateKey(end),
            'reason': reason.trim(),
          }),
        ).timeout(const Duration(seconds: 15)),
      );

      if (!isCurrentSession(version)) {
        return;
      }

      if (response.statusCode != 201) {
        throw Exception(admin.getApiError(response));
      }

      final json = jsonDecode(response.body);
      final block = Map<String, dynamic>.from(json['data']);

      blocks.insert(0, block);

      await loadAvailability();

      if (!isCurrentSession(version)) {
        return;
      }

      Get.snackbar(
        'Dates blocked',
        'Customers cannot book this equipment on these dates.',
      );

    } catch (e) {
      if (isCurrentSession(version)) {
        Get.snackbar(
          'Unable to block dates',
          admin.cleanError(e),
        );

        await loadAvailability();
      }
    } finally {
      if (isCurrentSession(version)) {
        saving.value = false;
      }
    }
  }

  Future<void> unblock(String blockId) async {
    if (isDisabled) {
      return;
    }

    final version = admin.auth.sessionVersion;

    saving.value = true;

    try {
      final response = await admin.auth.authorizedRequest(
        (token) => http.delete(
          Uri.parse(
            ApiConstants.deleteBlock(equipmentId, blockId),
          ),
          headers: admin.headers(token),
        ).timeout(const Duration(seconds: 15)),
      );

      if (!isCurrentSession(version)) {
        return;
      }

      if (response.statusCode != 200) {
        throw Exception(admin.getApiError(response));
      }

      blocks.removeWhere((block) => block['id'] == blockId);

      await loadAvailability();

      if (!isCurrentSession(version)) {
        return;
      }

      Get.snackbar(
        'Dates unblocked',
        'The selected availability block has been removed.',
      );

    } catch (e) {
      if (isCurrentSession(version)) {
        Get.snackbar(
          'Unable to unblock dates',
          admin.cleanError(e),
        );

        await loadAvailability();
      }
    } finally {
      if (isCurrentSession(version)) {
        saving.value = false;
      }
    }
  }

  @override
  void onClose() {
    _disposed = true;
    super.onClose();
  }
}