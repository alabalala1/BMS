import 'package:flutter/material.dart';
import '../../models/network_device.dart';

class DeviceFormDialog extends StatefulWidget {
  final NetworkDevice? existingDevice;
  final String projectId;

  const DeviceFormDialog({
    super.key,
    this.existingDevice,
    required this.projectId,
  });

  @override
  State<DeviceFormDialog> createState() => _DeviceFormDialogState();
}

class _DeviceFormDialogState extends State<DeviceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _ipController;
  late TextEditingController _macController;
  late TextEditingController _nameController;
  late TextEditingController _makeController;
  late TextEditingController _typeController;
  late TextEditingController _locationController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  String _state = 'UP';

  @override
  void initState() {
    super.initState();
    final d = widget.existingDevice;
    _ipController = TextEditingController(text: d?.ipAddress ?? '');
    _macController = TextEditingController(text: d?.macAddress ?? '');
    _nameController = TextEditingController(text: d?.name ?? d?.hostname ?? '');
    _makeController = TextEditingController(text: d?.make ?? '');
    _typeController = TextEditingController(text: d?.type ?? 'Generic');
    _locationController = TextEditingController(text: d?.physicalLocation ?? '');
    _usernameController = TextEditingController(text: d?.username ?? '');
    _passwordController = TextEditingController(text: d?.password ?? '');
    if (d != null) {
      _state = d.state.toUpperCase() == 'UP' ? 'UP' : 'DOWN';
    }
  }

  @override
  void dispose() {
    _ipController.dispose();
    _macController.dispose();
    _nameController.dispose();
    _makeController.dispose();
    _typeController.dispose();
    _locationController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final newDevice = NetworkDevice(
        id: widget.existingDevice?.id,
        projectId: widget.projectId,
        ipAddress: _ipController.text.trim(),
        macAddress: _macController.text.trim(),
        name: _nameController.text.trim(),
        hostname: widget.existingDevice?.hostname,
        make: _makeController.text.trim(),
        model: widget.existingDevice?.model,
        type: _typeController.text.trim(),
        state: _state,
        firstSeen: widget.existingDevice?.firstSeen ?? DateTime.now().toIso8601String(),
        physicalLocation: _locationController.text.trim(),
        username: _usernameController.text.trim(),
        password: _passwordController.text.trim(),
      );
      Navigator.of(context).pop(newDevice);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existingDevice == null ? 'إضافة جهاز جديد' : 'تعديل الجهاز',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ipController,
                decoration: const InputDecoration(labelText: 'عنوان IP (مطلوب)', border: OutlineInputBorder()),
                validator: (val) => val == null || val.isEmpty ? 'يرجى إدخال عنوان IP' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'اسم الجهاز', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _typeController,
                      decoration: const InputDecoration(labelText: 'النوع (Router...)', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _state,
                      decoration: const InputDecoration(labelText: 'الحالة', border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: 'UP', child: Text('متصل (UP)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'DOWN', child: Text('غير متصل (DOWN)', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _state = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _macController,
                decoration: const InputDecoration(labelText: 'الـ MAC Address', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'الموقع الفيزيائي (اختياري)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(labelText: 'اسم المستخدم', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'كلمة المرور', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _save,
                    child: const Text('حفظ'),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
