
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/equipment_model.dart';
import '../controllers/equipment_detail_controller.dart';
import '../app/app_theme.dart';
import 'booking_detail_screen.dart';

class EquipmentDetailScreen extends StatelessWidget {
  EquipmentDetailScreen({
    super.key,
    required this.selectedItem,
  });

  final Equipment selectedItem;

  late final controller = Get.put(
    EquipmentDetailController(selectedItem),
    tag: selectedItem.id,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value ||
              controller.errorMessage.value.isNotEmpty) {
            return Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: controller.isLoading.value
                        ? const CircularProgressIndicator()
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Unable to load equipment details',
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: controller.fetchEquipmentDetails,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            );
          }

          final selectedItem =
              controller.equipment.value ?? this.selectedItem;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    selectedItem.isNetworkImage
                        ? Image.network(
                            selectedItem.photo,
                            height: 230,
                            width: double.infinity,
                            fit: BoxFit.cover,
                           
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                selectedItem.image,
                                height: 230,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              );
                            },
                          )
                        : Image.asset(
                            selectedItem.image,
                            height: 230,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: IconButton(
                        onPressed: Get.back,
                        icon: const Icon(Icons.arrow_back),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.lightSurface,
                          foregroundColor: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedItem.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 5),
                      if (selectedItem.rating.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              color: AppColors.pending,
                              size: 18,
                            ),
                            const SizedBox(width: 5),
                            Text(selectedItem.rating),
                          ],
                        )
                      else
                        const Text('Not rated yet'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            selectedItem.price,
                            style: const TextStyle(
                              color: AppColors.orange,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(' / day'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          selectedItem.available
                              ? 'Available'
                              : 'Unavailable',
                          style: TextStyle(
                            color: selectedItem.available
                                ? AppColors.success
                                : AppColors.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(selectedItem.description),
                      const SizedBox(height: 20),
                      const Text(
                        'Equipment Information',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.category_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Category: ${selectedItem.category}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Location: ${selectedItem.location}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.build_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Condition: ${selectedItem.condition}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.storefront_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.vendorName.value.isEmpty
                                  ? 'Vendor: Not available'
                                  : 'Vendor: ${controller.vendorName.value}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: !selectedItem.available
                            ? null

                            : () => Get.to(
                              
                                () => BookingScreen(
                                  selectedItem: selectedItem,
                                ),
                              ),
                        child: const Text('Book Now'),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
