import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../providers/app_providers.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  String _categoryFilter = 'All';

  Future<void> _addExpenseDialog() async {
    final cows = ref.read(activeCowsStreamProvider).value ?? [];
    String category = 'Cow Food';
    String? selectedCowId;
    String? receiptPath;
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Expense'),
        content: StatefulBuilder(
          builder: (ctx, setS) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: category,
                  items: ['Cow Food', 'Medical Expenses', 'Veterinary Expenses', 'Labour', 'Maintenance', 'Other Expenses']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setS(() => category = v!),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  value: selectedCowId,
                  decoration: const InputDecoration(labelText: 'Cow (Optional - leave empty for Farm)'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('General Farm Expense')),
                    ...cows.map((c) => DropdownMenuItem(value: c.cowId, child: Text('${c.cowId} - ${c.name}'))),
                  ],
                  onChanged: (v) => setS(() => selectedCowId = v),
                ),
                TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹) *')),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description *')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.receipt),
                  label: Text(receiptPath == null ? 'Attach Receipt Photo' : 'Receipt Attached'),
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
                    if (picked != null) {
                      final dir = await getApplicationDocumentsDirectory();
                      final rDir = Directory(p.join(dir.path, 'receipts'));
                      if (!await rDir.exists()) await rDir.create(recursive: true);
                      final saved = await File(picked.path).copy(p.join(rDir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg'));
                      setS(() => receiptPath = saved.path);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(expenseRepositoryProvider).saveExpense(
                    date: DateTime.now(),
                    cowId: selectedCowId,
                    category: category,
                    amount: double.tryParse(amtCtrl.text) ?? 0,
                    description: descCtrl.text,
                    receiptPhotoPath: receiptPath,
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
  Widget build(BuildContext context) {
    final all = ref.watch(recentExpensesProvider).value ?? [];
    final filtered = _categoryFilter == 'All' ? all : all.where((e) => e.category == _categoryFilter).toList();
    final total = filtered.fold<double>(0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      floatingActionButton: FloatingActionButton(onPressed: _addExpenseDialog, child: const Icon(Icons.add)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DropdownButton<String>(
                  value: _categoryFilter,
                  items: ['All', 'Cow Food', 'Medical Expenses', 'Veterinary Expenses', 'Labour', 'Maintenance', 'Other Expenses']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _categoryFilter = v!),
                ),
                Text('Total: ₹${total.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final e = filtered[i];
                return ListTile(
                  title: Text('${e.category} • ₹${e.amount.toStringAsFixed(0)}'),
                  subtitle: Text('${e.description}${e.cowId != null ? " (${e.cowId})" : ""}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => ref.read(expenseRepositoryProvider).softDeleteExpense(e.expenseId),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}