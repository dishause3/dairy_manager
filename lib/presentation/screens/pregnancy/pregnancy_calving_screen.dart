import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';

class PregnancyCalvingScreen extends ConsumerWidget {
  const PregnancyCalvingScreen({super.key});

  Future<void> _addPregnancy(BuildContext context, WidgetRef ref) async {
    final cows = ref.read(activeCowsStreamProvider).value ?? [];
    if (cows.isEmpty) return;
    String cowId = cows.first.cowId;
    String status = 'Inseminated';
    DateTime insemDate = DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Pregnancy Record'),
        content: StatefulBuilder(
          builder: (ctx, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: cowId,
                items: cows.map((c) => DropdownMenuItem(value: c.cowId, child: Text('${c.cowId} - ${c.name}'))).toList(),
                onChanged: (v) => setS(() => cowId = v!),
              ),
              DropdownButtonFormField<String>(
                value: status,
                items: ['Inseminated', 'Confirmed'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setS(() => status = v!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(pregnancyRepositoryProvider).addOrUpdatePregnancy(
                    cowId: cowId,
                    inseminationDate: insemDate,
                    confirmationDate: status == 'Confirmed' ? DateTime.now() : null,
                    expectedDeliveryDate: status == 'Confirmed' ? insemDate.add(const Duration(days: 283)) : null,
                    status: status,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _recordCalvingDialog(BuildContext context, WidgetRef ref, String cowId, String pregnancyId) async {
    final calfNameCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String gender = 'Female';
    String health = 'Healthy';

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record Calving ($cowId)'),
        content: StatefulBuilder(
          builder: (ctx, setS) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: calfNameCtrl, decoration: const InputDecoration(labelText: 'Calf Name (Optional)')),
                DropdownButtonFormField<String>(
                  value: gender,
                  decoration: const InputDecoration(labelText: 'Calf Gender'),
                  items: ['Female', 'Male'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                  onChanged: (v) => setS(() => gender = v!),
                ),
                DropdownButtonFormField<String>(
                  value: health,
                  decoration: const InputDecoration(labelText: 'Calf Health'),
                  items: ['Healthy', 'Weak', 'Stillborn'].map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                  onChanged: (v) => setS(() => health = v!),
                ),
                TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Birth Weight (kg)')),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(pregnancyRepositoryProvider).recordCalving(
                    cowId: cowId,
                    pregnancyId: pregnancyId,
                    calvingDate: DateTime.now(),
                    calfName: calfNameCtrl.text.trim().isEmpty ? null : calfNameCtrl.text.trim(),
                    calfGender: gender,
                    calfHealth: health,
                    birthWeightKg: double.tryParse(weightCtrl.text),
                    notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Calving'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveries = ref.watch(upcomingDeliveriesProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Pregnancy & Calving')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addPregnancy(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: deliveries.length,
        itemBuilder: (ctx, i) {
          final p = deliveries[i];
          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(
              title: Text('Cow: ${p.cowId} (${p.pregnancyStatus})'),
              subtitle: Text('Expected Delivery: ${p.expectedDeliveryDate?.toLocal().toString().split(' ').first ?? "Pending"}'),
              trailing: TextButton(
                child: const Text('Record Calving'),
                onPressed: () => _recordCalvingDialog(context, ref, p.cowId, p.pregnancyId),
              ),
            ),
          );
        },
      ),
    );
  }
}