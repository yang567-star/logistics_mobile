import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';

class RecommendPage extends StatefulWidget {
  const RecommendPage({super.key});

  @override
  State<RecommendPage> createState() => _RecommendPageState();
}

class _RecommendPageState extends State<RecommendPage> {
  List<dynamic> recommendations = [];
  bool loading = true;
  String? message;
  int totalAvailable = 0;
  int matchedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() {
      loading = true;
      message = null;
    });
    try {
      final response = await DioUtil.get('/match/recommend');
      if (response.data['code'] == 200) {
        final data = response.data['data'];
        setState(() {
          recommendations = data['recommendations'] ?? [];
          message = data['message'];
          totalAvailable = data['totalAvailable'] ?? 0;
          matchedCount = data['matchedCount'] ?? 0;
        });
      } else {
        setState(() {
          recommendations = [];
          message = response.data['msg'] ?? '加载失败';
        });
      }
    } catch (e) {
      setState(() {
        recommendations = [];
        message = '网络异常：$e';
      });
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  Color getMatchColor(double score) {
    if (score >= 85) return Colors.green;
    if (score >= 70) return Colors.blue;
    if (score >= 55) return Colors.orange;
    return Colors.grey;
  }

  IconData getMatchIcon(double score) {
    if (score >= 85) return Icons.star;
    if (score >= 70) return Icons.thumb_up;
    if (score >= 55) return Icons.info;
    return Icons.help_outline;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('智能推荐'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecommendations,
            tooltip: '刷新推荐',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : recommendations.isEmpty
          ? _buildEmptyState()
          : _buildContentList(),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Icon(Icons.recommend, size: 80, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              message ?? '暂无推荐货源',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: ElevatedButton.icon(
            onPressed: _loadRecommendations,
            icon: const Icon(Icons.refresh),
            label: const Text('重新计算'),
          ),
        ),
        const SizedBox(height: 40),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, size: 20, color: Colors.grey.shade400),
                const SizedBox(height: 8),
                Text(
                  '提示：请确保您已绑定车辆信息，且系统中有待接单的货源数据',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentList() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade50, Colors.deepPurple.shade50],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.purple.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.purple.shade700, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '为您找到 $matchedCount 条匹配货源',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '基于您的车辆类型、载重和历史订单智能匹配',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...recommendations.map((item) => _buildRecommendCard(item)),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildRecommendCard(dynamic item) {
    final cargo = item['cargo'];
    final score = (item['matchScore'] as num?)?.toDouble() ?? 0.0;
    final matchLevel = item['matchLevel'] as String? ?? '一般';
    final color = getMatchColor(score);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showCargoDetail(cargo, score, matchLevel),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(getMatchIcon(score), size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          '$matchLevel ${score.toStringAsFixed(0)}%',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                      value: score / 100,
                      backgroundColor: Colors.grey.shade200,
                      color: color,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${score.toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                cargo['cargoName'] as String? ?? '未命名货源',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.green.shade700),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      cargo['startAddress'] as String? ?? '',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.flag, size: 16, color: Colors.red.shade700),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      cargo['endAddress'] as String? ?? '',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (cargo['cargoType'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('${cargo['cargoType']}', style: TextStyle(fontSize: 11, color: Colors.blue.shade700)),
                    ),
                  if (cargo['transportType'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('${cargo['transportType']}', style: TextStyle(fontSize: 11, color: Colors.orange.shade700)),
                    ),
                  if (cargo['weight'] != null)
                    Text('${cargo['weight']}kg', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
              if (cargo['price'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  '运费: ¥${cargo['price']}',
                  style: const TextStyle(fontSize: 14, color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _acceptCargo(cargo['id']),
                  icon: const Icon(Icons.flash_on, size: 18),
                  label: const Text('立即接单'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: score >= 70 ? Colors.green : Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCargoDetail(dynamic cargo, double score, String matchLevel) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: getMatchColor(score).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(getMatchIcon(score), color: getMatchColor(score), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cargo['cargoName'] as String? ?? '未命名货源', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('$matchLevel · 匹配度 ${score.toStringAsFixed(1)}%', style: TextStyle(color: getMatchColor(score))),
                    ],
                  ),
                ],
              ),
              const Divider(height: 32),
              _buildDetailRow(Icons.location_on, '起始地', cargo['startAddress'], Colors.green),
              _buildDetailRow(Icons.flag, '目的地', cargo['endAddress'], Colors.red),
              if (cargo['cargoType'] != null) _buildDetailRow(Icons.category, '货物类型', cargo['cargoType']),
              if (cargo['weight'] != null) _buildDetailRow(Icons.scale, '货物重量', '${cargo['weight']} kg'),
              if (cargo['volume'] != null) _buildDetailRow(Icons.inventory_2, '货物体积', '${cargo['volume']} m³'),
              if (cargo['transportType'] != null) _buildDetailRow(Icons.local_shipping, '运输方式', cargo['transportType']),
              if (cargo['price'] != null) ...[
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('运费', style: TextStyle(fontSize: 16, color: Colors.grey)),
                    Text('¥${cargo['price']}', style: const TextStyle(fontSize: 24, color: Colors.red, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
              if (cargo['contactName'] != null || cargo['contactPhone'] != null) ...[
                const Divider(height: 32),
                const Text('联系方式', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                if (cargo['contactName'] != null) Text('联系人：${cargo['contactName']}'),
                if (cargo['contactPhone'] != null) Text('电话：${cargo['contactPhone']}'),
              ],
              if (cargo['description'] != null && cargo['description'].toString().isNotEmpty) ...[
                const Divider(height: 32),
                const Text('备注说明', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                Text(cargo['description'].toString(), style: TextStyle(color: Colors.grey[700], height: 1.5)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _acceptCargo(cargo['id']);
                  },
                  icon: const Icon(Icons.flash_on),
                  label: const Text('立即接单'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, dynamic value, [Color? color]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color ?? Colors.grey),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acceptCargo(dynamic cargoId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认接单'),
        content: const Text('确定要接下这个货源吗？接单后请及时联系货主。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('确认接单'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await DioUtil.post('/cargo/accept/$cargoId');
      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ 接单成功！请前往订单页查看')),
          );
          _loadRecommendations();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '接单失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('接单异常：$e')),
        );
      }
    }
  }
}
