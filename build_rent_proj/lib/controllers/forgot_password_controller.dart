
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../view/login_screen.dart';

class ForgotPasswordController extends GetxController {
  final emailController = TextEditingController();
  final otpController = TextEditingController();

  final String otp = '123456';

  bool validateEmail() {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      Get.snackbar(
        'Missing Email',
        'Please enter your email address.',
      );
      return false;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Invalid Email',
        'Please enter a valid email address.',
      );
      return false;
    }

    otpController.clear();
    return true;
  }

  void verifyOtp() {
    final enteredOtp = otpController.text.trim();

    if (enteredOtp.isEmpty) {
      Get.snackbar(
        'Missing OTP',
        'Please enter your OTP.',
      );
      return;
    }

    if (enteredOtp.length != 6) {
      Get.snackbar(
        'Invalid OTP',
        'OTP must contain 6 digits.',
      );
      return;
    }

    if (enteredOtp != otp) {
      Get.snackbar(
        'Invalid OTP',
        'Incorrect OTP. Please try again.',
      );
      return;
    }

    emailController.clear();
    otpController.clear();

    Get.offAll(() => const LoginScreen());

    Get.snackbar(
      'Verification Successful',
      'Demo OTP verified. Please sign in with your password.',
    );
  }

  void resendOtp() {
    otpController.clear();

    Get.snackbar(
      'Demo OTP',
      'Your demo OTP is $otp.',
    );
  }

  @override
  void onClose() {
    emailController.dispose();
    otpController.dispose();
    super.onClose();
  }
}
