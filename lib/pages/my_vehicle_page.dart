import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyVehiclePage extends StatefulWidget {
  const MyVehiclePage({super.key});

  @override
  State<MyVehiclePage> createState() => _MyVehiclePageState();
}

class _MyVehiclePageState extends State<MyVehiclePage> {
  List<dynamic> vehicleList = [];
  bool loading = true;
  String? username;
  String? realName;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadVehicles();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      username = prefs.getString('username');
      realName = prefs.getString('realName');
    });
    try {
      final response = await DioUtil.get('/user/info');
      if (response.data['code'] == 200 && mounted) {
        final data = response.data['data'];
        setState(() {
          username = data['username'];
          realName = data['realName'];
        });
      }
    } catch (_) {}
  }

  Future<void> _loadVehicles() async {
    try {
      final response = await DioUtil.get('/vehicle/my');
      if (response.data['code'] == 200) {
        setState(() {
          vehicleList = _extractList(response.data['data']);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载失败：$e')),
        );
      }
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) return data['records'] is List ? data['records'] as List : [];
    return [];
  }

  Future<void> _showVehicleForm([Map<String, dynamic>? vehicle]) async {
    final plateNumberController = TextEditingController(text: vehicle?['plateNumber'] ?? '');
    final loadCapacityController = TextEditingController(text: vehicle?['loadCapacity']?.toString() ?? '');
    final volumeCapacityController = TextEditingController(text: vehicle?['volumeCapacity']?.toString() ?? '');
    final driverNameController = TextEditingController(text: vehicle?['driverName'] ?? realName ?? username ?? '');
    final driverPhoneController = TextEditingController(text: vehicle?['driverPhone'] ?? '');
    final startAddressController = TextEditingController(text: vehicle?['startAddress'] ?? '');
    final endAddressController = TextEditingController(text: vehicle?['endAddress'] ?? '');
    final remarkController = TextEditingController(text: vehicle?['remark'] ?? '');

    String selectedVehicleType = vehicle?['vehicleType'] ?? '厢式货车';
    final otherVehicleTypeController = TextEditingController();
    bool isOtherType = !['厢式货车', '平板车', '高栏车', '冷藏车', '集装箱车', '罐车'].contains(selectedVehicleType);
    if (isOtherType) {
      otherVehicleTypeController.text = selectedVehicleType;
      selectedVehicleType = '其他';
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(vehicle == null ? '添加车辆' : '编辑车辆'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: MediaQuery.of(context).size.width * 0.9,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: plateNumberController,
                      decoration: const InputDecoration(
                        labelText: '车牌号 *',
                        hintText: '如：京A12345',
                        helperText: '格式：省份简称+字母+5-6位数字/字母',
                      ),
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(8),
                        FilteringTextInputFormatter.allow(RegExp(r'[京津沪渝冀豫云辽黑湘皖鲁新苏浙赣鄂桂甘晋蒙陕吉闽贵粤青藏川宁琼使领A-Za-z0-9]')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedVehicleType,
                      decoration: const InputDecoration(
                        labelText: '车辆类型 *',
                      ),
                      items: const [
                        DropdownMenuItem(value: '厢式货车', child: Text('厢式货车')),
                        DropdownMenuItem(value: '平板车', child: Text('平板车')),
                        DropdownMenuItem(value: '高栏车', child: Text('高栏车')),
                        DropdownMenuItem(value: '冷藏车', child: Text('冷藏车')),
                        DropdownMenuItem(value: '集装箱车', child: Text('集装箱车')),
                        DropdownMenuItem(value: '罐车', child: Text('罐车')),
                        DropdownMenuItem(value: '其他', child: Text('其他')),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedVehicleType = value ?? '厢式货车';
                        });
                      },
                    ),
                    if (selectedVehicleType == '其他') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: otherVehicleTypeController,
                        decoration: const InputDecoration(
                          labelText: '具体车辆类型 *',
                          hintText: '请输入具体车辆类型',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: loadCapacityController,
                      decoration: const InputDecoration(
                        labelText: '载重能力 *',
                        hintText: '单位：千克',
                        suffixText: 'kg',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: volumeCapacityController,
                      decoration: const InputDecoration(
                        labelText: '载货体积 *',
                        hintText: '单位：立方米',
                        suffixText: 'm³',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: driverNameController,
                      decoration: const InputDecoration(
                        labelText: '司机姓名 *',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: driverPhoneController,
                      decoration: const InputDecoration(
                        labelText: '司机电话 *',
                        hintText: '11位手机号',
                      ),
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(11),
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: startAddressController,
                      decoration: const InputDecoration(
                        labelText: '常驻区域（起点）',
                        hintText: '如：北京市朝阳区',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: endAddressController,
                      decoration: const InputDecoration(
                        labelText: '常跑线路（终点）',
                        hintText: '如：上海市浦东新区',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: remarkController,
                      decoration: const InputDecoration(
                        labelText: '备注',
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (plateNumberController.text.trim().isEmpty ||
                      loadCapacityController.text.trim().isEmpty ||
                      volumeCapacityController.text.trim().isEmpty ||
                      driverNameController.text.trim().isEmpty ||
                      driverPhoneController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('请填写所有必填项')),
                    );
                    return;
                  }

                  if (selectedVehicleType == '其他' && otherVehicleTypeController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('请输入具体车辆类型')),
                    );
                    return;
                  }

                  if (driverPhoneController.text.trim().length != 11) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('请输入正确的11位手机号')),
                    );
                    return;
                  }

                  final actualVehicleType = selectedVehicleType == '其他'
                      ? otherVehicleTypeController.text.trim()
                      : selectedVehicleType;

                  final data = {
                    if (vehicle != null) 'id': vehicle['id'],
                    'plateNumber': plateNumberController.text.trim().toUpperCase(),
                    'vehicleType': actualVehicleType,
                    'loadCapacity': double.tryParse(loadCapacityController.text.trim()),
                    'volumeCapacity': double.tryParse(volumeCapacityController.text.trim()),
                    'driverName': driverNameController.text.trim(),
                    'driverPhone': driverPhoneController.text.trim(),
                    'startAddress': startAddressController.text.trim(),
                    'endAddress': endAddressController.text.trim(),
                    'remark': remarkController.text.trim(),
                  };

                  try {
                    final response = vehicle == null
                        ? await DioUtil.post('/vehicle/add', data: data)
                        : await DioUtil.put('/vehicle/update', data: data);

                    if (response.data['code'] == 200) {
                      if (mounted) {
                        Navigator.pop(context, true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(response.data['msg'] ?? '保存成功')),
                        );
                      }
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(response.data['msg'] ?? '保存失败')),
                        );
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('保存异常：$e')),
                      );
                    }
                  }
                },
                child: const Text('保存'),
              ),
            ],
          );
        },
      ),
    );

    if (result == true) {
      _loadVehicles();
    }
  }

  Future<void> _deleteVehicle(Map<String, dynamic> vehicle) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除车辆 ${vehicle['plateNumber']} 吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final response = await DioUtil.delete('/vehicle/${vehicle['id']}');
        if (response.data['code'] == 200) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('删除成功')),
            );
            _loadVehicles();
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(response.data['msg'] ?? '删除失败')),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('删除异常：$e')),
          );
        }
      }
    }
  }

  String _getAuditStatusText(int? status) {
    switch (status) {
      case 0:
        return '待审核';
      case 1:
        return '审核通过';
      case 2:
        return '审核拒绝';
      default:
        return '未知';
    }
  }

  Color _getAuditStatusColor(int? status) {
    switch (status) {
      case 0:
        return Colors.orange;
      case 1:
        return Colors.green;
      case 2:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的车辆'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: const Color(0xFF66BB6A).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: IconButton(
              onPressed: () => _showVehicleForm(),
              icon: const Icon(Icons.add, color: Color(0xFF66BB6A), size: 20),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : vehicleList.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('暂无车辆信息', style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 8),
            Text('添加车辆后需要管理员审核才能使用', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showVehicleForm(),
              icon: const Icon(Icons.add),
              label: const Text('添加车辆'),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: vehicleList.length,
        itemBuilder: (context, index) {
          final vehicle = vehicleList[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _getAuditStatusColor(vehicle['auditStatus']).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.directions_car,
                      color: _getAuditStatusColor(vehicle['auditStatus']),
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        vehicle['plateNumber'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _getAuditStatusColor(vehicle['auditStatus']),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _getAuditStatusText(vehicle['auditStatus']),
                          style: const TextStyle(color: Colors.white, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text('${vehicle['vehicleType'] ?? ''} | 载重: ${vehicle['loadCapacity']} kg'),
                      Text('司机: ${vehicle['driverName'] ?? ''} | ${vehicle['driverPhone'] ?? ''}'),
                      if (vehicle['startAddress'] != null && vehicle['startAddress'].toString().isNotEmpty ||
                          vehicle['endAddress'] != null && vehicle['endAddress'].toString().isNotEmpty)
                        Text(
                          '常跑线路: ${vehicle['startAddress'] ?? ''} → ${vehicle['endAddress'] ?? ''}',
                          style: TextStyle(color: Colors.blue[400], fontSize: 12),
                        ),
                      if (vehicle['auditRemark'] != null && vehicle['auditRemark'].toString().isNotEmpty)
                        Text(
                          '审核备注: ${vehicle['auditRemark']}',
                          style: TextStyle(color: Colors.red[400], fontSize: 12),
                        ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showVehicleForm(vehicle);
                      } else if (value == 'delete') {
                        _deleteVehicle(vehicle);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 20),
                            SizedBox(width: 8),
                            Text('编辑'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('删除', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
