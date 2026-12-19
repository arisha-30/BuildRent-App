
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/availability_controller.dart';

class EquipmentCalendar extends StatefulWidget {
  const EquipmentCalendar({
    super.key,
    required this.equipmentId,
    this.controller,
  });

  final String equipmentId;

  final AvailabilityController? controller;

  @override
  State<EquipmentCalendar> createState() =>
      _EquipmentCalendarState();
}

class _EquipmentCalendarState
    extends State<EquipmentCalendar> {

  late final AvailabilityController c;

  @override
  void initState() {
    super.initState();

    c = widget.controller ??
        AvailabilityController(
          widget.equipmentId,
        );

    if (widget.controller == null) {
      c.loadAvailability();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      c.onClose();
    }

    super.dispose();
  }

  // ================= BLOCK / UNBLOCK DATE =================

  Future<void> toggleSelected() async {
    final date = c.selected.value;

    final state = c.status(date);

    if (state == 'Booked') {
      return;
    }

    if (state == 'Blocked') {
      final block = c.findBlock(date);

      if (block == null) return;

      final confirm = await Get.dialog<bool>(
        AlertDialog(
          title: const Text(
            'Unblock date range?',
          ),

          content: Text(
            'This will unblock all dates from '
            '${block['startDate']} to '
            '${block['endDate']}.',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Get.back(result: false),

              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () =>
                  Get.back(result: true),

              child: const Text('Unblock'),
            ),
          ],
        ),
      );

      if (confirm == true && mounted) {
        await c.unblock(
          block['id'].toString(),
        );
      }

    } else {
      await c.blockDates(
        date,
        date,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (c.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (c.errorMessage.value.isNotEmpty) {
        return Column(
          children: [
            Text(c.errorMessage.value),

            ElevatedButton(
              onPressed: c.loadAvailability,
              child: const Text('Retry'),
            ),
          ],
        );
      }

      final month = c.month.value;

      final offset = month.weekday - 1;

      final days = DateTime(
        month.year,
        month.month + 1,
        0,
      ).day;

      final selected = c.selected.value;

      final status = c.status(selected);

      final busy = c.saving.value;

      final today = AvailabilityController.day(
        DateTime.now(),
      );

      final selectedPast = selected.isBefore(today);

      // Calculate statuses inside Obx
      final dateStatuses = List.generate(
        days,

        (index) => c.status(
          DateTime(
            month.year,
            month.month,
            index + 1,
          ),
        ),
      );

      return Column(
        children: [
          // Month navigation
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',

                onPressed: busy
                    ? null
                    : () => c.moveMonth(-1),

                icon: const Icon(
                  Icons.chevron_left,
                ),
              ),

              Expanded(
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatMonthYear(month),

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              IconButton(
                tooltip: 'Next month',

                onPressed: busy
                    ? null
                    : () => c.moveMonth(1),

                icon: const Icon(
                  Icons.chevron_right,
                ),
              ),
            ],
          ),

          // Week days
          Row(
            children: [
              for (final label in [
                'M',
                'T',
                'W',
                'T',
                'F',
                'S',
                'S',
              ])
                Expanded(
                  child: Text(
                    label,

                    textAlign: TextAlign.center,

                    style: Theme.of(context)
                        .textTheme
                        .labelSmall,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Calendar dates
          GridView.builder(
            shrinkWrap: true,

            physics:
                const NeverScrollableScrollPhysics(),

            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),

            itemCount: offset + days,

            itemBuilder: (context, index) {
              if (index < offset) {
                return const SizedBox.shrink();
              }

              final date = DateTime(
                month.year,
                month.month,
                index - offset + 1,
              );

              final state =
                  dateStatuses[index - offset];

              final color = state == 'Booked'
                  ? AppColors.active
                  : state == 'Blocked'
                      ? AppColors.error
                      : AppColors.success;

              final past = date.isBefore(today);

              return InkWell(
                onTap: past || busy
                    ? null
                    : () =>
                        c.selected.value = date,

                borderRadius:
                    BorderRadius.circular(8),

                child: Container(
                  decoration: BoxDecoration(
                    color: selected == date
                        ? AppColors.orange
                            .withAlpha(50)
                        : null,

                    borderRadius:
                        BorderRadius.circular(8),

                    border: selected == date
                        ? Border.all(
                            color: AppColors.orange,
                          )
                        : null,
                  ),

                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [
                      Text(
                        '${date.day}',

                        style: TextStyle(
                          fontSize: 12,

                          color: past
                              ? Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurface,
                        ),
                      ),

                      if (!past)
                        Container(
                          width: 5,
                          height: 5,

                          margin:
                              const EdgeInsets.only(
                                top: 3,
                              ),

                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Calendar legend
          Wrap(
            spacing: 12,

            children: [
              _legend(
                'Available',
                AppColors.success,
              ),

              _legend(
                'Booked',
                AppColors.active,
              ),

              _legend(
                'Blocked',
                AppColors.error,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Selected date information
          Text(
            '${AvailabilityController.dateKey(selected)}'
            ' • ${selectedPast ? 'Past date' : status}',
          ),

          const SizedBox(height: 8),

          // Block or unblock
          OutlinedButton(
            onPressed: busy ||
                    selectedPast ||
                    status == 'Booked'
                ? null
                : toggleSelected,

            child: Text(
              status == 'Blocked'
                  ? 'Unblock Date Range'
                  : 'Block Selected Date',
            ),
          ),
        ],
      );
    });
  }

  Widget _legend(
    String text,
    Color color,
  ) => Row(
    mainAxisSize: MainAxisSize.min,

    children: [
      Icon(
        Icons.circle,
        color: color,
        size: 8,
      ),

      const SizedBox(width: 4),

      Text(
        text,

        style: const TextStyle(
          fontSize: 10,
        ),
      ),
    ],
  );
}
