import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// The green Admin pill.
class AdminTag extends StatelessWidget {
  const AdminTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.greenTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Admin',
        style: TextStyle(
          color: context.colors.green,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
