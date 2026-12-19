
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/images.dart';
import '../constants/app_colors.dart';
import '../controllers/home_controller.dart';
import '../widgets/theme_toggle.dart';
import '../widgets/equipment_card.dart';
import 'all_equipment_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller = Get.put(HomeController());

    const categoryRows = [
      [
        (name: 'Excavators', image: Images.category_0),
        (name: 'Drills', image: Images.category_1),
        (name: 'Concrete Mixers', image: Images.category_2),
      ],
      [
        (name: 'Scaffolding', image: Images.category_3),
        (name: 'Welding Machines', image: Images.category_4),
        (name: 'Safety Gear', image: Images.category_5),
      ],
    ];

    return Scaffold(
      body: SafeArea(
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

          return ListView.builder(
            itemCount: items.length + 1,
            itemBuilder: (context, index) {
              if (index > 0) {
                final item = items[index - 1];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: EquipmentCard(
                    key: ValueKey(item.id),
                    item: item,
                    controller: controller,
                  ),
                );
              }

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(15, 14, 15, 8),
                    decoration: const BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(22),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: AppColors.lightSurface,
                            ),
                            Obx(
                              () => DropdownButton<String>(
                                value: controller.selectedCity.value,
                                dropdownColor: AppColors.navy,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: AppColors.lightSurface,
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.lightSurface,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Karachi',
                                    child: Text('Karachi'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Lahore',
                                    child: Text('Lahore'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Islamabad',
                                    child: Text('Islamabad'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Peshawar',
                                    child: Text('Peshawar'),
                                  ),
                                ],
                                onChanged: (city) {
                                  if (city != null) {
                                    controller.selectedCity.value = city;
                                  }
                                },
                              ),
                            ),
                            const Spacer(),
                            const ThemeToggle(
                              color: AppColors.lightSurface,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: colors.surfaceContainerHighest,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  onSubmitted: (value) {
                                    controller.search.value = value;
                                    Get.to(() => AllEquipmentScreen());
                                  },
                                  textInputAction: TextInputAction.search,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Search for equipment',
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        Container(
                          width: double.infinity,
                          height: 180,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: const DecorationImage(
                              image: AssetImage(Images.excavatorImage),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.navy,
                                  AppColors.navy.withAlpha(0),
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Rent Construction\nEquipment\nEasily!',
                                  style: TextStyle(
                                    fontSize: 22,
                                    height: 1.18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.lightSurface,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: 110,
                                  height: 36,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      controller.search.value = '';
                                      controller.category.value = 'All';
                                      Get.to(() => AllEquipmentScreen());
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.orange,
                                      foregroundColor: AppColors.navy,
                                      padding: EdgeInsets.zero,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                    ),
                                    child: const Text(
                                      'Book Now →',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Categories',
                                style: TextStyle(
                                  fontSize: 22,
                                  height: 1.18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () =>
                                  Get.to(() => AllEquipmentScreen()),
                              child: Text(
                                'See All →',
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.18,
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final row in categoryRows)
                          Row(
                            children: [
                              for (final category in row)
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      controller.category.value = category.name;
                                      controller.search.value = '';
                                      Get.to(() => AllEquipmentScreen());
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.all(3),
                                      height: 104,
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Image.asset(
                                            category.image,
                                            height: 40,
                                            width: 48,
                                            fit: BoxFit.contain,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            category.name,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 14,
                                              height: 1.18,
                                              fontWeight: FontWeight.w700,
                                              color: colors.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 15),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Popular Equipments',
                            style: TextStyle(
                              fontSize: 21,
                              height: 1.18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('No equipment found'),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        }),
      ),
    );
  }
}
