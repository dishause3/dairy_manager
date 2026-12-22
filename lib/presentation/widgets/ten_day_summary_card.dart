import 'package:flutter/material.dart';
import '../../data/repositories/milk_repository.dart';

class TenDaySummaryCard extends StatelessWidget {
  final TenDaySummary summary;
  final String currency;
  final String title;

  const TenDaySummaryCard({
    super.key,
    required this.summary,
    this.currency = '₹',
    this.title = '10-Day Summary',
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20),
              ),
            ),
            const Divider(),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _Metric('Morning', '${summary.totalMorning.toStringAsFixed(1)} L'),
                _Metric('Evening', '${summary.totalEvening.toStringAsFixed(1)} L'),
                _Metric('Total Milk', '${summary.totalProduction.toStringAsFixed(1)} L'),
                _Metric('Daily Avg', '${summary.averageDaily.toStringAsFixed(1)} L'),
                _Metric(
                  'Highest Day',
                  summary.highestDayDate != null
                      ? '${summary.highestDayLitres.toStringAsFixed(1)} L (${summary.highestDayDate})'
                      : '-',
                ),
                _Metric('Total Income', '$currency${summary.totalIncome.toStringAsFixed(2)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 145,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}