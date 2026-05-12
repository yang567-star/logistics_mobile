import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';

class VehicleAuditPage extends StatefulWidget {
  const VehicleAuditPage({super.key});

  @override
  State<VehicleAuditPage> createState() => _VehicleAuditPageState();
}

class _VehicleAuditPageState extends State<VehicleAuditPage> {
  List<dynamic> pendingVehicles = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingVehicles();
  }

  Future<void> _loadPendingVehicles() async {
    try {
      final response = await DioUtil.get('/vehicle/pending-audit');
      if (response.data['code'] == 200) {
        setState(() {
          pendingVehicles = _extractList(response.data['data']);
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

  Future<void> _showAuditDialog(Map<String, dynamic> vehicle) async {
    try {
      final lockResponse = await DioUtil.put('/vehicle/audit/lock/${vehicle['id']}');
      if (lockResponse.data['code'] != 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(lockResponse.data['msg'] ?? '锁定失败')),
          );
        }
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('锁定异常：$e')),
        );
      }
      return;
    }

    final remarkController = TextEditingController();

    final result = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.directions_car, color: Colors.orange[700]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '审核车辆 - ${vehicle['plateNumber'] ?? ''}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // 车辆信息
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('车辆信息', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[700], fontSize: 14)),
                    const SizedBox(height: 8),
                    _buildInfoRow('车牌号', vehicle['plateNumber']),
                    _buildInfoRow('车辆类型', vehicle['vehicleType']),
                    _buildInfoRow('载重', '${vehicle['loadCapacity']} kg'),
                    _buildInfoRow('体积', '${vehicle['volumeCapacity']} m³'),
                    if (vehicle['startAddress'] != null)
                      _buildInfoRow('常驻起始地', vehicle['startAddress']),
                    if (vehicle['endAddress'] != null)
                      _buildInfoRow('常驻目的地', vehicle['endAddress']),
                    if (vehicle['price'] != null)
                      _buildInfoRow('参考报价', '¥${vehicle['price']}'),
                    if (vehicle['remark'] != null && vehicle['remark'].toString().isNotEmpty)
                      _buildInfoRow('车辆备注', vehicle['remark']),
                    _buildInfoRow('司机姓名', vehicle['driverName']),
                    _buildInfoRow('司机电话', vehicle['driverPhone']),
                  ],
                ),
              ),

              // 申请人信息
              if (vehicle['owner'] != null) ...[
                const SizedBox(height: 16),
                _buildOwnerInfoCard(vehicle['owner']),
              ],

              const SizedBox(height: 16),
              TextField(
                controller: remarkController,
                decoration: const InputDecoration(
                  labelText: '审核备注',
                  hintText: '审核通过可不填，拒绝请说明原因',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, 2),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      child: const Text('拒绝'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, 1),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      child: const Text('通过'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (result != null) {
      await _auditVehicle(vehicle['id'], result, remarkController.text.trim());
    } else {
      try {
        await DioUtil.put('/vehicle/audit/unlock/${vehicle['id']}');
      } catch (e) {
        // ignore
      }
    }
  }

  Future<void> _auditVehicle(dynamic vehicleId, int auditStatus, String remark) async {
    try {
      final response = await DioUtil.put('/vehicle/audit', queryParameters: {
        'id': vehicleId,
        'auditStatus': auditStatus,
        'auditRemark': remark,
      });

      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(auditStatus == 1 ? '审核通过' : '已拒绝')),
          );
          _loadPendingVehicles();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '审核失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('审核异常：$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('车辆审核'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: const Color(0xFF26A69A).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: IconButton(
              onPressed: _loadPendingVehicles,
              icon: const Icon(Icons.refresh, color: Color(0xFF26A69A), size: 20),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : pendingVehicles.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: Colors.green[400]),
            const SizedBox(height: 16),
            Text('暂无待审核车辆', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: pendingVehicles.length,
        itemBuilder: (context, index) {
          final vehicle = pendingVehicles[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showAuditDialog(vehicle),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.directions_car, color: Colors.orange[700], size: 20),
                            const SizedBox(width: 6),
                            Text(
                              vehicle['plateNumber'] ?? '',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
                          child: const Text('待审核', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 车辆简要信息
                    Row(
                      children: [
                        Expanded(child: Text('${vehicle['vehicleType'] ?? '-'} | ${vehicle['loadCapacity']}kg | ${vehicle['driverName'] ?? '-'}')),
                      ],
                    ),

                    // 申请人信息
                    if (vehicle['owner'] != null) ...[
                      const Divider(height: 16),
                      _buildOwnerSummaryCard(vehicle['owner']),
                    ],

                    const SizedBox(height: 10),
                    Center(
                      child: Text('点击查看详情并审核 →', style: TextStyle(fontSize: 12, color: Colors.blue[400])),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOwnerInfoCard(dynamic owner) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('申请人账户信息', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple[700], fontSize: 14)),
          const SizedBox(height: 8),
          _buildInfoRow('用户名', owner['username']),
          _buildInfoRow('真实姓名', owner['realName']),
          _buildInfoRow('手机号', owner['phone']),
          _buildInfoRow('角色', owner['role'] == 'CARRIER' ? '司机' : owner['role'] == 'OWNER' ? '货主' : owner['role']?.toString()),
          _buildInfoRow('账号状态', owner['status'] == 1 ? '正常' : '已禁用'),
          _buildInfoRow('注册时间', owner['createTime']?.toString().substring(0, 16)),
        ],
      ),
    );
  }

  Widget _buildOwnerSummaryCard(dynamic owner) {
    return Row(
      children: [
        CircleAvatar(radius: 14, backgroundColor: Colors.purple.shade100, child: Text(owner['realName']?.toString().substring(0, 1) ?? '?', style: TextStyle(fontSize: 11, color: Colors.purple[700]))),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${owner['realName'] ?? owner['username']} | ${owner['phone'] ?? ''} | ${owner['role'] == 'CARRIER' ? '司机' : owner['role'] == 'OWNER' ? '货主' : owner['role']?.toString()}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          ),
          Expanded(child: Text(value?.toString() ?? '-', style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
