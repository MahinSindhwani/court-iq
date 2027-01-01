import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/page.dart';

/// A group's invite code with a copy button.
class InviteCodeCard extends StatelessWidget {
  const InviteCodeCard({super.key, required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Code copied.';
    try {
      await Clipboard.setData(ClipboardData(text: code));
    } catch (_) {
      // A browser can refuse access to the clipboard.
      message = "Couldn't copy it. The code is $code.";
    }
    showMessage(messenger, message);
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
              icon: const Icon(CupertinoIcons.doc_on_doc),
              tooltip: 'Copy code',
              onPressed: () => _copy(context),
            ),
          ],
        ),
      ),
    );
  }
}
