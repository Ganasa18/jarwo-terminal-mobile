import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

@RoutePage()
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});
  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool _read = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.uiText('Pindai QR Buddy', 'Scan Buddy QR code')),
    ),
    body: MobileScanner(
      errorBuilder: (context, error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.uiText(
              'Kamera tidak tersedia. Izinkan kamera di Pengaturan HP, atau kembali dan ketik alamat serta kode.',
              'Camera unavailable. Allow camera access in your phone settings, or go back and enter the address and code.',
            ),
          ),
        ),
      ),
      onDetect: (capture) {
        if (_read) return;
        for (final barcode in capture.barcodes) {
          if (barcode.rawValue != null) {
            _read = true;
            context.router.pop(barcode.rawValue);
            break;
          }
        }
      },
    ),
  );
}
