import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/models/contact.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/validators.dart';
import 'package:leechat/features/contacts/presentation/contacts_provider.dart';

class ScanContactScreen extends StatefulWidget {
  const ScanContactScreen({super.key});

  @override
  State<ScanContactScreen> createState() => _ScanContactScreenState();
}

class _ScanContactScreenState extends State<ScanContactScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawValue = barcodes.first.rawValue;
    if (rawValue != null && rawValue.isNotEmpty) {
      _processContactQr(rawValue);
    }
  }

  void _processContactQr(String rawData) async {
    setState(() => _isProcessing = true);
    try {
      final contact = Contact.fromQrString(rawData);
      if (!Validators.isValidPeerId(contact.peerId)) {
        throw const FormatException('Invalid LeeChat Peer ID');
      }

      final provider = context.read<ContactsProvider>();
      final success = await provider.addContact(contact);

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${contact.displayName} to contacts!'),
            backgroundColor: AppTheme.primaryDarkTeal,
          ),
        );
        Navigator.pop(context, contact);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Failed to add contact'),
            backgroundColor: AppTheme.statusFailed,
          ),
        );
        setState(() => _isProcessing = false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid contact QR code: $e'),
          backgroundColor: AppTheme.statusFailed,
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  void _showManualPasteDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paste Contact Code'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Paste contact JSON or QR code text...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _processContactQr(text);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Contact QR'),
        actions: [
          IconButton(
            icon: const Icon(Icons.paste),
            tooltip: 'Paste Contact Data',
            onPressed: _showManualPasteDialog,
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Toggle Flash',
            onPressed: () => _scannerController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),
          // Scanner overlay
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.primaryTeal, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.75),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Text(
                'Point camera at a LeeChat Contact QR code or tap the paste icon',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryTeal),
              ),
            ),
        ],
      ),
    );
  }
}
