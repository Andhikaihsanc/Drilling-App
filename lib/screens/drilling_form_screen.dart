import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/drilling_activity.dart';
import '../providers/drilling_provider.dart';
import '../widgets/sensor_reading_box.dart';

class DrillingFormScreen extends StatefulWidget {
  final DrillingActivity? initialActivity;

  const DrillingFormScreen({
    super.key,
    this.initialActivity,
  });

  @override
  State<DrillingFormScreen> createState() => _DrillingFormScreenState();
}

class _DrillingFormScreenState extends State<DrillingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _holeIdController = TextEditingController();

  double? _accelX, _accelY, _accelZ;
  double? _gyroX, _gyroY, _gyroZ;
  File? _imageFile;
  int? _imageSizeBytes;
  String? _selectedStatus;
  bool _requireSubmitValidation = false;

  bool _isReadingAccel = false;
  bool _isReadingGyro = false;
  bool _isPickingImage = false;
  bool _isSaving = false;

  bool get _isEditingDraft => widget.initialActivity != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialActivity;
    if (initial != null) {
      _dateController.text = initial.date;
      _holeIdController.text = initial.holeId;
      _accelX = initial.accelX;
      _accelY = initial.accelY;
      _accelZ = initial.accelZ;
      _gyroX = initial.gyroX;
      _gyroY = initial.gyroY;
      _gyroZ = initial.gyroZ;
      if (initial.status == 'Complete' || initial.status == 'Not Complete') {
        _selectedStatus = initial.status;
      }

      if (initial.imagePath != null && initial.imagePath!.isNotEmpty) {
        final file = File(initial.imagePath!);
        if (file.existsSync()) {
          _imageFile = file;
          _imageSizeBytes = file.lengthSync();
        }
      }
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _holeIdController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _dateController.text = DateFormat('dd MMMM yyyy').format(picked);
      });
    }
  }

  Future<void> _captureAccelerometer() async {
    setState(() => _isReadingAccel = true);
    try {
      final reading = await context.read<DrillingProvider>().readAccelerometer();
      if (!mounted) return;
      setState(() {
        _accelX = reading.x;
        _accelY = reading.y;
        _accelZ = reading.z;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal membaca sensor Accelerometer: $e');
    } finally {
      if (mounted) setState(() => _isReadingAccel = false);
    }
  }

  Future<void> _captureGyroscope() async {
    setState(() => _isReadingGyro = true);
    try {
      final reading = await context.read<DrillingProvider>().readGyroscope();
      if (!mounted) return;
      setState(() {
        _gyroX = reading.x;
        _gyroY = reading.y;
        _gyroZ = reading.z;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal membaca sensor Gyroscope: $e');
    } finally {
      if (mounted) setState(() => _isReadingGyro = false);
    }
  }

  Future<void> _showImageSourceSheet() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handlePickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handlePickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handlePickImage(ImageSource source) async {
    setState(() => _isPickingImage = true);
    try {
      final file =
          await context.read<DrillingProvider>().captureOrPickImage(source);
      if (!mounted) return;

      if (file == null) {
        _showSnackBar(
          'Gambar tidak dipilih atau ukuran gagal dikompresi di bawah 100 KB.',
        );
        return;
      }

      final size = await file.length();
      setState(() {
        _imageFile = file;
        _imageSizeBytes = size;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal mengambil gambar: $e');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  bool _validateAllRequiredForSubmit() {
    setState(() => _requireSubmitValidation = true);
    final formValid = _formKey.currentState!.validate();
    if (!formValid) return false;

    final hasAccel = _accelX != null && _accelY != null && _accelZ != null;
    if (!hasAccel) {
      _showSnackBar(
        'Nilai Accelerometer (X, Y, Z) wajib diambil sebelum Submit.',
      );
      return false;
    }

    final hasGyro = _gyroX != null && _gyroY != null && _gyroZ != null;
    if (!hasGyro) {
      _showSnackBar('Nilai Gyroscope (X, Y, Z) wajib diambil sebelum Submit.');
      return false;
    }

    if (_imageFile == null) {
      _showSnackBar('Foto (< 100 KB) wajib diambil sebelum Submit.');
      return false;
    }

    return true;
  }

  Future<void> _saveForm({required String syncStatus}) async {
    final isSubmit = syncStatus == 'submitted';
    if (isSubmit && !_validateAllRequiredForSubmit()) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      final provider = context.read<DrillingProvider>();
      final dateValue = _dateController.text.trim();
      final holeIdValue = _holeIdController.text.trim();
      final statusValue = _selectedStatus ?? 'Not Complete';

      if (_isEditingDraft && widget.initialActivity!.id != null) {
        await provider.updateActivity(
          id: widget.initialActivity!.id!,
          createdAt: widget.initialActivity!.createdAt,
          date: dateValue,
          holeId: holeIdValue,
          status: statusValue,
          syncStatus: syncStatus,
          accelX: _accelX,
          accelY: _accelY,
          accelZ: _accelZ,
          gyroX: _gyroX,
          gyroY: _gyroY,
          gyroZ: _gyroZ,
          imagePath: _imageFile?.path,
        );
      } else {
        await provider.saveActivity(
          date: dateValue,
          holeId: holeIdValue,
          status: statusValue,
          syncStatus: syncStatus,
          accelX: _accelX,
          accelY: _accelY,
          accelZ: _accelZ,
          gyroX: _gyroX,
          gyroY: _gyroY,
          gyroZ: _gyroZ,
          imagePath: _imageFile?.path,
        );
      }

      if (!mounted) return;
      _showSnackBar(
        isSubmit
            ? 'Data berhasil di-Submit ke Tab Online.'
            : 'Draft berhasil disimpan ke Tab Offline.',
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Terjadi kesalahan saat menyimpan data: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizeInKb = _imageSizeBytes != null
        ? (_imageSizeBytes! / 1024).toStringAsFixed(1)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditingDraft ? 'Edit Draft Aktivitas' : 'Form Aktivitas Drilling',
        ),
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : () => _saveForm(syncStatus: 'draft'),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save as Draft'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        hintText: 'Pilih tanggal aktivitas',
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      validator: (value) {
                        if (!_requireSubmitValidation) return null;
                        if (value == null || value.trim().isEmpty) {
                          return 'Tanggal wajib dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _holeIdController,
                      decoration: const InputDecoration(
                        labelText: 'Hole ID',
                        hintText: 'Contoh: DH-001A',
                        prefixIcon: Icon(Icons.tag),
                      ),
                      validator: (value) {
                        if (!_requireSubmitValidation) return null;
                        if (value == null || value.trim().isEmpty) {
                          return 'Hole ID wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    SensorReadingBox(
                      title: 'Accelerometer',
                      buttonLabel: 'Get Accelerometer',
                      icon: Icons.speed_outlined,
                      x: _accelX,
                      y: _accelY,
                      z: _accelZ,
                      isLoading: _isReadingAccel,
                      onCapture: _captureAccelerometer,
                    ),
                    const SizedBox(height: 16),
                    SensorReadingBox(
                      title: 'Gyroscope',
                      buttonLabel: 'Get Gyroscope',
                      icon: Icons.screen_rotation_outlined,
                      x: _gyroX,
                      y: _gyroY,
                      z: _gyroZ,
                      isLoading: _isReadingGyro,
                      onCapture: _captureGyroscope,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.image_outlined, size: 20),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Foto Aktivitas (Maks. < 100 KB)',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isPickingImage
                                    ? null
                                    : _showImageSourceSheet,
                                icon: _isPickingImage
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 18,
                                      ),
                                label: const Text('Take a Picture'),
                              ),
                            ],
                          ),
                          if (_imageFile != null) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                _imageFile!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Ukuran file: $sizeInKb KB (< 100 KB)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      hint: const Text('Pilih status'),
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.check_circle_outline),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Complete',
                          child: Text('Complete'),
                        ),
                        DropdownMenuItem(
                          value: 'Not Complete',
                          child: Text('Not Complete'),
                        ),
                      ],
                      validator: (value) {
                        if (!_requireSubmitValidation) return null;
                        if (value == null || value.isEmpty) {
                          return 'Status wajib dipilih';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() => _selectedStatus = value);
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => _saveForm(syncStatus: 'submitted'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: const Text(
                        'Submit',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}