class ApiConstants {
  static const String serverUrl = 'https://asleep-promptly-slaw.ngrok-free.dev';

  static const String baseUrl = '$serverUrl/api/v1';
  static const String health = '$serverUrl/health';
  static const String ready = '$serverUrl/ready';
  static const String login = '$baseUrl/auth/login';
  static const String register = '$baseUrl/auth/register';
  static const String logout = '$baseUrl/auth/logout';
  static const String refresh = '$baseUrl/auth/refresh';
  static const String profile = '$baseUrl/auth/me';
  static const String equipment = '$baseUrl/equipment';
  static String equipmentDetails(String id) => '$baseUrl/equipment/$id';
  static const String customerBookings = '$baseUrl/customer/bookings';
  static String bookingDetails(String id) => '$baseUrl/customer/bookings/$id';
  static String cancelBooking(String id) =>
      '$baseUrl/customer/bookings/$id/cancel';
  static const String vendorDashboard = '$baseUrl/vendor/dashboard';
  static const String vendorEquipment = '$baseUrl/vendor/equipment';
  static String vendorEquipmentDetails(String id) =>
      '$baseUrl/vendor/equipment/$id';
  static String archiveEquipment(String id) =>
      '$baseUrl/vendor/equipment/$id/archive';
  static const String vendorBookings = '$baseUrl/vendor/bookings';
  static String vendorBookingDetails(String id) =>
      '$baseUrl/vendor/bookings/$id';
  static String updateBookingStatus(String id) =>
      '$baseUrl/vendor/bookings/$id/status';
  static String availabilityBlocks(String id) =>
      '$baseUrl/vendor/equipment/$id/blocks';
  static String deleteBlock(String id, String blockId) =>
      '$baseUrl/vendor/equipment/$id/blocks/$blockId';
}
