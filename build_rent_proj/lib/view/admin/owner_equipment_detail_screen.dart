
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../controllers/admin_controller.dart';
import 'admin_widgets.dart';
import 'equipment_form_screen.dart';
import 'availability_screen.dart';

class OwnerEquipmentDetailScreen extends StatefulWidget {
  const OwnerEquipmentDetailScreen({
    super.key,
    required this.equipmentId,
  });

  final String equipmentId;

  @override
  State<OwnerEquipmentDetailScreen> createState() =>
      _OwnerEquipmentDetailScreenState();
}

class _OwnerEquipmentDetailScreenState
    extends State<OwnerEquipmentDetailScreen> {
  final controller = Get.find<AdminController>();

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  @override
  void initState() {
    super.initState();
    fetchDetails();
  }

  Future<void> fetchDetails() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      await controller.fetchEquipmentDetails(widget.equipmentId);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment Details'),
        actions: [
          IconButton(
            onPressed: fetchDetails,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Obx(() {
        if (isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (errorMessage.value.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    errorMessage.value,
                    textAlign: TextAlign.center,
                  ),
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

        final equipment = controller.findEquipment(widget.equipmentId);

        if (equipment == null) {
          return const Center(
            child: Text('Equipment not found'),
          );
        }

        final busy = controller.busyEquipment.contains(equipment.id);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: equipment.isNetworkImage
                  ? Image.network(
                      equipment.photo,
                      width: double.infinity,
                      height: 240,
                      fit: BoxFit.cover,
                      webHtmlElementStrategy:
                          WebHtmlElementStrategy.fallback,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox(
                          height: 240,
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
                      equipment.image,
                      width: double.infinity,
                      height: 240,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(height: 20),
            Text(
              equipment.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('${equipment.category} • ${equipment.location}'),
            const SizedBox(height: 16),
            AdminPanel(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available for booking'),
                    value: equipment.available,
                    onChanged: busy
                        ? null
                        : (v) =>
                            controller.toggleAvailability(equipment, v),
                  ),
                  const Divider(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${equipment.price} / day',
                          style: const TextStyle(
                            color: AppColors.orange,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => Get.to(
                                () => EquipmentFormScreen(
                                  item: equipment,
                                ),
                              ),
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Text(
              'Description',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(equipment.description),
            const SizedBox(height: 16),
            AdminPanel(
              child: Text(
                'Condition: ${equipment.condition}\n'
                'Location: ${equipment.location}',
              ),
            ),
            ElevatedButton.icon(
              onPressed: busy
                  ? null
                  : () => Get.to(
                      () => AvailabilityScreen(
                        equipmentId: equipment.id,
                      ),
                    ),
              icon: const Icon(Icons.calendar_month),
              label: const Text('Manage Availability'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => Get.to(
                      () => EquipmentFormScreen(
                        item: equipment,
                      ),
                    ),
              child: const Text('Edit Equipment'),
            ),
          ],
        );
      }),
    );
  }
}
