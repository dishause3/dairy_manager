import 'dart:io';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/milk_repository.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ten_day_summary_card.dart';
import '../milk/ten_day_milk_screen.dart';
import '../qr/qr_display_screen.dart';
import 'cow_form_screen.dart';

class CowProfileScreen extends ConsumerWidget {
  final String cowId;
  const CowProfileScreen({super.key, required this.cowId});

  Future<void> _addMedicalDialog(BuildContext context, WidgetRef ref) async {
    final diagCtrl = TextEditingController();
    final treatCtrl = TextEditingController();
    final vetCtrl = TextEditingController();
    final costCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Medical Record'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: diagCtrl, decoration: const InputDecoration(labelText: 'Diagnosis *')),
            TextField(controller: treatCtrl, decoration: const InputDecoration(labelText: 'Treatment *')),
            TextField(controller: vetCtrl, decoration: const InputDecoration(labelText: 'Vet Name')),
            TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost (₹)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (diagCtrl.text.trim().isEmpty || treatCtrl.text.trim().isEmpty) return;
              await ref.read(medicalRepositoryProvider).addMedicalRecord(
                    cowId: cowId,
                    date: DateTime.now(),
                    diagnosis: diagCtrl.text,
                    treatment: treatCtrl.text,
                    vetName: vetCtrl.text,
                    cost: double.tryParse(costCtrl.text) ?? 0,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    final cowRepo = ref.read(cowRepositoryProvider);
    final milkRepo = ref.read(milkRepositoryProvider);
    final medRepo = ref.read(medicalRepositoryProvider);

    return FutureBuilder(
      future: Future.wait([cowRepo.getCowById(cowId), cowRepo.getActiveQrForCow(cowId)]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final cow = snapshot.data![0] as Cow?;
        final qr = snapshot.data![1] as CowQrCode?;
        if (cow == null) return const Scaffold(body: Center(child: Text('Cow not found')));

        return DefaultTabController(
          length: 7,
          child: Scaffold(
            appBar: AppBar(
              title: Text('${cow.name} (${cow.cowId})'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.qr_code),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => QrDisplayScreen(cow: cow, qrToken: qr?.qrToken ?? cow.cowId),
                  )),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CowFormScreen(existingCow: cow),
                  )),
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: [
                  Tab(text: 'Overview'),
                  Tab(text: 'Milk'),
                  Tab(text: 'Pregnancy'),
                  Tab(text: 'Calving'),
                  Tab(text: 'Medical'),
                  Tab(text: 'Expenses'),
                  Tab(text: 'Notes'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (cow.photoPath != null && File(cow.photoPath!).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(cow.photoPath!), height: 180, fit: BoxFit.cover),
                      ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        title: Text('Breed: ${cow.breed} • Status: ${cow.status}'),
                        subtitle: Text('External Ear Tag: ${cow.externalEarTag ?? "None"}\n'
                            'Purchase Price: ₹${cow.purchasePrice?.toStringAsFixed(0) ?? "-"}'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: Icon(cow.isArchived ? Icons.unarchive : Icons.archive),
                      label: Text(cow.isArchived ? 'Unarchive Cow' : 'Archive Cow (Keep History)'),
                      onPressed: () => cowRepo.updateCow(CowsCompanion(
                        cowId: Value(cow.cowId),
                        isArchived: Value(!cow.isArchived),
                      )),
                    ),
                  ],
                ),
                StreamBuilder<List<MilkRecordWithCow>>(
                  stream: milkRepo.watchTenDayRecords(
                    startDate: DateTime.now().subtract(const Duration(days: 9)),
                    endDate: DateTime.now(),
                    cowId: cowId,
                  ),
                  builder: (ctx, snap) {
                    final list = snap.data ?? [];
                    final summary = milkRepo.computeTenDaySummary(list.map((e) => e.record).toList());
                    return ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        TenDaySummaryCard(summary: summary, title: 'Last 10 Days'),
                        TextButton(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => TenDayMilkScreen(initialCowId: cowId))),
                          child: const Text('Open 10-Day Batch & Full Milk History'),
                        ),
                        ...list.map((e) => ListTile(
                              title: Text(e.record.recordDate),
                              subtitle: Text('M: ${e.record.morningLitres}L | E: ${e.record.eveningLitres}L'),
                              trailing: Text('${e.record.totalLitres} L'),
                            )),
                      ],
                    );
                  },
                ),
                StreamBuilder<List<PregnancyRecord>>(
                  stream: (db.select(db.pregnancyRecords)..where((t) => t.cowId.equals(cowId))).watch(),
                  builder: (ctx, snap) {
                    final items = snap.data ?? [];
                    return ListView(
                      children: items.map((p) => ListTile(
                        title: Text('Status: ${p.pregnancyStatus}'),
                        subtitle: Text('Expected: ${p.expectedDeliveryDate?.toLocal().toString().split(' ').first ?? "-"}'),
                      )).toList(),
                    );
                  },
                ),
                StreamBuilder<List<CalvingRecord>>(
                  stream: (db.select(db.calvingRecords)..where((t) => t.cowId.equals(cowId))).watch(),
                  builder: (ctx, snap) {
                    final items = snap.data ?? [];
                    return ListView(
                      children: items.map((c) => ListTile(
                        title: Text('${c.calfGender} Calf (${c.calfHealth})'),
                        subtitle: Text('Date: ${c.calvingDate.toLocal().toString().split(' ').first} • ${c.calfName ?? ""}'),
                      )).toList(),
                    );
                  },
                ),
                Scaffold(
                  floatingActionButton: FloatingActionButton(
                    mini: true,
                    onPressed: () => _addMedicalDialog(context, ref),
                    child: const Icon(Icons.add),
                  ),
                  body: StreamBuilder<List<MedicalRecord>>(
                    stream: medRepo.watchCowMedicalHistory(cowId),
                    builder: (ctx, snap) {
                      final items = snap.data ?? [];
                      return ListView(
                        children: items.map((m) => ListTile(
                          title: Text('${m.diagnosis} - ${m.treatment}'),
                          subtitle: Text('Vet: ${m.vetName ?? "-"} • ${m.recordDate.toLocal().toString().split(' ').first}'),
                          trailing: Text('₹${m.cost.toStringAsFixed(0)}'),
                        )).toList(),
                      );
                    },
                  ),
                ),
                StreamBuilder<List<Expense>>(
                  stream: (db.select(db.expenses)..where((t) => t.cowId.equals(cowId) & t.isDeleted.equals(false))).watch(),
                  builder: (ctx, snap) {
                    final items = snap.data ?? [];
                    return ListView(
                      children: items.map((e) => ListTile(
                        title: Text(e.category),
                        subtitle: Text(e.description),
                        trailing: Text('₹${e.amount.toStringAsFixed(0)}'),
                      )).toList(),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(cow.notes ?? 'No additional notes recorded for this cow.'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}