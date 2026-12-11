import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/drilling_activity.dart';
import '../providers/drilling_provider.dart';
import '../services/media_service.dart';
import '../widgets/full_screen_image_viewer.dart';
import '../widgets/sensor_reading_box.dart';

class DrillingFormScreen extends StatefulWidget {
  final DrillingActivity? initialActivity;

  const DrillingFormScreen({super.key, this.initialActivity});

  @override
  State<DrillingFormScreen> createState() => _DrillingFormScreenState();
}

class _DrillingFormScreenState extends State<DrillingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _holeIdController = TextEditingController();
  final _notesController = TextEditingController();

  double? _accelX, _accelY, _accelZ;
  double? _gyroX, _gyroY, _gyroZ;
  int _accelSampleCount = 0;
  int _gyroSampleCount = 0;
  double? _accelStdDev;
  double? _gyroStdDev;
  File? _imageFile;
  int? _imageSizeBytes;
  String? _initialImagePath;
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
      _notesController.text = initial.notes ?? '';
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
          _initialImagePath = file.path;
        }
      }
    }

    _dateController.addListener(_onFieldChanged);
    _holeIdController.addListener(_onFieldChanged);
    _notesController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (!mounted) return;
    setState(() {});
  }

  bool get _hasChanges {
    final initial = widget.initialActivity;
    if (initial == null) return true;

    if (_dateController.text.trim() != initial.date.trim()) return true;
    if (_holeIdController.text.trim() != initial.holeId.trim()) return true;
    if (_notesController.text.trim() != (initial.notes ?? '').trim()) {
      return true;
    }
    if (_accelX != initial.accelX ||
        _accelY != initial.accelY ||
        _accelZ != initial.accelZ) {
      return true;
    }
    if (_gyroX != initial.gyroX ||
        _gyroY != initial.gyroY ||
        _gyroZ != initial.gyroZ) {
      return true;
    }

    final initialStatus =
        (initial.status == 'Complete' || initial.status == 'Not Complete')
        ? initial.status
        : null;
    if (_selectedStatus != initialStatus) return true;

    if ((_imageFile?.path ?? '') != (_initialImagePath ?? '')) return true;

    return false;
  }

  @override
  void dispose() {
    _dateController.dispose();
    _holeIdController.dispose();
    _notesController.dispose();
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

    if (picked != null && mounted) {
      setState(() {
        _dateController.text = DateFormat('dd MMMM yyyy').format(picked);
      });
    }
  }

  Future<void> _captureAccelerometer() async {
    setState(() => _isReadingAccel = true);
    try {
      final reading = await context
          .read<DrillingProvider>()
          .readAccelerometer();
      if (!mounted) return;
      setState(() {
        _accelX = reading.x;
        _accelY = reading.y;
        _accelZ = reading.z;
        _accelSampleCount = reading.sampleCount;
        _accelStdDev = reading.stdDev;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Failed to read Accelerometer sensor: $e');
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
        _gyroSampleCount = reading.sampleCount;
        _gyroStdDev = reading.stdDev;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Failed to read Gyroscope sensor: $e');
    } finally {
      if (mounted) setState(() => _isReadingGyro = false);
    }
  }

  Future<void> _showImageSourceSheet() async {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Add activity photo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take from Camera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handlePickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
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
      final file = await context.read<DrillingProvider>().captureOrPickImage(
        source,
      );
      if (!mounted) return;

      if (file == null) {
        _showSnackBar('No image selected.');
        return;
      }

      final size = await file.length();
      if (!mounted) return;
      if (size <= 0 || size >= MediaService.maxFileSizeBytes) {
        _showSnackBar(
          'The image must be smaller than 100 KB. Please try another photo.',
        );
        return;
      }
      setState(() {
        _imageFile = file;
        _imageSizeBytes = size;
      });
    } on MediaValidationException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Failed to capture image: $e');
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
        'Accelerometer values (X, Y, Z) are required before submitting.',
      );
      return false;
    }

    final hasGyro = _gyroX != null && _gyroY != null && _gyroZ != null;
    if (!hasGyro) {
      _showSnackBar(
        'Gyroscope values (X, Y, Z) are required before submitting.',
      );
      return false;
    }

    if (_imageFile == null) {
      _showSnackBar('A photo (< 100 KB) is required before submitting.');
      return false;
    }

    return true;
  }

  Future<void> _confirmAndSubmit() async {
    if (_isSaving || _isPickingImage || _isReadingAccel || _isReadingGyro) {
      return;
    }
    if (!_validateAllRequiredForSubmit()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Submit Activity'),
          content: const Text(
            'Are you sure you want to submit this activity? '
            'It will be moved to the Online tab.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await _saveForm(syncStatus: 'submitted');
  }

  Future<void> _saveForm({required String syncStatus}) async {
    if (_isSaving || _isPickingImage || _isReadingAccel || _isReadingGyro) {
      return;
    }
    final isSubmit = syncStatus == 'submitted';
    if (isSubmit && !_validateAllRequiredForSubmit()) {
      return;
    }
    if (!isSubmit) {
      setState(() => _requireSubmitValidation = false);
      final draftValid = _formKey.currentState!.validate();
      if (!draftValid) {
        _showSnackBar('Hole ID is required to save a draft.');
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final provider = context.read<DrillingProvider>();
      final dateValue = _dateController.text.trim();
      final holeIdValue = _holeIdController.text.trim();
      final notesValue = _notesController.text.trim();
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
          submittedAt: widget.initialActivity!.submittedAt,
          notes: notesValue,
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
          notes: notesValue,
        );
      }

      if (!mounted) return;
      _showSnackBar(
        isSubmit
            ? 'Data submitted to the Online tab.'
            : 'Draft saved to the Offline tab.',
      );
      Navigator.pop(context, syncStatus);
    } catch (e) {
      if (!mounted) return;
      debugPrint('Failed to save activity: $e');
      _showSnackBar('An error occurred while saving data: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _formatTimestamp(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy, HH:mm').format(parsed.toLocal());
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final sizeInKb = _imageSizeBytes != null
        ? (_imageSizeBytes! / 1024).toStringAsFixed(1)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditingDraft ? 'Edit Draft' : 'Add Activity'),
        actions: [
          TextButton.icon(
            onPressed:
                (_isSaving ||
                    _isPickingImage ||
                    _isReadingAccel ||
                    _isReadingGyro ||
                    (_isEditingDraft && !_hasChanges))
                ? null
                : () => _saveForm(syncStatus: 'draft'),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save as Draft'),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: colorScheme.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 648),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        (_isSaving ||
                            _isPickingImage ||
                            _isReadingAccel ||
                            _isReadingGyro)
                        ? null
                        : _confirmAndSubmit,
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
                      'Submit activity',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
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
                    const _SectionHeading(
                      title: 'Activity information',
                      subtitle: 'Enter the date and drilling hole ID.',
                    ),
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        hintText: 'Select activity date',
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      validator: (value) {
                        if (!_requireSubmitValidation) return null;
                        if (value == null || value.trim().isEmpty) {
                          return 'Date is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _holeIdController,
                      decoration: const InputDecoration(
                        labelText: 'Hole ID',
                        hintText: 'Example: DH-001A',
                        prefixIcon: Icon(Icons.tag),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Hole ID is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const _SectionHeading(
                      title: 'Sensor readings',
                      subtitle: 'Capture each reading from your device.',
                    ),
                    SensorReadingBox(
                      title: 'Accelerometer',
                      buttonLabel: 'Capture',
                      icon: Icons.speed_outlined,
                      x: _accelX,
                      y: _accelY,
                      z: _accelZ,
                      isLoading: _isReadingAccel,
                      onCapture: _captureAccelerometer,
                      sampleCount: _accelSampleCount,
                      stdDev: _accelStdDev,
                    ),
                    const SizedBox(height: 16),
                    SensorReadingBox(
                      title: 'Gyroscope',
                      buttonLabel: 'Capture',
                      icon: Icons.screen_rotation_outlined,
                      x: _gyroX,
                      y: _gyroY,
                      z: _gyroZ,
                      isLoading: _isReadingGyro,
                      onCapture: _captureGyroscope,
                      sampleCount: _gyroSampleCount,
                      stdDev: _gyroStdDev,
                    ),
                    const SizedBox(height: 16),
                    const _SectionHeading(
                      title: 'Documentation',
                      subtitle:
                          'Attach a photo and select the activity status.',
                    ),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Activity photo',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Camera or gallery · Under 100 KB',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isPickingImage
                                ? null
                                : _showImageSourceSheet,
                            icon: _isPickingImage
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              _isPickingImage
                                  ? 'Processing…'
                                  : _imageFile == null
                                  ? 'Add photo'
                                  : 'Replace photo',
                            ),
                          ),
                          if (_imageFile != null) ...[
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: () => showFullScreenImage(
                                context,
                                _imageFile!.path,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    Image.file(
                                      _imageFile!,
                                      height: 180,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                    Container(
                                      margin: const EdgeInsets.all(8),
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.fullscreen,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'File size: $sizeInKb KB (< 100 KB)',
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
                      isExpanded: true,
                      dropdownColor: colorScheme.surface,
                      style: TextStyle(color: colorScheme.onSurface),
                      hint: Text(
                        'Select status',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.check_circle_outline),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'Complete',
                          child: Text(
                            'Complete',
                            style: TextStyle(color: colorScheme.onSurface),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Not Complete',
                          child: Text(
                            'Not Complete',
                            style: TextStyle(color: colorScheme.onSurface),
                          ),
                        ),
                      ],
                      validator: (value) {
                        if (!_requireSubmitValidation) return null;
                        if (value == null || value.isEmpty) {
                          return 'Status is required';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() => _selectedStatus = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                        hintText: 'Add any additional details',
                        alignLabelWithHint: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 48),
                          child: Icon(Icons.notes_outlined),
                        ),
                      ),
                    ),
                    if (_isEditingDraft && widget.initialActivity != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Created: ${_formatTimestamp(widget.initialActivity!.createdAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (widget.initialActivity!.submittedAt != null)
                        Text(
                          'Submitted: ${_formatTimestamp(widget.initialActivity!.submittedAt!)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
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

class _SectionHeading extends StatelessWidget {
  final String title, subtitle;
  const _SectionHeading({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
