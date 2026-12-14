import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../logic/rental_rules.dart';
import '../models/motor.dart';
import '../providers/rental_provider.dart';

/// Form tambah dan ubah data armada motor.
class MotorFormScreen extends StatefulWidget {
  final Motor? motor;

  const MotorFormScreen({super.key, this.motor});

  @override
  State<MotorFormScreen> createState() => _MotorFormScreenState();
}

class _MotorFormScreenState extends State<MotorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _merekController;
  late final TextEditingController _platController;
  late final TextEditingController _tarifController;

  String? _fotoPath;
  bool _isSaving = false;

  bool get _isEdit => widget.motor != null;

  @override
  void initState() {
    super.initState();
    _merekController = TextEditingController(text: widget.motor?.merek ?? '');
    _platController =
        TextEditingController(text: widget.motor?.platNomor ?? '');
    _tarifController = TextEditingController(
      text: (widget.motor?.tarifHarian ?? RentalRules.defaultTarifHarian)
          .toString(),
    );
    _fotoPath = widget.motor?.fotoPath;
  }

  @override
  void dispose() {
    _merekController.dispose();
    _platController.dispose();
    _tarifController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() => _fotoPath = picked.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<RentalProvider>();
    final motorData = Motor(
      id: widget.motor?.id,
      merek: _merekController.text.trim(),
      platNomor: _platController.text.trim().toUpperCase(),
      tarifHarian: int.parse(_tarifController.text.trim()),
      fotoPath: _fotoPath,
    );

    final error = _isEdit
        ? await provider.updateMotor(motorData)
        : await provider.addMotor(motorData);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEdit ? 'Data motor berhasil diperbarui' : 'Motor berhasil ditambahkan',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Data Motor' : 'Tambah Motor Baru'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildPhotoPicker(colorScheme),
            const SizedBox(height: 20),
            TextFormField(
              controller: _merekController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Merek & Tipe Motor',
                hintText: 'Contoh: Honda Vario 160',
                prefixIcon: Icon(Icons.two_wheeler_rounded),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Merek motor wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _platController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Plat Nomor',
                hintText: 'Contoh: DK 1234 AB',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Plat nomor wajib diisi';
                }
                if (value.trim().length < 4) {
                  return 'Plat nomor terlalu pendek';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tarifController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tarif Sewa Harian (Rp)',
                hintText: '75000',
                prefixIcon: Icon(Icons.payments_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Tarif harian wajib diisi';
                }
                final parsed = int.tryParse(value.trim());
                if (parsed == null || parsed <= 0) {
                  return 'Masukkan angka tarif yang valid (> 0)';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Motor'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPicker(ColorScheme colorScheme) {
    final hasFile = _fotoPath != null &&
        _fotoPath!.isNotEmpty &&
        File(_fotoPath!).existsSync();

    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 160,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: hasFile
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.file(
                    File(_fotoPath!),
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.two_wheeler_rounded,
                      size: 48,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Foto Motor (Opsional)',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Galeri'),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: const Text('Kamera'),
            ),
            if (hasFile) ...[
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => setState(() => _fotoPath = null),
                icon: Icon(Icons.delete_outline, color: colorScheme.error),
                tooltip: 'Hapus Foto',
              ),
            ],
          ],
        ),
      ],
    );
  }
}
