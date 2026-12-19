
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../controllers/forgot_password_controller.dart';
import '../widgets/theme_toggle.dart';

import 'otp_verification_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {

  
final controller = ForgotPasswordController();

  @override
  void initState() {
    super.initState();

   
    controller.onStart();
  }

  @override
  void dispose() {
    controller.onDelete();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),

        actions: const [
          ThemeToggle(),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [
                const SizedBox(height: 35),

                Center(
                  child: Container(
                    height: 110,
                    width: 110,

                    decoration: BoxDecoration(
                      color: AppColors.orange.withAlpha(25),
                      borderRadius: BorderRadius.circular(60),
                    ),

                    child: const Icon(
                      Icons.lock_reset,
                      size: 65,
                      color: AppColors.orange,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

              
                Text(
                  'Forgot Password?',

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Enter your email address to continue '
                  'with OTP verification.',

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 15,
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 30),

                TextField(
                  controller: controller.emailController,
                  textInputAction: TextInputAction.done,
onSubmitted: (_) =>   Get.to(
                        () => OtpVerificationScreen(
                          controller: controller,
                        )),

                  keyboardType: TextInputType.emailAddress,

                  decoration: const InputDecoration(
                    hintText: 'Email Address',
                    

                    prefixIcon: Icon(
                      Icons.mail_outline,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

               
                ElevatedButton(
                  onPressed: () {
                    if (controller.validateEmail()) {
                      Get.to(
                        () => OtpVerificationScreen(
                          controller: controller,
                        ),
                      );
                    }
                  },

                  child: const Text('Send Demo OTP'),
                ),

                const SizedBox(height: 16),

               
                Text(
                  'This is a demo verification. '
                  'No email will be sent.',

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 12),


                TextButton(
                  onPressed: () {
                    Get.back();
                  },

                  child: const Text(
                    'Back to Login',

                    style: TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.bold,
                    ),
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
