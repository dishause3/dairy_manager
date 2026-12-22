import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import 'cow_form_screen.dart';
import 'cow_profile_screen.dart';

class CowListScreen extends ConsumerStatefulWidget {
  const CowListScreen({super.key});

  @override
  ConsumerState<CowListScreen> createState() => _CowListScreenState();
}

class _CowListScreenState extends ConsumerState<CowListScreen> {
  String _search = '';
  String _statusFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final cowsAsync = ref.watch(activeCowsStreamProvider);
    final cows = (cowsAsync.value ?? []).where((c) {
      final matchesSearch = c.name.toLowerCase().contains(_search.toLowerCase()) ||
          c.cowId.toLowerCase().contains(_search.toLowerCase());
      final matchesStatus = _statusFilter == 'All' || c.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My Cows')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add Cow'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const CowFormScreen())),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by Name or ID...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _statusFilter,
                  items: ['All', 'Healthy', 'Pregnant', 'Sick', 'Dry', 'Sold', 'Deceased']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setState(() => _statusFilter = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: cows.length,
              itemBuilder: (ctx, i) {
                final cow = cows[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF1B5E20),
                      child: Text(cow.cowId.split('-').last,
                          style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                    title: Text('${cow.name} (${cow.cowId})'),
                    subtitle: Text('${cow.breed} • ${cow.status}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CowProfileScreen(cowId: cow.cowId)),
                    ),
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