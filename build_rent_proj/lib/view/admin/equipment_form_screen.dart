
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constants/app_colors.dart';
import '../../controllers/equipment_form_controller.dart';
import '../../model/equipment_model.dart';

class EquipmentFormScreen extends StatefulWidget {
  const EquipmentFormScreen({
    super.key,
    this.item,
  });

  final Equipment? item;

  @override
  State<EquipmentFormScreen> createState() =>
      _EquipmentFormScreenState();
}

class _EquipmentFormScreenState extends State<EquipmentFormScreen> {
  late final EquipmentFormController controller;

  @override
  void initState() {
    super.initState();
    controller = EquipmentFormController(widget.item);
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
        title: Text(
          widget.item == null ? 'Add Equipment' : 'Edit Equipment',
        ),
      ),
      body: Obx(() {
        final saving = controller.saving.value;
        final url = controller.photo.value;

        return PopScope(
          canPop: !saving,
          child: Form(
            key: controller.formKey,
            child: AbsorbPointer(
              absorbing: saving,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _field('Equipment name', controller.name),
                  const SizedBox(height: 16),
                  const Text('Category'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in EquipmentFormController.categories)
                        ChoiceChip(
                          label: Text(value),
                          selected: controller.category.value == value,
                          onSelected: (_) =>
                              controller.category.value = value,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _field(
                    'Description',
                    controller.description,
                    lines: 3,
                    maxLength: 5000,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: controller.price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price per day (Rs.)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) {
                      final price = int.tryParse(v?.trim() ?? '');

                      if (price == null || price <= 0 || price > 1000000) {
                        return 'Enter a price between 1 and 1,000,000';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _field('Location', controller.location),
                  const SizedBox(height: 16),
                  const Text('Condition'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in ['Excellent', 'Good', 'Fair'])
                        ChoiceChip(
                          label: Text(value),
                          selected: controller.condition.value == value,
                          onSelected: (_) =>
                              controller.condition.value = value,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Equipment photo',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: controller.imageUrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Equipment Image URL',
                      hintText: 'https://...',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    onChanged: (value) =>
                        controller.photo.value = value.trim(),
                    validator: (value) {
                      if (!controller.isValidImageUrl(value ?? '')) {
                        return 'Enter a valid HTTPS image URL';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  if (!controller.isValidImageUrl(url))
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined, size: 42),
                          SizedBox(height: 8),
                          Text('Equipment image preview'),
                        ],
                      ),
                    )
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        url,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(
                            height: 160,
                            child: Center(
                              child: Text(
                                'Unable to load image preview',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available for booking'),
                    subtitle: const Text(
                      'Customers can request available equipment.',
                    ),
                    activeThumbColor: AppColors.orange,
                    value: controller.available.value,
                    onChanged: (v) =>
                        controller.available.value = v,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: saving || controller.submitted.value
                        ? null
                        : controller.save,
                    child: saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Save Equipment'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int lines = 1,
    int maxLength = 120,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: lines,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
      ),
      validator: (v) =>
          v == null || v.trim().isEmpty
              ? '$label is required'
              : null,
    );
  }
}
