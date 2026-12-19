
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/availability_controller.dart';
import '../../widgets/equipment_calendar.dart';
import 'admin_widgets.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({
    super.key,
    required this.equipmentId,
  });

  final String equipmentId;

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  late final AvailabilityController controller;

  @override
  void initState() {
    super.initState();
    controller = AvailabilityController(widget.equipmentId);
    controller.loadAvailability();
  }

  @override
  void dispose() {
    controller.onClose();
    super.dispose();
  }

  Future<void> selectDateRange() async {
    final today = AvailabilityController.day(DateTime.now());

    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(
        today.year + 5,
        today.month,
        today.day,
      ),
      helpText: 'Select dates to block',
    );

    if (range == null || !mounted) return;

    await controller.blockDates(range.start, range.end);
  }

  Future<void> confirmUnblock(Map<String, dynamic> block) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Unblock date range?'),
        content: Text(
          'All dates from ${block['startDate']} '
          'to ${block['endDate']} will be unblocked.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await controller.unblock(block['id'].toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment Availability'),
        actions: [
          Obx(
            () => IconButton(
              onPressed: controller.saving.value ||
                      controller.isLoading.value
                  ? null
                  : controller.loadAvailability,
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (controller.errorMessage.value.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: controller.loadAvailability,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final equipment = controller.equipment.value;

        if (equipment == null) {
          return const Center(
            child: Text('Equipment not found'),
          );
        }

        final busy = controller.saving.value;

        return RefreshIndicator(
          onRefresh: () async {
            if (!controller.saving.value) {
              await controller.loadAvailability();
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              AdminPanel(
                child: ListTile(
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
                  title: Text(equipment.name),
                  subtitle: Text(
                    equipment.available
                        ? 'Available for requests'
                        : 'Unavailable for requests',
                  ),
                ),
              ),
              if (!equipment.available)
                const AdminPanel(
                  child: Text(
                    'Equipment availability is currently OFF. '
                    'Customers cannot create new bookings '
                    'even on unblocked dates.',
                  ),
                ),
              AdminPanel(
                child: EquipmentCalendar(
                  equipmentId: widget.equipmentId,
                  controller: controller,
                ),
              ),
              ElevatedButton.icon(
                onPressed: busy ? null : selectDateRange,
                icon: const Icon(Icons.event_busy),
                label: const Text('Block Dates'),
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
              const SizedBox(height: 24),
              const Text(
                'Blocked by you',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (controller.blocks.isEmpty)
                const AdminPanel(
                  child: Text('No blocked dates.'),
                ),
              ...controller.blocks.map(
                (block) => AdminPanel(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              block['startDate'] == block['endDate']
                                  ? '${block['startDate']}'
                                  : '${block['startDate']} to ${block['endDate']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const StatusBadge('Blocked'),
                            if ((block['reason'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(block['reason'].toString()),
                            ],
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => confirmUnblock(block),
                        child: const Text('Unblock'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Approved rentals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (controller.rentals.isEmpty)
                const AdminPanel(
                  child: Text('No approved rentals.'),
                ),
              ...controller.rentals.map(
                AdminBookingCard.new,
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      }),
    );
  }
}
