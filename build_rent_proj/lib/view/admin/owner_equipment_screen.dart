
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../controllers/admin_controller.dart';
import 'admin_widgets.dart';
import 'equipment_form_screen.dart';
import 'owner_equipment_detail_screen.dart';

class OwnerEquipmentScreen extends StatelessWidget {
  const OwnerEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return Obx(() {
      if (controller.isEquipmentLoading.value) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (controller.equipmentError.value.isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  controller.equipmentError.value,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: controller.fetchVendorEquipment,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: controller.fetchVendorEquipment,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            ...controller.vendorEquipment.map(
              (equipment) => AdminPanel(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: equipment.isNetworkImage
                            ? Image.network(
                                equipment.photo,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                webHtmlElementStrategy:
                                    WebHtmlElementStrategy.fallback,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.broken_image_outlined,
                                    size: 40,
                                  );
                                },
                              )
                            : Image.asset(
                                equipment.image,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                      ),
                      title: Text(
                        equipment.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${equipment.price} / day\n${equipment.category}',
                      ),
                      isThreeLine: true,
                      onTap: () => Get.to(
                        () => OwnerEquipmentDetailScreen(
                          equipmentId: equipment.id,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: StatusBadge(
                            equipment.available
                                ? 'Available'
                                : 'Unavailable',
                          ),
                        ),
                        Switch(
                          value: equipment.available,
                          activeThumbColor: AppColors.orange,
                          onChanged: controller.busyEquipment
                                  .contains(equipment.id)
                              ? null
                              : (v) =>
                                  controller.toggleAvailability(equipment, v),
                        ),
                        IconButton(
                          tooltip: 'Edit equipment',
                          onPressed: () => Get.to(
                            () => EquipmentFormScreen(item: equipment),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (controller.vendorEquipment.isEmpty)
              const AdminPanel(
                child: Text(
                  'Add your first equipment to start accepting requests.',
                ),
              ),
            ElevatedButton.icon(
              onPressed: () => Get.to(
                () => const EquipmentFormScreen(),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add New Equipment'),
            ),
          ],
        ),
      );
    });
  }
}
