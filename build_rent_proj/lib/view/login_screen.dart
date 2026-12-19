
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/images.dart';
import '../constants/app_colors.dart';
import '../controllers/login_controller.dart';
import '../widgets/theme_toggle.dart';
import '../widgets/app_back_scope.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

final controller = LoginController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    controller.onStart();
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _passwordFocus.dispose();
    controller.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AppBackScope(
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.lightSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          actions: const [ThemeToggle()],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    24, 10, 24, 20,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        Images.craneImage,
                        height: 126,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Welcome Back!',
                        style: TextStyle(
                          fontSize: 23,
                          height: 1.18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.lightSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Login to continue',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.18,
                          fontWeight: FontWeight.w500,
                          color: AppColors.lightSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TextField(
                        controller: controller.emailController,
                        focusNode: _emailFocus,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onEditingComplete: () =>
                            _passwordFocus.requestFocus(),
                        decoration: const InputDecoration(
                          hintText: 'Email Address',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Obx(
                        () => TextField(
                          controller: controller.passwordController,
                          focusNode: _passwordFocus,
                          textInputAction: TextInputAction.done,
onEditingComplete: () => controller.login(),
                          obscureText: controller.isPasswordHidden.value,
                          decoration: InputDecoration(
                            hintText: 'Password',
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
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: controller.forgotPassword,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Obx(
                        () => ElevatedButton(
                          onPressed: controller.isLoading.value
                              ? null
                              : controller.login,
                          child: Text(
                            controller.isLoading.value
                                ? 'Signing in…'
                                : 'Login',
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton(
                        onPressed: controller.newAccount,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          backgroundColor: colors.surface,
                          side: const BorderSide(
                            color: AppColors.orange,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(
                          'Create New Account',
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.18,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
