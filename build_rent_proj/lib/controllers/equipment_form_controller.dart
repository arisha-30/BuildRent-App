
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/equipment_model.dart';
import 'admin_controller.dart';
import 'auth_controller.dart';

class EquipmentFormController extends GetxController {
  EquipmentFormController(this.original) {
    name.text = original?.name ?? '';
    price.text = original?.pricePerDay.toString() ?? '';
    description.text = original?.description ?? '';
    location.text = original?.location ?? 'Karachi';

    category.value = original?.category ?? categories.first;

    imageUrl.text = original?.isNetworkImage == true
        ? original!.photo
        : '';

    photo.value = imageUrl.text;
    condition.value = original?.condition ?? 'Good';
    available.value = original?.available ?? true;
  }

  static const categories = [
    'Excavators',
    'Drills',
    'Concrete Mixers',
    'Scaffolding',
    'Welding Machines',
    'Safety Gear',
    'Cranes',
  ];

  final Equipment? original;

  final formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final price = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  final imageUrl = TextEditingController();

  final category = 'Excavators'.obs;
  final photo = ''.obs;
  final condition = 'Good'.obs;

  final available = true.obs;
  final saving = false.obs;
  final submitted = false.obs;

  bool isValidImageUrl(String value) {
    final url = value.trim();
    final uri = Uri.tryParse(url);

    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        url.length <= 2048;
  }

  Future<void> save() async {
    if (saving.value ||
        submitted.value ||
        formKey.currentState?.validate() != true) {
      return;
    }

    final admin = Get.find<AdminController>();
    final auth = AuthController.instance;
    final version = auth.sessionVersion;

    saving.value = true;

    try {
      await admin.saveEquipment(
        id: original?.id,
        data: {
          'name': name.text.trim(),
          'imageUrl': imageUrl.text.trim(),
          'category': category.value,
          'description': description.text.trim(),
          'location': location.text.trim(),
          'condition': condition.value,
          'pricePerDay': int.parse(price.text.trim()),
          'available': available.value,
        },
      );

      if (isClosed || version != auth.sessionVersion) {
        return;
      }

      submitted.value = true;

      Get.back();

      Get.snackbar(
        'Equipment saved',
        original == null
            ? 'New equipment added successfully.'
            : 'Equipment updated successfully.',
      );
    } on TimeoutException {
      if (isClosed || version != auth.sessionVersion) {
        return;
      }

      Get.snackbar(
        'Request timed out',
        'Check your equipment list before saving again.',
      );
    } catch (e) {
      if (isClosed || version != auth.sessionVersion) {
        return;
      }

      Get.snackbar(
        'Unable to save equipment',
        admin.cleanError(e),
      );
    } finally {
      if (!isClosed) {
        saving.value = false;
      }
    }
  }

  @override
  void onClose() {
    name.dispose();
    price.dispose();
    description.dispose();
    location.dispose();
    imageUrl.dispose();
    super.onClose();
  }
}
