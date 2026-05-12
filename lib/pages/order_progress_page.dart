import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:logistics_mobile/pages/transport_map_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrderProgressPage extends StatefulWidget {
  final dynamic orderId;
  final String? orderNo;
  final String? startAddress;
  final String? endAddress;
  final int orderStatus;

  const OrderProgressPage({
    super.key,
    required this.orderId,
    this.orderNo,
    this.startAddress,
    this.endAddress,
    this.orderStatus = 1,
  });

  @override
  State<OrderProgressPage> createState() => _OrderProgressPageState();
}

class _OrderProgressPageState extends State<OrderProgressPage> {
  List<dynamic> progressList = [];
  bool loading = true;
  String? currentRole;
  String? currentUserId;
  Map<String, dynamic>? orderInfo;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadProgress();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentRole = prefs.getString('role');
      currentUserId = prefs.getString('userId');
    });
  }

  Future<void> _loadProgress() async {
    try {
      final response = await DioUtil.get('/progress/order/${widget.orderId}');
      if (response.data['code'] == 200) {
        final data = response.data['data'] as List;
        if (data.isEmpty) {
          await _initProgress();
        } else {
          setState(() {
            progressList = data;
            loading = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _initProgress() async {
    try {
      final response = await DioUtil.post('/progress/init/${widget.orderId}');
      if (response.data['code'] == 200) {
        _loadProgress();
      } else {
        setState(() {
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _completeNextNode() async {
    try {
      final response = await DioUtil.put('/progress/next/${widget.orderId}');
      if (response.data['code'] == 200) {
        setState(() {
          progressList = response.data['data'] as List;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('进度已更新')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败：$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.orderNo != null ? '进度 - ${widget.orderNo}' : '订单进度'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TransportMapPage(
                  orderId: widget.orderId,
                  orderNo: widget.orderNo,
                  startAddress: widget.startAddress,
                  endAddress: widget.endAddress,
                ),
              ),
            ),
            icon: const Icon(Icons.map_outlined),
            tooltip: '查看地图',
          ),
          IconButton(
            onPressed: _loadProgress,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : (widget.orderStatus == 1 || widget.orderStatus == 0)
          ? _buildWaitingState()
          : SingleChildScrollView(child: _buildOrderInfo()),
    );
  }

  Widget _buildWaitingState() {
    final isPending = widget.orderStatus == 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade400, Colors.blue.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.location_on, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.startAddress ?? '起点', style: const TextStyle(color: Colors.white, fontSize: 14))),
                ]),
                const Padding(padding: EdgeInsets.only(left: 9), child: SizedBox(height: 20, child: VerticalDivider(color: Colors.white54, thickness: 2))),
                Row(children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.endAddress ?? '终点', style: const TextStyle(color: Colors.white, fontSize: 14))),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Icon(isPending ? Icons.hourglass_empty : Icons.cancel_outlined, size: 72, color: isPending ? Colors.amber[400] : Colors.grey[400]),
          const SizedBox(height: 16),
          Text(isPending ? '订单等待接单中' : '订单已取消', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isPending ? Colors.amber[700] : Colors.grey[600])),
          const SizedBox(height: 8),
          Text(isPending ? '司机接单后将自动生成运输进度节点' : '该订单已取消，无法查看进度', style: const TextStyle(fontSize: 13, color: Colors.grey), textAlign: TextAlign.center),
          if (isPending) ...[
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.amber.shade200)),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber[700]),
                  const SizedBox(width: 6),
                  Text('预计运输流程', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.amber[700])),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
                  _buildMiniStep('已接单', false),
                  _buildMiniStep('到达取货', false),
                  _buildMiniStep('装车出发', false),
                  _buildMiniStep('运输中', false),
                  _buildMiniStep('到达目的地', false),
                  _buildMiniStep('交付完成', false),
                ]),
              ]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniStep(String label, bool done) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: done ? Colors.green.shade100 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: done ? Colors.green : Colors.grey.shade300),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: done ? Colors.green[700] : Colors.grey[500])),
    );
  }

  Widget _buildOrderInfo() {
    final hasNewFormat = progressList.any((p) => p['nodeType'] == 'business' || p['nodeType'] == 'track');

    List<dynamic> businessNodes;
    List<dynamic> trackNodes;

    if (hasNewFormat) {
      businessNodes = progressList.where((p) => p['nodeType'] == 'business').toList();
      trackNodes = progressList.where((p) => p['nodeType'] == 'track').toList();
    } else {
      businessNodes = _classifyAsBusiness(progressList);
      trackNodes = _classifyAsTrack(progressList);
    }

    int completedCount = progressList.where((p) => p['status'] == 1).length;
    double progress = progressList.isEmpty ? 0 : completedCount / progressList.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8, bottom: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blue.shade400, Colors.blue.shade600], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.location_on, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(widget.startAddress ?? '起点', style: const TextStyle(color: Colors.white, fontSize: 13))),
              ]),
              const Padding(padding: EdgeInsets.only(left: 8), child: SizedBox(height: 18, child: VerticalDivider(color: Colors.white54, thickness: 2))),
              Row(children: [
                const Icon(Icons.location_on, color: Colors.red, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(widget.endAddress ?? '终点', style: const TextStyle(color: Colors.white, fontSize: 13))),
              ]),
            ]),
          ),

          Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => TransportMapPage(
                  orderId: widget.orderId,
                  orderNo: widget.orderNo,
                  startAddress: widget.startAddress,
                  endAddress: widget.endAddress,
                )),
              ),
              icon: const Icon(Icons.map, size: 17),
              label: const Text('查看实时运输地图', style: TextStyle(fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 40),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),

          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Icon(Icons.local_shipping_outlined, size: 16, color: Colors.blue[700]),
                const SizedBox(width: 6),
                Text('业务进度', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue[800])),
              ]),
              Text('${(progress * 100).toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue[700])),
            ]),
          ),

          ...businessNodes.asMap().entries.map((entry) {
            final p = entry.value;
            final isCompleted = p['status'] == 1;
            final isCurrent = !isCompleted && (entry.key == 0 || businessNodes[entry.key - 1]['status'] == 1);
            return _buildBusinessStep(p, isCompleted, isCurrent, entry.key < businessNodes.length - 1);
          }),

          if (trackNodes.isNotEmpty) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 14, bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Icon(Icons.route, size: 16, color: Colors.orange[700]),
                const SizedBox(width: 6),
                Text('运输轨迹', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.orange[800])),
                const Spacer(),
                Text('${trackNodes.length} 个途经城市', style: TextStyle(fontSize: 11, color: Colors.orange[600])),
              ]),
            ),
            ...trackNodes.asMap().entries.map((entry) {
              final p = entry.value;
              final isCompleted = p['status'] == 1;
              final isCurrent = !isCompleted && (entry.key == 0 || trackNodes[entry.key - 1]['status'] == 1);
              return _buildTrackStep(p, isCompleted, isCurrent, entry.key < trackNodes.length - 1);
            }),
          ],

          if ((currentRole == 'CARRIER' || currentRole == 'ADMIN') && businessNodes.any((p) => p['status'] == 0))
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _completeNextNode,
                    icon: const Icon(Icons.skip_next, size: 18),
                    label: const Text('完成当前节点并进入下一步', style: TextStyle(fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<dynamic> _classifyAsBusiness(List<dynamic> allNodes) {
    final result = <dynamic>[];
    for (final node in allNodes) {
      final type = node['nodeType'] ?? '';
      final name = node['nodeName'] ?? '';
      if (type == 'pickup' || type == 'delivery' ||
          name.contains('接单') || name.contains('取货') || name.contains('装车') ||
          name.contains('出发') || name.contains('送达') || name.contains('卸货') ||
          name.contains('到达目的地') || name.contains('交付')) {
        result.add(node);
      }
    }
    if (result.isEmpty && allNodes.isNotEmpty) {
      result.add(allNodes.first);
      if (allNodes.length > 1) result.add(allNodes.last);
    }
    return result;
  }

  List<dynamic> _classifyAsTrack(List<dynamic> allNodes) {
    final result = <dynamic>[];
    for (final node in allNodes) {
      final type = node['nodeType'] ?? '';
      final name = node['nodeName'] ?? '';
      if (type == 'transit' || type == 'track' ||
          name.contains('运输中') || name.contains('途经')) {
        result.add(node);
      }
    }
    return result;
  }

  Widget _buildBusinessStep(dynamic progress, bool isCompleted, bool isCurrent, bool hasLine) {
    IconData stepIcon;
    Color stepColor;
    String statusText;
    final name = (progress['nodeName'] ?? '').toString();
    if (name.contains('接单') || name.contains('取货') || name.contains('装车') || name.contains('出发')) {
      stepIcon = Icons.local_shipping;
    } else if (name.contains('运输')) {
      stepIcon = Icons.directions_car;
    } else if (name.contains('送达') || name.contains('卸货') || name.contains('交付') || name.contains('完成')) {
      stepIcon = Icons.flag;
    } else {
      stepIcon = Icons.circle;
    }
    stepColor = isCompleted ? Colors.green : (isCurrent ? Colors.blue : Colors.grey);
    statusText = isCompleted ? '已完成' : (isCurrent ? '进行中' : '待完成');

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: stepColor.withValues(alpha: isCompleted ? 1.0 : 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: stepColor, width: 2),
            ),
            child: Icon(stepIcon, size: 15, color: stepColor),
          ),
          if (hasLine)
            Expanded(child: Container(
              width: 2,
              margin: const EdgeInsets.symmetric(vertical: 3),
              color: isCompleted ? Colors.green.shade300 : Colors.grey.shade200,
            )),
        ]),
        const SizedBox(width: 10),
        Expanded(child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isCurrent ? stepColor.withValues(alpha: 0.06) : null,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isCurrent ? stepColor.withValues(alpha: 0.3) : Colors.transparent),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(progress['nodeName'] ?? '', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: stepColor)),
              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: stepColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(statusText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: stepColor))),
            ]),
            if (progress['description'] != null) ...[
              const SizedBox(height: 3),
              Text(progress['description'], style: TextStyle(fontSize: 12, color: Colors.grey[700])),
            ],
            if (progress['location'] != null) ...[
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.location_on, size: 11, color: Colors.grey),
                const SizedBox(width: 3),
                Text(progress['location'], style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              ]),
            ],
            if (progress['createTime'] != null) ...[
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.schedule, size: 11, color: Colors.grey),
                const SizedBox(width: 4),
                Text(_formatFullDateTime(progress['createTime']), style: TextStyle(fontSize: 11, color: Colors.grey)),
              ]),
            ],
          ]),
        )),
      ]),
    );
  }

  Widget _buildTrackStep(dynamic progress, bool isCompleted, bool isCurrent, bool hasLine) {
    final trackColor = isCompleted ? Colors.orange : (isCurrent ? Colors.deepOrange : Colors.grey);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: trackColor.withValues(alpha: isCompleted ? 0.2 : 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: trackColor.withValues(alpha: isCompleted ? 0.6 : 0.25), width: 1.5),
            ),
            child: Icon(
              isCompleted ? Icons.check_circle_outline : (isCurrent ? Icons.my_location : Icons.place),
              size: 12,
              color: trackColor.withValues(alpha: isCompleted ? 0.7 : 0.5),
            ),
          ),
          if (hasLine)
            Expanded(child: Container(
              width: 2,
              margin: const EdgeInsets.symmetric(vertical: 2),
              color: isCompleted ? Colors.orange.shade200 : Colors.grey.shade100,
            )),
        ]),
        const SizedBox(width: 8),
        Expanded(child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: isCurrent ? Colors.deepOrange.withValues(alpha: 0.35) : Colors.grey.shade100),
          ),
          child: Row(children: [
            Icon(Icons.location_city, size: 14, color: trackColor.withValues(alpha: isCompleted ? 0.7 : 0.5)),
            const SizedBox(width: 5),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(progress['nodeName'] ?? '', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: isCompleted ? Colors.orange[700] : Colors.grey[700])),
              if (progress['description'] != null)
                Text(progress['description'], style: TextStyle(fontSize: 10, color: Colors.grey, overflow: TextOverflow.ellipsis)),
            ])),
            if (progress['createTime'] != null)
              Text(_formatFullDateTime(progress['createTime']), style: TextStyle(fontSize: 9, color: Colors.grey[400])),
          ]),
        )),
      ]),
    );
  }

  String _formatFullDateTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.month}-${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }
}
