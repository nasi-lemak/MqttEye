import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/connection_profile.dart';
import '../../services/profile_store.dart';
import '../widgets/common.dart';

/// Shows a connection as a QR code that another phone can scan.
Future<void> showProfileQr(BuildContext context, ConnectionProfile profile) {
  final dropped = <String>[];
  final data = context.read<ProfileStore>().exportForQr(
    profile,
    dropped: dropped,
  );
  return showDialog(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return AlertDialog(
        title: Text(profile.name),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: data.length > ProfileStore.qrMaxLength
                    ? const SizedBox(
                        height: 120,
                        child: Center(
                          child: Text(
                            'Too much data for a QR code',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                      )
                    : QrImageView(
                        data: data,
                        size: 260,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.L,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                'Scan with MqttEye (More, then Scan QR code). '
                'Passwords and private keys are not included.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (dropped.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Left out to fit: ${dropped.join(', ')}. '
                  'Use "Copy as JSON" to share everything.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => copyToClipboard(ctx, data, what: 'JSON copied'),
            child: const Text('Copy JSON'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      );
    },
  );
}

/// Camera screen that imports a connection from an MqttEye QR code.
class ScanProfileScreen extends StatefulWidget {
  const ScanProfileScreen({super.key});

  @override
  State<ScanProfileScreen> createState() => _ScanProfileScreenState();
}

class _ScanProfileScreenState extends State<ScanProfileScreen> {
  bool _handled = false;
  String? _error;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue;
      if (raw == null || !raw.contains('mqtteye.profiles')) {
        setState(() => _error = 'Not an MqttEye connection QR code');
        continue;
      }
      _handled = true;
      try {
        final n = await context.read<ProfileStore>().importJson(raw);
        if (!mounted) return;
        Navigator.pop(context, n);
      } catch (e) {
        _handled = false;
        setState(() => _error = 'Could not import: $e');
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan connection QR code')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: _onDetect,
            errorBuilder: (context, error) => EmptyState(
              icon: Icons.no_photography_outlined,
              title: 'Camera unavailable',
              message:
                  error.errorDetails?.message ??
                  'Allow camera access in system settings to scan QR codes.',
            ),
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Material(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
