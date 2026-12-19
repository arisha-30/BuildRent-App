// import 'package:flutter/material.dart';
// import 'package:get/get.dart';

// import '../model/account_model.dart';
// import '../view/login_screen.dart';
// import 'auth_controller.dart';

// class SignupController extends GetxController {
//   final isPasswordHidden = true.obs;
//   final isConfirmPasswordHidden = true.obs;
//   final isLoading = false.obs;

//   final role = AccountRole.customer.obs;

//   final firstNameController = TextEditingController();
//   final lastNameController = TextEditingController();
//   final emailController = TextEditingController();
//   final passwordController = TextEditingController();
//   final confirmPasswordController = TextEditingController();

//   void togglePassword() {
//     isPasswordHidden.toggle();
//   }

//   void toggleConfirmPassword() {
//     isConfirmPasswordHidden.toggle();
//   }

//   Future<void> signup() async {
//     if (isLoading.value) return;

//     final firstName = firstNameController.text.trim();
//     final lastName = lastNameController.text.trim();
//     final email = emailController.text.trim();
//     final password = passwordController.text;
//     final confirmPassword = confirmPasswordController.text;

//     if (firstName.isEmpty || lastName.isEmpty) {
//       Get.snackbar(
//         'Missing information',
//         'Please enter your first and last name.',
//       );
//       return;
//     }

//     if (!GetUtils.isEmail(email)) {
//       Get.snackbar(
//         'Invalid email',
//         'Please enter a valid email address.',
//       );
//       return;
//     }

//     if (password.length < 8) {
//       Get.snackbar(
//         'Invalid password',
//         'Password must contain at least 8 characters.',
//       );
//       return;
//     }

//     if (password != confirmPassword) {
//       Get.snackbar(
//         'Password mismatch',
//         'Passwords do not match.',
//       );
//       return;
//     }

//     isLoading.value = true;

//     try {
//       final account = await AuthController.instance.register(
//         firstName: firstName,
//         lastName: lastName,
//         email: email,
//         password: password,
//         role: role.value,
//       );

//       if (isClosed) return;

//       Get.offAll(() => const LoginScreen());

//       Get.snackbar(
//         'Account created',
//         'Your ${account.role.name} account is ready. Please sign in.',
//       );
//     } on AuthException catch (e) {
//       if (isClosed) return;

//       Get.snackbar('Unable to create account', e.message);
//     } catch (_) {
//       if (isClosed) return;

//       Get.snackbar('Unable to create account', 'Please try again.');
//     } finally {
//       if (!isClosed) {
//         isLoading.value = false;
//       }
//     }
//   }

//   @override
//   void onClose() {
//     firstNameController.dispose();
//     lastNameController.dispose();
//     emailController.dispose();
//     passwordController.dispose();
//     confirmPasswordController.dispose();
//     super.onClose();
//   }
// }




import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/account_model.dart';
import '../view/login_screen.dart';

import 'auth_controller.dart';

class SignupController extends GetxController {
  final isPasswordHidden = true.obs;
  final isConfirmPasswordHidden = true.obs;
  final isLoading = false.obs;

  final role = AccountRole.customer.obs;

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  void togglePassword() {
    isPasswordHidden.toggle();
  }

  void toggleConfirmPassword() {
    isConfirmPasswordHidden.toggle();
  }

  Future<void> signup() async {
    if (isLoading.value) return;

    final firstName = firstNameController.text.trim();
    final lastName = lastNameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    
    if (firstName.isEmpty || lastName.isEmpty) {
      Get.snackbar(
        'Missing information',
        'Please enter your first and last name.',
      );

      return;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar(
        'Invalid email',
        'Please enter a valid email address.',
      );

      return;
    }

    if (password.length < 8) {
      Get.snackbar(
        'Invalid password',
        'Password must contain at least 8 characters.',
      );

      return;
    }

    if (password != confirmPassword) {
      Get.snackbar(
        'Password mismatch',
        'Passwords do not match.',
      );

      return;
    }

    isLoading.value = true;

    try {
      final account = await AuthController.instance.register(
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        role: role.value,
      );

      if (isClosed) return;

      Get.offAll(
        () => const LoginScreen(),
      );

      Get.snackbar(
        'Account created',
        'Your ${account.role.name} account is ready. Please sign in.',
      );

    } on AuthException catch (e) {
      if (isClosed) return;

      Get.snackbar(
        'Unable to create account',
        e.message,
      );

    } catch (_) {
      if (isClosed) return;

      Get.snackbar(
        'Unable to create account',
        'Please try again.',
      );

    } finally {
      if (!isClosed) {
        isLoading.value = false;
      }
    }
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    super.onClose();
  }
}