import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/network_device.dart';
import '../../../../core/database/database_helper.dart';
import '../../services/network_report_service.dart';
import 'device_form_dialog.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NetworkTab extends StatefulWidget {
  final String projectId;
  
  const NetworkTab({super.key, required this.projectId});

  @override
  State<NetworkTab> createState() => _NetworkTabState();
}

class _NetworkTabState extends State<NetworkTab> {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  static const String _passwordKeyPrefix = 'network_device_password_';
  List<NetworkDevice> allDevices = [];
  List<NetworkDevice> filteredDevices = [];
  bool isLoading = true;

  // Filtering
  String searchQuery = '';
  String? selectedSubnet;
  String? selectedType;
  List<String> subnets = [];
  List<String> deviceTypes = [];

  // Multi-selection
  bool isSelectionMode = false;
  Set<int> selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() => isLoading = true);
    try {
      final maps = await DatabaseHelper.instance.getNetworkDevicesByProject(widget.projectId);
      allDevices = await Future.wait(maps.map((m) async {
        final device = NetworkDevice.fromMap(m);
        if (device.id == null) return device;

        // Migrate legacy plaintext values on read, then remove them from SQLite.
        final legacyPassword = m['password'] as String?;
        var password = await _secureStorage.read(
            key: '$_passwordKeyPrefix${device.id}');
        if ((password == null || password.isEmpty) &&
            legacyPassword != null && legacyPassword.isNotEmpty) {
          password = legacyPassword;
          await _secureStorage.write(
              key: '$_passwordKeyPrefix${device.id}', value: password);
          await DatabaseHelper.instance.updateNetworkDevice(
              {...m, 'password': null});
        }
        return NetworkDevice(
          id: device.id,
          projectId: device.projectId,
          ipAddress: device.ipAddress,
          macAddress: device.macAddress,
          name: device.name,
          make: device.make,
          model: device.model,
          hostname: device.hostname,
          type: device.type,
          state: device.state,
          firstSeen: device.firstSeen,
          physicalLocation: device.physicalLocation,
          username: device.username,
          password: password,
        );
      }));
      _extractFilters();
      _applyFilters();
    } catch (e) {
      debugPrint('Error loading devices: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _extractFilters() {
    Set<String> subSet = {};
    Set<String> typeSet = {};
    for (var d in allDevices) {
      if (d.type != null && d.type!.isNotEmpty) typeSet.add(d.type!);
      
      int lastDotIndex = d.ipAddress.lastIndexOf('.');
      if (lastDotIndex != -1) {
        String sub = d.ipAddress.substring(0, lastDotIndex);
        subSet.add('$sub.0/24');
      }
    }
    subnets = subSet.toList()..sort();
    deviceTypes = typeSet.toList()..sort();
    
    if (selectedSubnet != null && !subnets.contains(selectedSubnet)) selectedSubnet = null;
    if (selectedType != null && !deviceTypes.contains(selectedType)) selectedType = null;
  }

  void _applyFilters() {
    filteredDevices = allDevices.where((d) {
      bool matchesSearch = searchQuery.isEmpty ||
          d.ipAddress.toLowerCase().contains(searchQuery) ||
          (d.macAddress?.toLowerCase().contains(searchQuery) ?? false) ||
          (d.name?.toLowerCase().contains(searchQuery) ?? false) ||
          (d.hostname?.toLowerCase().contains(searchQuery) ?? false);
      
      bool matchesSubnet = true;
      if (selectedSubnet != null) {
        String baseIp = selectedSubnet!.replaceAll('.0/24', '');
        matchesSubnet = d.ipAddress.startsWith('$baseIp.');
      }

      bool matchesType = true;
      if (selectedType != null) {
        matchesType = d.type == selectedType;
      }

      return matchesSearch && matchesSubnet && matchesType;
    }).toList();

    _sortDevices();
  }

  void _sortDevices() {
    filteredDevices.sort((a, b) {
      return _ipToInt(a.ipAddress).compareTo(_ipToInt(b.ipAddress));
    });
  }

  int _ipToInt(String ip) {
    try {
      List<String> parts = ip.split('.');
      if (parts.length != 4) return 0;
      int res = 0;
      for (int i = 0; i < 4; i++) {
        res += (int.parse(parts[i]) << (24 - (8 * i)));
      }
      return res;
    } catch (_) {
      return 0;
    }
  }

  void _toggleSelection(int? id) {
    if (id == null) return;
    setState(() {
      if (selectedIds.contains(id)) {
        selectedIds.remove(id);
        if (selectedIds.isEmpty) isSelectionMode = false;
      } else {
        selectedIds.add(id);
      }
    });
  }

  Future<void> _bulkDelete() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف ${selectedIds.length} جهاز/أجهزة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => isLoading = true);
      for (int id in selectedIds) {
        await DatabaseHelper.instance.deleteNetworkDevice(id);
        await _secureStorage.delete(key: '$_passwordKeyPrefix$id');
      }
      selectedIds.clear();
      isSelectionMode = false;
      await _loadDevices();
    }
  }

  Future<void> _openDeviceForm([NetworkDevice? device]) async {
    final result = await showDialog<NetworkDevice>(
      context: context,
      builder: (ctx) => DeviceFormDialog(projectId: widget.projectId, existingDevice: device),
    );

    if (result != null) {
      int? deviceId = result.id;
      if (result.id == null) {
        deviceId = await DatabaseHelper.instance.insertNetworkDevice(result.toMap());
      } else {
        await DatabaseHelper.instance.updateNetworkDevice(result.toMap());
      }
      if (deviceId != null) {
        final secretKey = '$_passwordKeyPrefix$deviceId';
        if (result.password == null || result.password!.isEmpty) {
          await _secureStorage.delete(key: secretKey);
        } else {
          await _secureStorage.write(key: secretKey, value: result.password!);
        }
      }
      await _loadDevices();
    }
  }

  Future<void> _importJSON() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() => isLoading = true);
        File file = File(result.files.single.path!);
        String content = await file.readAsString();
        
        Map<String, dynamic> data = jsonDecode(content);
        if (data.containsKey('devices') && data['devices'] is List) {
          List<dynamic> jsonDevices = data['devices'];
          int imported = 0;
          for (var item in jsonDevices) {
             final device = NetworkDevice.fromFingJson(item, widget.projectId);
             await DatabaseHelper.instance.insertNetworkDevice(device.toMap());
             imported++;
          }
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم استيراد $imported جهاز بنجاح')));
          }
          await _loadDevices();
        } else {
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ملف JSON غير صالح أو لا يحتوي على أجهزة')));
          }
        }
      }
    } catch (e) {
      debugPrint('Import Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء الاستيراد')));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _exportToPDF() async {
    bool? includeProjectData = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات تصدير التقرير'),
        content: const Text('هل ترغب بتضمين بيانات المشروع (اسم المشروع واسم العميل) في التقرير؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا (تقرير فقط)'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، تضمين'),
          ),
        ],
      ),
    );

    if (includeProjectData != null) {
      await NetworkReportService.generateAndPreviewReport(
        devices: filteredDevices,
        includeProjectData: includeProjectData,
        projectId: widget.projectId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: isSelectionMode
          ? AppBar(
              backgroundColor: Colors.blue.withValues(alpha: 0.2),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    isSelectionMode = false;
                    selectedIds.clear();
                  });
                },
              ),
              title: Text('${selectedIds.length} محدد'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: _bulkDelete,
                )
              ],
            )
          : PreferredSize(
              preferredSize: const Size.fromHeight(130),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'البحث بـ IP, MAC, الاسم...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                      onChanged: (val) {
                        setState(() {
                          searchQuery = val.toLowerCase();
                          _applyFilters();
                        });
                      },
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        DropdownButton<String>(
                          hint: const Text('تصفية بالشبكة (Subnet)'),
                          value: selectedSubnet,
                          items: [
                            const DropdownMenuItem<String>(value: null, child: Text('الكل')),
                            ...subnets.map((e) => DropdownMenuItem(value: e, child: Text(e))),
                          ],
                          onChanged: (val) {
                            setState(() {
                              selectedSubnet = val;
                              _applyFilters();
                            });
                          },
                        ),
                        const SizedBox(width: 16),
                        DropdownButton<String>(
                          hint: const Text('تصفية بنوع الجهاز'),
                          value: selectedType,
                          items: [
                            const DropdownMenuItem<String>(value: null, child: Text('الكل')),
                            ...deviceTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))),
                          ],
                          onChanged: (val) {
                            setState(() {
                              selectedType = val;
                              _applyFilters();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : filteredDevices.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.router, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text('لا توجد أجهزة مضافة أو لم يتم العثور على نتائج', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _importJSON,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('استيراد من تطبيق فحص الشبكة (JSON)'),
                      )
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80, left: 8, right: 8, top: 8), // Padding for FAB
                  itemCount: filteredDevices.length,
                  itemBuilder: (context, index) {
                    final device = filteredDevices[index];
                    bool isSelected = selectedIds.contains(device.id);

                    return Card(
                      color: isSelected ? Colors.blue.withValues(alpha: 0.1) : null,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        onTap: () {
                          if (isSelectionMode) {
                            _toggleSelection(device.id);
                          } else {
                            _openDeviceForm(device);
                          }
                        },
                        onLongPress: () {
                          if (!isSelectionMode) {
                            setState(() {
                              isSelectionMode = true;
                              selectedIds.add(device.id!);
                            });
                          }
                        },
                        leading: isSelectionMode
                            ? Checkbox(
                                value: isSelected,
                                onChanged: (val) => _toggleSelection(device.id),
                              )
                            : CircleAvatar(
                                backgroundColor: device.state.toUpperCase() == 'UP' ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                                child: Icon(
                                  _getIconForType(device.type),
                                  color: device.state.toUpperCase() == 'UP' ? Colors.green : Colors.red,
                                ),
                              ),
                        title: Text(device.name ?? device.hostname ?? 'Unknown Device'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('IP: ${device.ipAddress} | MAC: ${device.macAddress ?? "N/A"}'),
                            if (device.physicalLocation != null && device.physicalLocation!.isNotEmpty)
                              Text('📍 ${device.physicalLocation}', style: const TextStyle(color: Colors.blueGrey)),
                            if (device.username != null && device.username!.isNotEmpty)
                              Text('👤 ${device.username}', style: const TextStyle(color: Colors.deepPurple)),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: !isSelectionMode
                            ? PopupMenuButton<String>(
                                onSelected: (val) {
                                  if (val == 'delete') {
                                    setState(() {
                                      selectedIds.clear();
                                      selectedIds.add(device.id!);
                                      _bulkDelete();
                                    });
                                  } else if (val == 'edit') {
                                    _openDeviceForm(device);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(value: 'edit', child: Text('تعديل البيانات')),
                                  const PopupMenuItem(value: 'delete', child: Text('حذف الجهاز', style: TextStyle(color: Colors.red))),
                                ],
                              )
                            : null,
                      ),
                    );
                  },
                ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'exportPdfFab',
            mini: true,
            onPressed: _exportToPDF,
            tooltip: 'تصدير PDF',
            child: const Icon(Icons.picture_as_pdf),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'importFab',
            mini: true,
            onPressed: _importJSON,
            tooltip: 'استيراد JSON',
            child: const Icon(Icons.upload_file),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            heroTag: 'addFab',
            onPressed: () => _openDeviceForm(),
            icon: const Icon(Icons.add),
            label: const Text('إضافة جهاز'),
          ),
        ],
      ),
    );
  }

  IconData _getIconForType(String? type) {
    if (type == null) return Icons.device_unknown;
    switch (type.toLowerCase()) {
      case 'router': return Icons.router;
      case 'mobile': return Icons.phone_android;
      case 'laptop': return Icons.laptop;
      case 'television': return Icons.tv;
      case 'tablet': return Icons.tablet_mac;
      case 'ip camera': return Icons.camera_alt;
      case 'wi-fi': return Icons.wifi;
      case 'nas': return Icons.storage;
      default: return Icons.devices;
    }
  }
}
