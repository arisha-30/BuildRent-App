import '../widgets/app_back_scope.dart';
import '../controllers/auth_controller.dart';

import 'package:build_rent_proj/app/app_theme.dart';
import 'package:build_rent_proj/view/bookings_screen.dart';
import 'package:build_rent_proj/view/home_screen.dart';
import 'package:build_rent_proj/view/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Bottomnavigationbar extends StatefulWidget {
  const Bottomnavigationbar({super.key});

  @override
  State<Bottomnavigationbar> createState() => _BottomnavigationbarState();
}

class _BottomnavigationbarState extends State<Bottomnavigationbar> {
  final List<Widget> screens = [];
  RxInt currentindex = 0.obs;

  @override
  void initState() {
    screens.addAll([HomeScreen(), ProfileScreen(), BookingsScreen()]);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBackScope(
      onRootBack: () {
        if (currentindex.value != 0) {
          currentindex.value = 0;
        } else {
          AuthController.instance.logout();
        }
      },
      child: Scaffold(
        body: Obx(() => screens[currentindex.value]),
        bottomNavigationBar: Obx(
          () => BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: currentindex.value,
            selectedItemColor: AppColors.orange,
            unselectedItemColor: colors.onSurfaceVariant,

            items: [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                label: "Home",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: "Profile",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.confirmation_num_outlined),
                label: "My Bookings",
              ),
            ],
            onTap: (value) {
              currentindex.value = value;
            },
          ),
        ),
      ),
    );
  }
}
