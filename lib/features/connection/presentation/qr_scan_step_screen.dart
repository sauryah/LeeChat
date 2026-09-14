import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:leechat/core/networking/signaling_payload.dart';
import 'package:leechat/core/theme/app_theme.dart';

class QrScanStepScreen extends StatefulWidget {
  final String title;
  final String instruction;
  final SignalingType expectedType;

  const QrScanStepScreen({
    super.key,
    required this.title,
    required this.instruction,
    required this.expectedType,
  });

  @override
  State<QrScanStepScreen> createState() => _QrScanStepScreenState();
}

class _QrScanStepScreenState extends State<QrScanStepScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final raw = barcodes.first.rawValue;
    if (raw != null && raw.isNotEmpty) {
      _processPayload(raw);
    }
  }

  void _processPayload(String raw) {
    setState(() => _isProcessing = true);
    try {
      final payload = SignalingPayload.fromQrString(raw);
      if (payload.type != widget.expectedType) {
        throw FormatException(
          'Expected ${widget.expectedType.value} QR code, but found ${payload.type.value}',
        );
      }
      Navigator.pop(context, payload);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid QR: $e'),
          backgroundColor: AppTheme.statusFailed,
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  void _showPasteDialog() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Paste ${widget.expectedType.value.toUpperCase()} Data'),
        content: TextField(
          controller: textController,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Paste signaling payload string or JSON...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = textController.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _processPayload(text);
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.paste),
            tooltip: 'Paste Signaling Code',
            onPressed: _showPasteDialog,
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Toggle Flash',
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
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
                color: Colors.black.withOpacity(0.8),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                widget.instruction,
                textAlign: TextAlign.center,
                style: const TextStyle(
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
