import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../providers/app_providers.dart';
import '../cows/cow_form_screen.dart';
import '../cows/cow_profile_screen.dart';
import '../cows/cow_list_screen.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final rawValue = capture.barcodes.firstOrNull?.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    setState(() => _isProcessing = true);
    await _controller.stop();

    final cowRepo = ref.read(cowRepositoryProvider);
    final cow = await cowRepo.findCowByQrScan(rawValue);

    if (!mounted) return;
    if (cow != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CowProfileScreen(cowId: cow.cowId)),
      );
    } else {
      _showUnknownQrDialog(rawValue);
    }
  }

  void _showUnknownQrDialog(String rawCode) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_2, size: 56, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Unknown Cow ID',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Scanned code "$rawCode" is not linked to any registered cow.'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CowFormScreen()),
                );
              },
              child: const Text('Register New Cow'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _isProcessing = false);
                _controller.start();
              },
              child: const Text('Scan Again'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CowListScreen()),
                );
              },
              child: const Text('Search Manually'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNoIdSheet() {
    _controller.stop();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No Cow ID Found',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('This cow does not have a physical QR tag yet.'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CowFormScreen()),
                );
              },
              child: const Text('Assign New ID'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CowListScreen()),
                );
              },
              child: const Text('Search Manually'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Cow')),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.tag_faces),
                label: const Text('Cow Has No QR Tag?'),
                onPressed: _showNoIdSheet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}