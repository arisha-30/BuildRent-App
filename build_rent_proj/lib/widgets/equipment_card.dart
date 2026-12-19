
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/home_controller.dart';
import '../model/equipment_model.dart';
import '../view/equipment_detail_screen.dart';

class EquipmentCard extends StatelessWidget {
  const EquipmentCard({
    super.key,
    required this.item,
    required this.controller,
  });

  final Equipment item;
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(
          () => EquipmentDetailScreen(selectedItem: item),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [

                  // Equipment image from API
                  item.isNetworkImage
                      ? Image.network(
                          item.photo,
                          width: double.infinity,
                          height: 150,
                          fit: BoxFit.cover,
                          loadingBuilder: (
                            context,
                            child,
                            progress,
                          ) {
                            if (progress == null) {
                              return child;
                            }

                            return const SizedBox(
                              width: double.infinity,
                              height: 150,
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Image.asset(
                              item.image,
                              width: double.infinity,
                              height: 150,
                              fit: BoxFit.cover,
                            );
                          },
                        )
                      : Image.asset(
                          item.image,
                          width: double.infinity,
                          height: 150,
                          fit: BoxFit.cover,
                        ),

                  // Favorite button
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Obx(() {
                      final saved = controller.isSaved(item);

                      return IconButton(
                        tooltip: saved
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        onPressed: () =>
                            controller.toggleFavorite(item),
                        icon: CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.lightSurface,
                          child: Icon(
                            saved
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 18,
                            color: saved
                                ? AppColors.error
                                : AppColors.navy,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Equipment name
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface,
                      ),
                    ),

                    // Equipment rating
                    if (item.rating.isNotEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 18,
                            color: AppColors.pending,
                          ),
                          const SizedBox(width: 4),
                          Text(item.rating),
                        ],
                      )
                    else
                      const Text('Not rated yet'),

                    const SizedBox(height: 6),

                    Row(
                      children: [

                        // Equipment price
                        Expanded(
                          child: Text(
                            '${item.price} / day',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface,
                            ),
                          ),
                        ),

                        // Equipment availability
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (item.available
                                    ? AppColors.success
                                    : AppColors.error)
                                .withAlpha(25),
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.available
                                ? 'Available'
                                : 'Unavailable',
                            style: TextStyle(
                              color: item.available
                                  ? AppColors.success
                                  : AppColors.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
