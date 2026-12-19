
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/equipment_model.dart';
import 'home_controller.dart';

class EquipmentDetailController extends GetxController {
  EquipmentDetailController(this.selectedItem);

  final Equipment selectedItem;

  final equipment = Rxn<Equipment>();
  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final vendorName = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchEquipmentDetails();
  }

  Future<void> fetchEquipmentDetails() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.equipment}/${selectedItem.id}'),
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      ).timeout(const Duration(seconds: 15));

      if (isClosed) return;

      if (response.statusCode != 200) {
        errorMessage.value = 'Unable to load equipment details.';
        return;
      }

      final data = jsonDecode(response.body)['data'];

      final item = Equipment.fromJson(
        Map<String, dynamic>.from(data),
      );

      equipment.value = item;

      final vendor = data['vendor'];

      vendorName.value = vendor != null
          ? '${vendor['firstName'] ?? ''} ${vendor['lastName'] ?? ''}'.trim()
          : '';

      if (Get.isRegistered<HomeController>()) {
        final items = Get.find<HomeController>().equipmentList;
        final index = items.indexWhere((e) => e.id == item.id);

        if (index != -1) {
          items[index] = item;
        }
      }
    } catch (e) {
      if (isClosed) return;

      errorMessage.value = e.toString();

      Get.snackbar(
        'Error',
        'Unable to load equipment details.',
      );
    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }
}
