import '../widgets/theme_toggle.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../constants/images.dart';
import '../controllers/signup_controller.dart';
import '../model/account_model.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final controller = SignupController();

  final _focus = List.generate(5, (_) => FocusNode());

  @override
  void initState() {
    super.initState();
    controller.onStart();
  }

  @override
  void dispose() {
    for (final node in _focus) {
      node.dispose();
    }
    controller.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: const [ThemeToggle()]),
    body: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              decoration: const BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Image.asset(Images.craneImage, height: 126),
                  const SizedBox(height: 12),
                  const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: AppColors.lightSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Rent equipment or grow your rental business',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.lightSurface),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'I want to join as',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Obx(
                    () => Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: const Text('Customer'),
                              avatar: const Icon(
                                Icons.person_outline,
                                size: 18,
                              ),
                              selected:
                                  controller.role.value == AccountRole.customer,
                              selectedColor: AppColors.orange.withAlpha(60),
                              onSelected: controller.isLoading.value
                                  ? null
                                  : (_) => controller.role.value =
                                        AccountRole.customer,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: const Text('Vendor'),
                              avatar: const Icon(
                                Icons.storefront_outlined,
                                size: 18,
                              ),
                              selected:
                                  controller.role.value == AccountRole.vendor,
                              selectedColor: AppColors.orange.withAlpha(60),
                              onSelected: controller.isLoading.value
                                  ? null
                                  : (_) => controller.role.value =
                                        AccountRole.vendor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Text(
                      controller.role.value == AccountRole.customer
                          ? 'Find equipment and manage your bookings.'
                          : 'List equipment and manage rental requests.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _field(
                    'First Name',
                    controller.firstNameController,
                    Icons.person_outline,
                    index: 0,
                  ),
                  const SizedBox(height: 15),
                  _field(
                    'Last Name',
                    controller.lastNameController,
                    Icons.person_outline,
                    index: 1,
                  ),
                  const SizedBox(height: 15),
                  _field(
                    'Email Address',
                    controller.emailController,
                    Icons.mail_outline,
                    email: true,
                    index: 2,
                  ),
                  const SizedBox(height: 15),
                  Obx(
                    () => TextField(
                      controller: controller.passwordController,
                      focusNode: _focus[3],
                      textInputAction: TextInputAction.next,
                      onEditingComplete: () => _focus[4].requestFocus(),
                      obscureText: controller.isPasswordHidden.value,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        helperText: 'At least 8 characters',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: controller.togglePassword,
                          icon: Icon(
                            controller.isPasswordHidden.value
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Obx(
                    () => TextField(
                      controller: controller.confirmPasswordController,
                      focusNode: _focus[4],

                      textInputAction: TextInputAction.done,
                      onEditingComplete: () {
                        controller.signup();
                      },
                      obscureText: controller.isConfirmPasswordHidden.value,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        hintText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: controller.toggleConfirmPassword,
                          icon: Icon(
                            controller.isConfirmPasswordHidden.value
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Obx(
                    () => ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null
                          : controller.signup,
                      child: Text(
                        controller.isLoading.value
                            ? 'Creating account…'
                            : 'Create Account',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Already have an account?'),
                      TextButton(
                        onPressed: () => Get.offAll(() => LoginScreen()),
                        child: const Text('Login'),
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

  Widget _field(
    String label,
    TextEditingController c,
    IconData icon, {
    bool email = false,
    required int index,
  }) => TextField(
    controller: c,
    focusNode: _focus[index],
    textInputAction: TextInputAction.next,
    onEditingComplete: () => _focus[index + 1].requestFocus(),
    keyboardType: email ? TextInputType.emailAddress : TextInputType.name,
    textCapitalization: email
        ? TextCapitalization.none
        : TextCapitalization.words,
    decoration: InputDecoration(hintText: label, prefixIcon: Icon(icon)),
  );
}
