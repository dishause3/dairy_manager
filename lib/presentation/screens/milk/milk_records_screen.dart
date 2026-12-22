import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import 'ten_day_milk_screen.dart';

class MilkRecordsScreen extends ConsumerWidget {
  const MilkRecordsScreen({super.key});

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final cows = ref.read(activeCowsStreamProvider).value ?? [];
    if (cows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please register a cow first.')),
      );
      return;
    }
    String selectedCow = cows.first.cowId;
    final mCtrl = TextEditingController();
    final eCtrl = TextEditingController();
    final pCtrl = TextEditingController(text: '40');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Daily Milk'),
        content: StatefulBuilder(
          builder: (ctx, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedCow,
                items: cows.map((c) => DropdownMenuItem(value: c.cowId, child: Text('${c.cowId} - ${c.name}'))).toList(),
                onChanged: (v) => setS(() => selectedCow = v!),
              ),
              TextField(controller: mCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Morning (L)')),
              TextField(controller: eCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Evening (L)')),
              TextField(controller: pCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price/L (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(milkRepositoryProvider).saveMilkRecord(
                      cowId: selectedCow,
                      date: DateTime.now(),
                      morningLitres: double.tryParse(mCtrl.text) ?? 0,
                      eveningLitres: double.tryParse(eCtrl.text) ?? 0,
                      pricePerLitre: double.tryParse(pCtrl.text) ?? 40,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthMilk = ref.watch(monthMilkStreamProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk Records'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.date_range, color: Colors.white),
            label: const Text('10-Day Batch', style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const TenDayMilkScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: monthMilk.length,
        itemBuilder: (ctx, i) {
          final r = monthMilk[i];
          return ListTile(
            title: Text('${r.cowId} • ${r.recordDate}'),
            subtitle: Text('M: ${r.morningLitres}L | E: ${r.eveningLitres}L | Total: ${r.totalLitres}L'),
            trailing: Text('₹${r.totalIncome.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          );
        },
      ),
    );
  }
}