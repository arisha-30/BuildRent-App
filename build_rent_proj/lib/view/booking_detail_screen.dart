
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/booking_controller.dart';
import '../model/equipment_model.dart';
import '../app/app_theme.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.selectedItem,
  });

  final Equipment selectedItem;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late final BookingController controller;

  Equipment get selectedItem => widget.selectedItem;

  @override
  void initState() {
    super.initState();

    controller = BookingController(
      pricePerDay: selectedItem.pricePerDay,
    );

    controller.onStart();
  }

  @override
  void dispose() {
    controller.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: selectedItem.isNetworkImage
                        ? Image.network(
                            selectedItem.photo,
                            width: 115,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                selectedItem.image,
                                width: 115,
                                height: 90,
                                fit: BoxFit.cover,
                              );
                            },
                          )
                        : Image.asset(
                            selectedItem.image,
                            width: 115,
                            height: 90,
                            fit: BoxFit.cover,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedItem.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${selectedItem.price} / day',
                          style: const TextStyle(
                            fontSize: 17,
                            color: AppColors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              const Text(
                'Select Dates',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(() {
                final isDisabled =
                    controller.isLoading.value ||
                    controller.isSubmitted.value;

                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('Start Date'),
                      subtitle: Text(
                        controller.formatDate(
                          controller.startDate.value,
                        ),
                      ),
                      onTap: isDisabled
                          ? null
                          : () async {
                              final now = DateTime.now();

                              final today = DateTime(
                                now.year,
                                now.month,
                                now.day,
                              );

                              final date = await showDatePicker(
                                context: context,
                                initialDate: controller.startDate.value,
                                firstDate: today,
                                lastDate: DateTime(now.year + 5),
                              );

                              if (date != null && mounted) {
                                controller.updateStartDate(date);
                              }
                            },
                    ),
                    ListTile(
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('End Date'),
                      subtitle: Text(
                        controller.formatDate(
                          controller.endDate.value,
                        ),
                      ),
                      onTap: isDisabled
                          ? null
                          : () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: controller.endDate.value,
                                firstDate: controller.startDate.value,
                                lastDate: DateTime(
                                  DateTime.now().year + 5,
                                ),
                              );

                              if (date != null && mounted) {
                                controller.updateEndDate(date);
                              }
                            },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Rental Duration'),
                        Text(
                          '${controller.duration} Days',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Text('Estimated Total Amount'),
                          const SizedBox(height: 6),
                          Text(
                            Equipment.money(controller.totalAmount),
                            style: const TextStyle(
                              color: AppColors.orange,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 25),
              Obx(
                () => ElevatedButton(
                  onPressed: controller.isLoading.value ||
                          controller.isSubmitted.value
                      ? null
                      : () => controller.confirmBooking(selectedItem),
                  child: controller.isLoading.value
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          controller.isSubmitted.value
                              ? 'Booking Submitted'
                              : 'Confirm Booking',
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => controller.isSubmitted.value
                    ? const Center(
                        child: Text(
                          'Check My Bookings for your booking status.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_user,
                            size: 16,
                            color: AppColors.navy,
                          ),
                          SizedBox(width: 6),
                          Text('Your booking is secure'),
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
