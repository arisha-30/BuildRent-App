
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../model/booking_model.dart';
import '../../model/equipment_model.dart';
import 'request_detail_screen.dart';

String rentalDate(DateTime date) =>
    '${date.day}/${date.month}/${date.year}';

class AdminPanel extends StatelessWidget {
  const AdminPanel({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.surfaceContainerHighest,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Confirmed' || 'Completed' || 'Available' => AppColors.success,
      'Rejected' || 'Cancelled' || 'Unavailable' => AppColors.error,
      'Active' => AppColors.active,
      _ => AppColors.pending,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class FilterChips extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(
                right: 8,
                bottom: 12,
              ),
              child: ChoiceChip(
                label: Text(item),
                selected: selected == item,
                selectedColor: AppColors.orange.withAlpha(70),
                onSelected: (_) => onSelected(item),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminBookingCard extends StatelessWidget {
  const AdminBookingCard(
    this.booking, {
    super.key,
    this.detailsEnabled = true,
  });

  final Booking booking;
  final bool detailsEnabled;

  @override
  Widget build(BuildContext context) {
    final equipment = booking.equipment;

    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: equipment.isNetworkImage
                    ? Image.network(
                        equipment.photo,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        webHtmlElementStrategy:
                            WebHtmlElementStrategy.fallback,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(
                            width: 76,
                            height: 76,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 35,
                              ),
                            ),
                          );
                        },
                      )
                    : Image.asset(
                        equipment.image,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      equipment.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      booking.customerEmail,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 5),
                    StatusBadge(booking.status),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${rentalDate(booking.startDate)} – '
            '${rentalDate(booking.endDate)}',
          ),
          const SizedBox(height: 6),
          Text(
            Equipment.money(booking.totalAmount),
            style: const TextStyle(
              color: AppColors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: detailsEnabled
                  ? () => Get.to(
                      () => RequestDetailScreen(
                        bookingId: booking.id,
                      ),
                    )
                  : null,
              child: Text(
                booking.status == 'Pending'
                    ? 'Review Request'
                    : 'View Details',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
