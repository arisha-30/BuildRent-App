
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/home_controller.dart';
import '../controllers/equipment_form_controller.dart';
import '../widgets/equipment_card.dart';

class AllEquipmentScreen extends StatelessWidget {
  AllEquipmentScreen({super.key});

  final controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Equipment'),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.lightSurface,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextFormField(
              initialValue: controller.search.value,
              onChanged: (v) => controller.search.value = v,
              decoration: const InputDecoration(
                hintText: 'Search equipment',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: Obx(
              () => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  padding: const EdgeInsets.symmetric(horizontal: 12),
  child: Row(
    children: [
      for (final category in [
        'All',
        ...EquipmentFormController.categories,
      ])
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(category),
            selected: controller.category.value == category,
            onSelected: (_) =>
                controller.category.value = category,
          ),
        ),
    ],
  ),
),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (controller.errorMessage.value.isNotEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Unable to load equipment'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: controller.fetchEquipment,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final items = controller.equipment;

              if (items.isEmpty) {
                return const Center(
                  child: Text('No equipment matches your search.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) => EquipmentCard(
                  key: ValueKey(items[index].id),
                  item: items[index],
                  controller: controller,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
