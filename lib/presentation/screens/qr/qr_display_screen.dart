import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../data/database/app_database.dart';
import '../../../services/qr_service.dart';
import '../../providers/app_providers.dart';

class QrDisplayScreen extends ConsumerWidget {
  final Cow cow;
  final String qrToken;
  const QrDisplayScreen({super.key, required this.cow, required this.qrToken});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerStreamProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text('${cow.cowId} QR Tag')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            QrImageView(data: qrToken, size: 220),
            const SizedBox(height: 16),
            Text(cow.cowId, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(cow.name, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Print / Save Ear Tag PDF'),
              onPressed: () => QrService().printOrShareEarTag(
                farmName: owner?.farmName ?? 'DairyManager',
                cowId: cow.cowId,
                cowName: cow.name,
                qrToken: qrToken,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Regenerate Lost/Damaged QR'),
              onPressed: () async {
                final newToken = await ref.read(cowRepositoryProvider).regenerateQrCode(cow.cowId);
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => QrDisplayScreen(cow: cow, qrToken: newToken)),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}