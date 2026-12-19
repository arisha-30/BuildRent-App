import 'package:flutter/material.dart';

/// Keep the root screen open; nested routes retain normal back navigation.
class AppBackScope extends StatelessWidget {
  const AppBackScope({super.key, required this.child, this.onRootBack});
  final Widget child;
  final VoidCallback? onRootBack;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: ModalRoute.of(context)?.canPop ?? false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) onRootBack?.call();
    },
    child: child,
  );
}
