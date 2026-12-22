import 'dart:io';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import 'cow_profile_screen.dart';

class CowFormScreen extends ConsumerStatefulWidget {
  final Cow? existingCow;
  const CowFormScreen({super.key, this.existingCow});

  @override
  ConsumerState<CowFormScreen> createState() => _CowFormScreenState();
}

class _CowFormScreenState extends ConsumerState<CowFormScreen> {
  final _nameCtrl = TextEditingController();
  final _breedCtrl = TextEditingController();
  final _earTagCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _status = 'Healthy';
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    if (widget.existingCow != null) {
      final c = widget.existingCow!;
      _nameCtrl.text = c.name;
      _breedCtrl.text = c.breed;
      _earTagCtrl.text = c.externalEarTag ?? '';
      _priceCtrl.text = c.purchasePrice?.toString() ?? '';
      _notesCtrl.text = c.notes ?? '';
      _status = c.status;
      _photoPath = c.photoPath;
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 75);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final photoDir = Directory(p.join(dir.path, 'cow_photos'));
    if (!await photoDir.exists()) await photoDir.create(recursive: true);
    final saved = await File(picked.path).copy(
        p.join(photoDir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg'));
    setState(() => _photoPath = saved.path);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _breedCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cow Name and Breed are required.')));
      return;
    }
    final repo = ref.read(cowRepositoryProvider);
    if (widget.existingCow == null) {
      final created = await repo.registerCow(
        name: _nameCtrl.text,
        breed: _breedCtrl.text,
        externalEarTag: _earTagCtrl.text.isEmpty ? null : _earTagCtrl.text,
        purchasePrice: double.tryParse(_priceCtrl.text),
        photoPath: _photoPath,
        status: _status,
        notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
      );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => CowProfileScreen(cowId: created.cowId)),
        );
      }
    } else {
      await repo.updateCow(CowsCompanion(
        cowId: Value(widget.existingCow!.cowId),
        name: Value(_nameCtrl.text.trim()),
        breed: Value(_breedCtrl.text.trim()),
        externalEarTag: Value(_earTagCtrl.text.trim().isEmpty ? null : _earTagCtrl.text.trim()),
        purchasePrice: Value(double.tryParse(_priceCtrl.text)),
        photoPath: Value(_photoPath),
        status: Value(_status),
        notes: Value(_notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim()),
      ));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existingCow == null ? 'Register Cow' : 'Edit Cow')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _pickPhoto,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
                image: _photoPath != null
                    ? DecorationImage(image: FileImage(File(_photoPath!)), fit: BoxFit.cover)
                    : null,
              ),
              child: _photoPath == null
                  ? const Center(child: Icon(Icons.camera_alt, size: 48, color: Color(0xFF1B5E20)))
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Cow Name *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _breedCtrl, decoration: const InputDecoration(labelText: 'Breed *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _earTagCtrl, decoration: const InputDecoration(labelText: 'External Ear Tag (Optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _status,
            decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
            items: ['Healthy', 'Pregnant', 'Sick', 'Dry', 'Sold', 'Deceased']
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => _status = v!),
          ),
          const SizedBox(height: 12),
          TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Purchase Price (₹)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder())),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _save, child: const Text('Save Cow')),
        ],
      ),
    );
  }
}