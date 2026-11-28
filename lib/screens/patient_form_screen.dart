import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/patient.dart';
import '../services/patient_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Form tambah (Create) dan ubah (Update) pasien.
/// - patient == null  -> mode TAMBAH  -> PatientService.create()
/// - patient != null  -> mode UBAH    -> PatientService.update()  (+ tombol hapus)
class PatientFormScreen extends StatefulWidget {
  final Patient? patient;
  const PatientFormScreen({super.key, this.patient});

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rm = TextEditingController();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _complaint = TextEditingController();
  String _gender = 'L';
  bool _saving = false;

  bool get _isEdit => widget.patient != null;

  @override
  void initState() {
    super.initState();
    final p = widget.patient;
    if (p != null) {
      _rm.text = p.medicalRecordNo;
      _name.text = p.fullName;
      _age.text = p.age.toString();
      _complaint.text = p.complaint ?? '';
      _gender = p.gender;
    }
  }

  @override
  void dispose() {
    _rm.dispose();
    _name.dispose();
    _age.dispose();
    _complaint.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final age = int.parse(_age.text.trim());
      if (_isEdit) {
        await PatientService.update(
          id: widget.patient!.id,
          medicalRecordNo: _rm.text,
          fullName: _name.text,
          age: age,
          gender: _gender,
          complaint: _complaint.text,
        );
      } else {
        await PatientService.create(
          medicalRecordNo: _rm.text,
          fullName: _name.text,
          age: age,
          gender: _gender,
          complaint: _complaint.text,
        );
      }
      if (!mounted) return;
      showSnack(
        context,
        _isEdit ? 'Data pasien diperbarui' : 'Pasien ditambahkan',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pasien ini?'),
        content: const Text('Data akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.statusParasitized),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await PatientService.delete(widget.patient!.id);
      if (!mounted) return;
      showSnack(context, 'Pasien dihapus');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Ubah Data Pasien' : 'Tambah Pasien',
          style: AppTheme.titleMedium,
        ),
        actions: [
          if (_isEdit)
            IconButton(
              onPressed: _delete,
              tooltip: 'Hapus',
              icon: const Icon(
                Icons.delete_outline,
                color: AppTheme.statusParasitized,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _rm,
                    textInputAction: TextInputAction.next,
                    decoration: appInputDecoration(
                      'Nomor rekam medis (mis. RM-0005)',
                      icon: Icons.badge_outlined,
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Nomor RM wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: appInputDecoration(
                      'Nama lengkap',
                      icon: Icons.person_outline,
                    ),
                    validator: (v) =>
                        (v ?? '').trim().length < 2 ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: appInputDecoration(
                      'Umur (tahun)',
                      icon: Icons.cake_outlined,
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null) return 'Umur wajib diisi';
                      if (n < 0 || n > 120) return 'Umur tidak valid (0–120)';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const SectionLabel('Jenis kelamin'),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'L',
                        label: Text('Laki-laki'),
                        icon: Icon(Icons.male),
                      ),
                      ButtonSegment(
                        value: 'P',
                        label: Text('Perempuan'),
                        icon: Icon(Icons.female),
                      ),
                    ],
                    selected: {_gender},
                    onSelectionChanged: (s) =>
                        setState(() => _gender = s.first),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _complaint,
                    maxLines: 4,
                    decoration: appInputDecoration(
                      'Keluhan / catatan (opsional)',
                      icon: Icons.notes_outlined,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: _isEdit ? 'Simpan Perubahan' : 'Simpan Pasien',
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
