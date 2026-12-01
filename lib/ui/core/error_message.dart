import 'package:flutter/material.dart';

import 'theme.dart';

class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$error',
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.coralText),
    );
  }
}
