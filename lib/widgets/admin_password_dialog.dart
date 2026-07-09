import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/providers/app_mode_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Shows a password input dialog for switching to admin/cashier mode.
/// Returns true if password was correct and mode was switched, false otherwise.
Future<bool> showAdminPasswordDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _AdminPasswordDialog(),
  );
  return result == true;
}

class _AdminPasswordDialog extends StatefulWidget {
  @override
  State<_AdminPasswordDialog> createState() => _AdminPasswordDialogState();
}

class _AdminPasswordDialogState extends State<_AdminPasswordDialog> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final provider = context.read<AppModeProvider>();
    final input = _controller.text;
    if (provider.checkAdminPassword(input)) {
      provider.setMode(AppMode.cashier);
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = l10nOfRead(context).wrongPassword);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AlertDialog(
      title: Text(l10n.adminPasswordTitle, style: AppStyle.h5Semibold),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Text(
            //   l10n.adminPasswordPrompt,
            //   style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
            // ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              obscureText: false,
              autofocus: true,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.enterPassword,
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: BistroButton.secondary(
                onPressed: () => Navigator.of(context).pop(false),
                text: l10n.cancel,
                color: AppColors.backgroundDefault,
                boxShadow: [],
                style: AppStyle.b1Semibold,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: BistroButton.primary(
                onPressed: _submit,
                text: l10n.unlock,
                boxShadow: [],

                style: AppStyle.b1Semibold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
