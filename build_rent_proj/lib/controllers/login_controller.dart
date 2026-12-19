import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../view/bottom_navigation_bar.dart';
import '../view/admin/admin_shell.dart';
import '../view/signup_screen.dart';
import '../view/forgot_password_screen.dart';
import 'auth_controller.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  void togglePassword() {
    isPasswordHidden.toggle();
  }

  void clearFields() {
    emailController.clear();
    passwordController.clear();
    isPasswordHidden.value = true;
  }

  void forgotPassword() {
    clearFields();
    Get.to(() => const ForgotPasswordScreen());
  }

  void newAccount() {
    clearFields();
    Get.to(() => SignupScreen());
  }

  Future<void> login() async {
    if (isLoading.value) return;

    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      Get.snackbar(
        'Missing information',
        'Please enter your email and password.',
      );
      return;
    }

    isLoading.value = true;

    final auth = AuthController.instance;

    final success = await auth.authenticate(
      emailController.text,
      passwordController.text,
    );

    if (isClosed) return;

    isLoading.value = false;

    if (!success) {
      Get.snackbar('Unable to sign in', auth.error.value);
      return;
    }

    clearFields();

    Get.offAll(
      () => auth.isVendor
          ? const AdminShell()
          : const Bottomnavigationbar(),
    );
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}