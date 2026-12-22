import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/milk_repository.dart';
import '../../../services/report_service.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ten_day_summary_card.dart';

class TenDayMilkScreen extends ConsumerStatefulWidget {
  final String? initialCowId;
  const TenDayMilkScreen({super.key, this.initialCowId});

  @override
  ConsumerState<TenDayMilkScreen> createState() => _TenDayMilkScreenState();
}

class _TenDayMilkScreenState extends ConsumerState<TenDayMilkScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  DateTime _viewEndDate = DateTime.now();
  late DateTime _viewStartDate;
  String? _filterCowId;

  String? _batchCowId;
  DateTime _batchStartDate = DateTime.now().subtract(const Duration(days: 9));
  final TextEditingController _defaultPriceCtrl = TextEditingController(text: '40');
  late List<_BatchRowState> _batchRows;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _filterCowId = widget.initialCowId;
    _batchCowId = widget.initialCowId;
    _viewStartDate = _viewEndDate.subtract(const Duration(days: 9));
    _generateBatchRows();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _defaultPriceCtrl.dispose();
    for (final r in _batchRows) {
      r.dispose();
    }
    super.dispose();
  }

  void _generateBatchRows() {
    final defaultPrice = _defaultPriceCtrl.text.trim().isEmpty
        ? '40'
        : _defaultPriceCtrl.text.trim();
    _batchRows = List.generate(10, (index) {
      final date = _batchStartDate.add(Duration(days: index));
      return _BatchRowState(date: date, initialPrice: defaultPrice);
    });
  }

  void _shiftViewPeriod(int daysDelta) {
    setState(() {
      _viewStartDate = _viewStartDate.add(Duration(days: daysDelta));
      _viewEndDate = _viewEndDate.add(Duration(days: daysDelta));
    });
  }

  Future<void> _saveBatch() async {
    if (_batchCowId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a cow first.')),
      );
      return;
    }

    final inputs = _batchRows.map((r) => r.toInput()).toList();
    final nonEmptyDates = inputs.where((e) => e.hasData).map((e) => e.date).toList();

    if (nonEmptyDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter at least one morning or evening quantity.')),
      );
      return;
    }

    final milkRepo = ref.read(milkRepositoryProvider);
    final conflicts = await milkRepo.findExistingDatesForCow(
      cowId: _batchCowId!,
      dates: nonEmptyDates,
    );

    bool overwrite = false;
    if (conflicts.isNotEmpty && mounted) {
      final decision = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Existing Records Found'),
          content: Text(
            'Records already exist for $_batchCowId on:\n${conflicts.join(', ')}\n\n'
            'Do you want to overwrite these existing dates or skip them?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'CANCEL'), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, 'SKIP'), child: const Text('Skip Existing')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, 'OVERWRITE'), child: const Text('Overwrite')),
          ],
        ),
      );

      if (decision == null || decision == 'CANCEL') return;
      overwrite = decision == 'OVERWRITE';
    }

    setState(() => _isSaving = true);
    try {
      final count = await milkRepo.saveBatchMilkRecords(
        cowId: _batchCowId!,
        entries: inputs,
        overwriteExisting: overwrite,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $count milk record(s) offline.')),
        );
        _tabController.animateTo(0);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete(MilkRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Milk Record'),
        content: Text('Delete record for ${record.cowId} on ${record.recordDate}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(milkRepositoryProvider).softDeleteRecord(record.recordId);
    }
  }

  Future<void> _editSingleRecord(MilkRecordWithCow item) async {
    final mCtrl = TextEditingController(text: item.record.morningLitres.toString());
    final eCtrl = TextEditingController(text: item.record.eveningLitres.toString());
    final pCtrl = TextEditingController(text: item.record.pricePerLitre.toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${item.cowName} (${item.record.recordDate})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: mCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Morning (L)')),
            TextField(controller: eCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Evening (L)')),
            TextField(controller: pCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price/L (₹)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (saved == true) {
      await ref.read(milkRepositoryProvider).saveMilkRecord(
            existingRecordId: item.record.recordId,
            cowId: item.record.cowId,
            date: DateTime.parse(item.record.recordDate),
            morningLitres: double.tryParse(mCtrl.text) ?? 0,
            eveningLitres: double.tryParse(eCtrl.text) ?? 0,
            pricePerLitre: double.tryParse(pCtrl.text) ?? 0,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cows = ref.watch(activeCowsStreamProvider).value ?? [];
    final milkRepo = ref.read(milkRepositoryProvider);
    final fmt = DateFormat('dd MMM');

    return Scaffold(
      appBar: AppBar(
        title: const Text('10-Day Milk Records'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.table_chart), text: '10-Day View'),
            Tab(icon: Icon(Icons.edit_calendar), text: 'Batch Entry (10 Days)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          StreamBuilder<List<MilkRecordWithCow>>(
            stream: milkRepo.watchTenDayRecords(
              startDate: _viewStartDate,
              endDate: _viewEndDate,
              cowId: _filterCowId,
            ),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              final rawRecords = items.map((e) => e.record).toList();
              final summary = milkRepo.computeTenDaySummary(rawRecords);

              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          value: _filterCowId,
                          decoration: const InputDecoration(
                            labelText: 'Filter by Cow',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem(value: null, child: Text('All Registered Cows')),
                            ...cows.map((c) => DropdownMenuItem(
                                value: c.cowId, child: Text('${c.cowId} - ${c.name}'))),
                          ],
                          onChanged: (val) => setState(() => _filterCowId = val),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Export PDF',
                        icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                        onPressed: () => ReportService().exportMilkReportPdf(
                          farmName: 'DairyManager Farm',
                          title: '10-Day Milk Report',
                          dateRange: '${fmt.format(_viewStartDate)} - ${fmt.format(_viewEndDate)}',
                          records: rawRecords,
                          currency: '₹',
                        ),
                      ),
                      IconButton(
                        tooltip: 'Export Excel',
                        icon: const Icon(Icons.grid_on, color: Colors.green),
                        onPressed: () => ReportService().exportMilkReportExcel(
                          farmName: 'DairyManager Farm',
                          records: rawRecords,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Prev 10 Days'),
                        onPressed: () => _shiftViewPeriod(-10),
                      ),
                      Text(
                        '${fmt.format(_viewStartDate)} - ${fmt.format(_viewEndDate)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Next 10 Days'),
                        onPressed: () => _shiftViewPeriod(10),
                      ),
                    ],
                  ),
                  TenDaySummaryCard(summary: summary),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Cow')),
                        DataColumn(label: Text('Morning (L)')),
                        DataColumn(label: Text('Evening (L)')),
                        DataColumn(label: Text('Total (L)')),
                        DataColumn(label: Text('Price/L')),
                        DataColumn(label: Text('Income')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: items.map((item) {
                        final r = item.record;
                        return DataRow(cells: [
                          DataCell(Text(r.recordDate)),
                          DataCell(Text('${item.cowName} (${r.cowId})')),
                          DataCell(Text(r.morningLitres.toStringAsFixed(1))),
                          DataCell(Text(r.eveningLitres.toStringAsFixed(1))),
                          DataCell(Text(r.totalLitres.toStringAsFixed(1))),
                          DataCell(Text('₹${r.pricePerLitre.toStringAsFixed(0)}')),
                          DataCell(Text('₹${r.totalIncome.toStringAsFixed(0)}')),
                          DataCell(Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                onPressed: () => _editSingleRecord(item),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                onPressed: () => _confirmDelete(r),
                              ),
                            ],
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              DropdownButtonFormField<String>(
                value: _batchCowId,
                decoration: const InputDecoration(
                  labelText: 'Select Cow *',
                  border: OutlineInputBorder(),
                ),
                items: cows
                    .map((c) => DropdownMenuItem(
                        value: c.cowId, child: Text('${c.cowId} - ${c.name}')))
                    .toList(),
                onChanged: (val) => setState(() => _batchCowId = val),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today),
                      label: Text('Start: ${DateFormat('yyyy-MM-dd').format(_batchStartDate)}'),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _batchStartDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            _batchStartDate = picked;
                            _generateBatchRows();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _defaultPriceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Default ₹/L',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (val) {
                        setState(() {
                          for (final r in _batchRows) {
                            r.priceCtrl.text = val;
                          }
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ..._batchRows.map((row) {
                final m = double.tryParse(row.morningCtrl.text) ?? 0;
                final e = double.tryParse(row.eveningCtrl.text) ?? 0;
                final p = double.tryParse(row.priceCtrl.text) ?? 0;
                final total = m + e;
                final income = total * p;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat('EEE, dd MMM yyyy').format(row.date),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Total: ${total.toStringAsFixed(1)} L  |  ₹${income.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: row.morningCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Morning (L)',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: row.eveningCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Evening (L)',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 75,
                              child: TextField(
                                controller: row.priceCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: '₹/L',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Save 10-Day Batch Records'),
                onPressed: _isSaving ? null : _saveBatch,
              ),
                 ],
          ),
        ],
      ),
    );
  }
}

class _BatchRowState {
  final DateTime date;
  final TextEditingController morningCtrl = TextEditingController();
  final TextEditingController eveningCtrl = TextEditingController();
  final TextEditingController priceCtrl;

  _BatchRowState({required this.date, required String initialPrice})
      : priceCtrl = TextEditingController(text: initialPrice);

  BatchMilkEntryInput toInput() {
    return BatchMilkEntryInput(
      date: date,
      morningLitres: double.tryParse(morningCtrl.text) ?? 0,
      eveningLitres: double.tryParse(eveningCtrl.text) ?? 0,
      pricePerLitre: double.tryParse(priceCtrl.text) ?? 0,
    );
  }

  void dispose() {
    morningCtrl.dispose();
    eveningCtrl.dispose();
    priceCtrl.dispose();
  }
}
            ],
          ),
        ],
      ),
    );
  }
}

class _BatchRowState {
  final DateTime date;
  final TextEditingController morningCtrl = TextEditingController();
  final TextEditingController eveningCtrl = TextEditingController();
  final TextEditingController priceCtrl;

  _BatchRowState({required this.date, required String initialPrice})
      : priceCtrl = TextEditingController(text: initialPrice);

  BatchMilkEntryInput toInput() {
    return BatchMilkEntryInput(
      date: date,
      morningLitres: double.tryParse(morningCtrl.text) ?? 0,
      eveningLitres: double.tryParse(eveningCtrl.text) ?? 0,
      pricePerLitre: double.tryParse(priceCtrl.text) ?? 0,
    );
  }

  void dispose() {
    morningCtrl.dispose();
    eveningCtrl.dispose();
    priceCtrl.dispose();
  }
}
