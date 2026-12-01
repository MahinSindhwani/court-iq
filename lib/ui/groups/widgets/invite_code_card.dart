import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A group's invite code with a copy button.
class InviteCodeCard extends StatelessWidget {
  const InviteCodeCard({super.key, required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Code copied.')));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                code,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(letterSpacing: 4),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: 'Copy code',
              onPressed: () => _copy(context),
            ),
          ],
        ),
      ),
    );
  }
}
