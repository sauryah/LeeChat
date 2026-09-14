import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/models/contact.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/validators.dart';
import 'package:leechat/features/contacts/presentation/contacts_provider.dart';
import 'package:leechat/features/contacts/presentation/scan_contact_screen.dart';

class AddContactDialog extends StatefulWidget {
  const AddContactDialog({super.key});

  @override
  State<AddContactDialog> createState() => _AddContactDialogState();
}

class _AddContactDialogState extends State<AddContactDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _peerIdController = TextEditingController();
  final _publicKeyController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _peerIdController.dispose();
    _publicKeyController.dispose();
    super.dispose();
  }

  void _scanQrCode() async {
    final result = await Navigator.push<Contact>(
      context,
      MaterialPageRoute(builder: (_) => const ScanContactScreen()),
    );

    if (result != null && mounted) {
      Navigator.pop(context);
    }
  }

  void _saveManualContact() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final contact = Contact(
      peerId: _peerIdController.text.trim(),
      displayName: _nameController.text.trim(),
      publicKeyHex: _publicKeyController.text.trim().replaceAll(' ', ''),
      createdAt: now,
      updatedAt: now,
    );

    final provider = context.read<ContactsProvider>();
    final success = await provider.addContact(contact);

    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${contact.displayName} to contacts'),
          backgroundColor: AppTheme.primaryDarkTeal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add Contact',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _scanQrCode,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan QR Code'),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'OR ENTER MANUALLY',
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      hintText: 'e.g. Alice',
                    ),
                    validator: (v) => Validators.isValidDisplayName(v)
                        ? null
                        : 'Enter a valid name',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _peerIdController,
                    decoration: const InputDecoration(
                      labelText: 'LeeChat ID',
                      hintText: 'lee_...',
                    ),
                    validator: (v) => Validators.isValidPeerId(v?.trim())
                        ? null
                        : 'Must start with lee_ and be valid hex',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _publicKeyController,
                    decoration: const InputDecoration(
                      labelText: 'Public Key Hex',
                      hintText: '64 hex characters',
                    ),
                    validator: (v) => Validators.isValidPublicKeyHex(v?.trim())
                        ? null
                        : 'Must be 64 valid hex characters',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saveManualContact,
                  child: const Text('Save Contact'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
