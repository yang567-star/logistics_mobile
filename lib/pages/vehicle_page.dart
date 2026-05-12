import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';

class VehiclePage extends StatefulWidget {
  final String? role;
  const VehiclePage({super.key, this.role});

  @override
  State<VehiclePage> createState() => _VehiclePageState();
}

class _VehiclePageState extends State<VehiclePage> {
  List<dynamic> vehicleList = [];
  bool loading = false;
  String? currentRole;

  @override
  void initState() {
    super.initState();
    currentRole = widget.role;
    fetchVehicleList();
  }

  Future<void> fetchVehicleList() async {
    setState(() {
      loading = true;
    });

    try {
      final response = await DioUtil.dio.get('/vehicle/list');
      final res = response.data;

      if (res['code'] == 200) {
        setState(() {
          vehicleList = _extractList(res['data']);
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['msg'] ?? '加载失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载异常：$e')),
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

  void _showVehicleForm({Map<String, dynamic>? vehicle}) {
    final plateNumberController = TextEditingController(text: vehicle?['plateNumber']?.toString() ?? '');
    final vehicleTypeController = TextEditingController(text: vehicle?['vehicleType']?.toString() ?? '');
    final loadCapacityController = TextEditingController(text: vehicle?['loadCapacity']?.toString() ?? '');
    final volumeCapacityController = TextEditingController(text: vehicle?['volumeCapacity']?.toString() ?? '');
    final startAddressController = TextEditingController(text: vehicle?['startAddress']?.toString() ?? '');
    final endAddressController = TextEditingController(text: vehicle?['endAddress']?.toString() ?? '');
    final priceController = TextEditingController(text: vehicle?['price']?.toString() ?? '');
    final remarkController = TextEditingController(text: vehicle?['remark']?.toString() ?? '');
    int status = vehicle?['status'] ?? 1;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(vehicle == null ? '新增车辆' : '编辑车辆'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: plateNumberController,
                  decoration: const InputDecoration(labelText: '车牌号 *'),
                ),
                TextField(
                  controller: vehicleTypeController,
                  decoration: const InputDecoration(labelText: '车辆类型 *'),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: loadCapacityController,
                        decoration: const InputDecoration(labelText: '载重(吨) *'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: volumeCapacityController,
                        decoration: const InputDecoration(labelText: '体积(m³) *'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: startAddressController,
                  decoration: const InputDecoration(labelText: '常驻地址'),
                ),
                TextField(
                  controller: endAddressController,
                  decoration: const InputDecoration(labelText: '目标地址'),
                ),
                TextField(
                  controller: priceController,
                  decoration: const InputDecoration(labelText: '参考运费(元)'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: remarkController,
                  decoration: const InputDecoration(labelText: '备注'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: status,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('停用')),
                    DropdownMenuItem(value: 1, child: Text('可用')),
                    DropdownMenuItem(value: 2, child: Text('维修中')),
                  ],
                  onChanged: (value) {
                    if (value != null) status = value;
                  },
                  decoration: const InputDecoration(labelText: '状态'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (plateNumberController.text.trim().isEmpty ||
                    vehicleTypeController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请填写必填项')),
                  );
                  return;
                }

                try {
                  final data = {
                    if (vehicle != null) 'id': vehicle['id'],
                    'plateNumber': plateNumberController.text.trim(),
                    'vehicleType': vehicleTypeController.text.trim(),
                    'loadCapacity': loadCapacityController.text.trim().isNotEmpty
                        ? double.tryParse(loadCapacityController.text.trim())
                        : null,
                    'volumeCapacity': volumeCapacityController.text.trim().isNotEmpty
                        ? double.tryParse(volumeCapacityController.text.trim())
                        : null,
                    'startAddress': startAddressController.text.trim(),
                    'endAddress': endAddressController.text.trim(),
                    'price': priceController.text.trim().isNotEmpty
                        ? double.tryParse(priceController.text.trim())
                        : null,
                    'remark': remarkController.text.trim(),
                    'status': status,
                  };

                  final response = vehicle == null
                      ? await DioUtil.dio.post('/vehicle/add', data: data)
                      : await DioUtil.dio.put('/vehicle/update', data: data);

                  if (response.data['code'] == 200) {
                    if (mounted) {
                      Navigator.pop(context);
                      fetchVehicleList();
                    }
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(response.data['msg'] ?? '操作失败')),
                      );
                    }
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('操作异常：$e')),
                    );
                  }
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  Future<void> deleteVehicle(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除该车辆吗？'),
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

    if (confirm != true) return;

    try {
      final response = await DioUtil.dio.delete('/vehicle/$id');
      if (response.data['code'] == 200) {
        fetchVehicleList();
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

  String statusText(int status) {
    switch (status) {
      case 0:
        return '停用';
      case 1:
        return '可用';
      case 2:
        return '维修中';
      default:
        return '未知';
    }
  }

  Color statusColor(int status) {
    switch (status) {
      case 0:
        return Colors.red;
      case 1:
        return Colors.green;
      case 2:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('车辆管理'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: fetchVehicleList,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: currentRole == 'ADMIN'
          ? FloatingActionButton(
        onPressed: () => _showVehicleForm(),
        child: const Icon(Icons.add),
      )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : vehicleList.isEmpty
          ? const Center(child: Text('暂无车辆信息'))
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: vehicleList.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final vehicle = vehicleList[index];
          return Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.directions_car, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(
                            vehicle['plateNumber'] ?? '',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor(vehicle['status'] ?? 0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusText(vehicle['status'] ?? 0),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '车型: ${vehicle['vehicleType'] ?? ''}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (vehicle['loadCapacity'] != null) ...[
                        Text('载重: ${vehicle['loadCapacity']}吨', style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 16),
                      ],
                      if (vehicle['volumeCapacity'] != null)
                        Text('体积: ${vehicle['volumeCapacity']}m³', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  if (vehicle['startAddress'] != null && vehicle['startAddress'].toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '常驻: ${vehicle['startAddress']}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                  if (currentRole == 'ADMIN') ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => _showVehicleForm(vehicle: Map<String, dynamic>.from(vehicle)),
                          child: const Text('编辑'),
                        ),
                        TextButton(
                          onPressed: () => deleteVehicle(vehicle['id']),
                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('删除'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
