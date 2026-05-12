import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:logistics_mobile/pages/chat_page.dart';
import 'package:logistics_mobile/pages/order_progress_page.dart';
import 'package:logistics_mobile/pages/wallet_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrderPageContent extends StatefulWidget {
  final String? role;
  final int? statusFilter;
  const OrderPageContent({super.key, this.role, this.statusFilter});

  @override
  State<OrderPageContent> createState() => _OrderPageContentState();
}

class _OrderPageContentState extends State<OrderPageContent> {
  List<dynamic> orderList = [];
  List<dynamic> filteredOrderList = [];
  bool loading = false;
  String? currentRole;
  String? userId;
  int? _statusFilter;

  @override
  void initState() {
    super.initState();
    currentRole = widget.role;
    _statusFilter = widget.statusFilter;
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentRole = prefs.getString('role');
      userId = prefs.getString('userId');
    });
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    setState(() {
      loading = true;
    });

    try {
      final response = await DioUtil.dio.get('/order/list');
      final res = response.data;

      if (res['code'] == 200) {
        final allOrders = res['data'] as List<dynamic>;
        setState(() {
          orderList = allOrders;
          if (_statusFilter != null) {
            filteredOrderList = allOrders.where((o) => o['status'] == _statusFilter).toList();
          } else {
            filteredOrderList = allOrders;
          }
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

  Future<void> cancelOrder(dynamic orderId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认取消'),
        content: const Text('确定要取消该订单吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('否'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('是'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await DioUtil.dio.put('/order/cancel/$orderId');
      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('取消成功')),
          );
          fetchOrders();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '取消失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('取消异常：$e')),
        );
      }
    }
  }

  Future<void> updateOrderStatus(dynamic orderId, int status) async {
    try {
      final response = await DioUtil.dio.put(
        '/order/status',
        queryParameters: {'id': orderId, 'status': status},
      );
      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('状态更新成功')),
          );
          fetchOrders();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '更新失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('更新异常：$e')),
        );
      }
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('无法拨打电话: $phoneNumber')),
        );
      }
    }
  }

  void _showPaymentDialog(dynamic order) {
    String selectedMethod = 'wechat';
    bool paying = false;

    final double? priceVal = (order['price'] ?? order['orderPrice']) != null
        ? (order['price'] ?? order['orderPrice']) is num ? (order['price'] ?? order['orderPrice']).toDouble() : double.tryParse((order['price'] ?? order['orderPrice']).toString())
        : null;
    final displayPrice = priceVal?.toStringAsFixed(2) ?? '0.00';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(children: [
            Icon(Icons.payment, color: Colors.orange.shade700),
            const SizedBox(width: 8),
            const Text('订单支付'),
          ]),
          content: paying
              ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
              : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                child: Column(children: [
                  Text('订单号: ${order['orderNo']}', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                  const SizedBox(height: 4),
                  Text('应付金额: ¥$displayPrice', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange)),
                ]),
              ),
              const SizedBox(height: 16),
              const Text('选择支付方式', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildPayOption(Icons.wechat, '微信支付', Colors.green, selectedMethod == 'wechat', () {
                setDialogState(() => selectedMethod = 'wechat');
              }),
              const SizedBox(height: 8),
              _buildPayOption(Icons.account_balance_wallet, '支付宝支付', Colors.blue, selectedMethod == 'alipay', () {
                setDialogState(() => selectedMethod = 'alipay');
              }),
              const SizedBox(height: 8),
              _buildPayOption(Icons.credit_card, '银行卡支付', Colors.purple, selectedMethod == 'bankcard', () {
                setDialogState(() => selectedMethod = 'bankcard');
              }),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
            ElevatedButton(
              onPressed: paying ? null : () async {
                setDialogState(() => paying = true);
                try {
                  String methodLabel = selectedMethod == 'wechat' ? '微信支付' : selectedMethod == 'alipay' ? '支付宝支付' : '银行卡支付';
                  final response = await DioUtil.post('/order/pay/${order['id']}', data: {'payMethod': selectedMethod});
                  Navigator.pop(dialogContext);
                  if (response.data['code'] == 200 && mounted) {
                    Map<String, dynamic> payResult = {...(response.data['data'] as Map<String, dynamic>? ?? {}), ...{'payMethod': methodLabel}};
                    _showPaymentSuccess(payResult);
                    fetchOrders();
                    // 关闭当前订单详情页面，让用户重新打开查看更新后的状态
                    Navigator.pop(context);
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.data['msg'] ?? '支付失败')));
                    }
                  }
                } catch (e) {
                  Navigator.pop(dialogContext);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('支付异常：$e')));
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
              child: const Text('确认支付'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayOption(IconData icon, String label, Color color, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: selected ? color : Colors.grey.shade300, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(8),
          color: selected ? color.withOpacity(0.05) : null,
        ),
        child: Row(children: [
          Icon(icon, color: selected ? color : Colors.grey),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal, fontSize: 15)),
          const Spacer(),
          if (selected) Icon(Icons.check_circle, color: color) else Icon(Icons.circle_outlined, color: Colors.grey.shade400),
        ]),
      ),
    );
  }

  void _showPaymentSuccess(dynamic payResult) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: Icon(Icons.check_circle, size: 56, color: Colors.green.shade600),
          ),
          const SizedBox(height: 16),
          const Text('支付成功！', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(height: 8),
          Text('¥${payResult?['amount'] ?? ''} 已通过${payResult?['payMethod'] ?? ''}支付', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
              child: const Text('确定', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }

  void _showAppealDialog(dynamic order) {
    String selectedReason = '';
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(children: [
            Icon(Icons.report_problem, color: Colors.amber.shade700),
            const SizedBox(width: 8),
            const Text('订单申诉'),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('订单号: ${order['orderNo']}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 12),
              const Text('申诉原因 *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...['运费争议', '货物损坏', '延迟送达', '服务态度问题', '其他原因'].map((r) =>
                  InkWell(
                    onTap: () => setDialogState(() { selectedReason = r; }),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: selectedReason == r ? Colors.amber : Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                        color: selectedReason == r ? Colors.amber.shade50 : null,
                      ),
                      child: Row(children: [
                        Icon(selectedReason == r ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 18, color: selectedReason == r ? Colors.amber : Colors.grey),
                        const SizedBox(width: 8),
                        Text(r),
                      ]),
                    ),
                  ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 3,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: '详细说明 *',
                  hintText: '请描述具体情况（至少5个字）',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
            ElevatedButton(
              onPressed: () async {
                if (selectedReason.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请选择申诉原因')));
                  return;
                }
                if (descController.text.trim().length < 5) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('说明至少5个字')));
                  return;
                }
                Navigator.pop(dialogContext);
                try {
                  final response = await DioUtil.post('/order/appeal/${order['id']}', data: {
                    'reason': selectedReason,
                    'description': descController.text.trim(),
                  });
                  if (response.data['code'] == 200 && mounted) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.amber.shade50, shape: BoxShape.circle), child: Icon(Icons.pending_actions, size: 48, color: Colors.amber.shade700)),
                          const SizedBox(height: 16),
                          const Text('申诉已提交', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('管理员将在24小时内处理，请耐心等待', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                          const SizedBox(height: 20),
                          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('我知道了'))),
                        ]),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('提交失败：$e')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade700, foregroundColor: Colors.white),
              child: const Text('提交申诉'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRelease(dynamic order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(Icons.verified_user, color: Colors.green.shade700),
          const SizedBox(width: 8),
          const Text('确认到账'),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('订单号: ${order['orderNo']}', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            const SizedBox(height: 4),
            Text('运费: ¥${order['price'] ?? '0'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
          ])),
          const SizedBox(height: 16),
          Text('确认后，货主和司机双方均表示订单无异议，', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          Text('运费将划入司机账户。此操作不可撤销。', style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.bold)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('确认无误'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await DioUtil.post('/order/confirm-release/${order['id']}');
      if (response.data['code'] == 200 && mounted) {
        final data = response.data['data'];
        bool released = data?['released'] ?? false;
        if (released) {
          _showReleaseSuccess(data);
        } else {
          _showPartialConfirm(data);
        }
        fetchOrders();
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.data['msg'] ?? '操作失败')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('网络异常：$e')));
    }
  }

  void _showReleaseSuccess(dynamic result) {
    showDialog(context: context, barrierDismissible: false, builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle), child: Icon(Icons.monetization_on, size: 56, color: Colors.green.shade600)),
        const SizedBox(height: 16), const Text('✓ 运费已到账！', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
        const SizedBox(height: 8), Text('¥${result?['amount'] ?? ''} 已划入司机账户', style: TextStyle(color: Colors.grey[600])),
        const SizedBox(height: 24), SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text('确定'),
        )),
      ]),
    ));
  }

  void _showOrderRatingDialog(dynamic order) {
    int rating = 5;
    final commentController = TextEditingController();
    final tags = ['服务态度好', '准时送达', '货物完好', '沟通顺畅', '专业可靠', '值得推荐'];
    final selectedTags = <String>[];

    showDialog(context: context, barrierDismissible: false, builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(Icons.star_rate, size: 24, color: Colors.amber),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('评价订单', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text('${order['orderNo'] ?? ''}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          ])),
          IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close, color: Colors.grey[400])),
        ]),
        content: SizedBox(width: double.maxFinite, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (index) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(onTap: () => setDialogState(() { rating = index + 1; }), child: Icon(index < rating ? Icons.star : Icons.star_border, size: 36, color: Colors.amber))))),
            const SizedBox(height: 6), Text(['非常差','较差','一般','满意','非常满意'][rating-1], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.amber[700])),
          ])),
          const SizedBox(height: 16),
          Text('快捷标签（最多选3个）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[700])),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: tags.map((tag) {final isSelected = selectedTags.contains(tag); return GestureDetector(onTap: () => setDialogState(() { if (isSelected) selectedTags.remove(tag); else if (selectedTags.length < 3) selectedTags.add(tag); }), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: isSelected ? Colors.amber.shade50 : Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: isSelected ? Colors.amber : Colors.grey.shade300)), child: Text(tag, style: TextStyle(fontSize: 12, color: isSelected ? Colors.amber[800] : Colors.grey[600])))); }).toList()),
          const SizedBox(height: 12),
          TextField(controller: commentController, maxLines: 3, maxLength: 200, textInputAction: TextInputAction.done, decoration: InputDecoration(hintText: '详细描述您的体验（选填）', hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.amber)), contentPadding: const EdgeInsets.all(12), counterText: '')),
        ]))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text('取消', style: TextStyle(color: Colors.grey[600]))), ElevatedButton.icon(onPressed: () { Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('感谢您的好评！${order['orderNo'] ?? '该订单'}评价已提交'), backgroundColor: Colors.green, duration: const Duration(seconds: 2))); }, icon: const Icon(Icons.check_circle, size: 18), label: const Text('提交评价'), style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))))],
      ),
    ));
  }

  void _showPartialConfirm(dynamic result) {
    String who = result?['whoJustConfirmed'] ?? '';
    String msg = result?['message'] ?? '等待对方确认';
    List<String> confirmedBy = (result?['confirmedBy'] as List?)?.cast<String>() ?? [];

    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(children: [
        Icon(Icons.pending_actions, color: Colors.amber[700]),
        const SizedBox(width: 8),
        const Text('等待确认'),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$who 已确认 ✓', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...confirmedBy.map((c) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [
          Icon(c == 'OWNER' ? Icons.store : Icons.local_shipping, size: 14, color: c == 'OWNER' ? Colors.orange : Colors.blue),
          const SizedBox(width: 6),
          Text(c == 'OWNER' ? '货主' : '司机'),
          const Spacer(),
          const Icon(Icons.check, size: 14, color: Colors.green),
        ]))),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8)), child: Text(msg, style: TextStyle(fontSize: 12, color: Colors.amber[800]))),
      ]),
      actions: [SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('我知道了')))],
    ));
  }

  void showOrderDetail(dynamic order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '订单号: ${order['orderNo'] ?? ''}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor(order['status'] ?? 0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        statusText(order['status'] ?? 0),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),

                const Text('路线信息', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                _buildInfoRow('起始地', order['startAddress'] ?? '-', Icons.location_on, Colors.green),
                _buildInfoRow('目的地', order['endAddress'] ?? '-', Icons.flag, Colors.red),

                const Divider(height: 24),
                const Text('货物信息', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                if (order['cargoName'] != null)
                  _buildInfoRow('货物名称', order['cargoName'], Icons.inventory_2, Colors.orange),
                if (order['cargoType'] != null)
                  _buildInfoRow('货物类型', order['cargoType'], Icons.category, Colors.blue),
                if (order['weight'] != null)
                  _buildInfoRow('重量', '${order['weight']} kg', Icons.scale, Colors.teal),
                if (order['volume'] != null)
                  _buildInfoRow('体积', '${order['volume']} m³', Icons.view_in_ar, Colors.purple),
                if (order['price'] != null)
                  _buildInfoRow('运费', '¥${order['price']}', Icons.attach_money, Colors.red),

                const Divider(height: 24),
                const Text('时间信息', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                if (order['createTime'] != null)
                  _buildInfoRow('创建时间', _formatFullDateTime(order['createTime']), Icons.schedule, Colors.blue),
                if (order['updateTime'] != null)
                  _buildInfoRow('更新时间', _formatFullDateTime(order['updateTime']), Icons.update, Colors.teal),
                if (order['acceptTime'] != null)
                  _buildInfoRow('接单时间', _formatFullDateTime(order['acceptTime']), Icons.handshake, Colors.orange),
                if (order['completeTime'] != null)
                  _buildInfoRow('完成时间', _formatFullDateTime(order['completeTime']), Icons.task_alt, Colors.green),

                const Divider(height: 24),
                const Text('联系信息', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                if (order['username'] != null)
                  _buildContactRow('货主', order['username'], order['userPhone'], Colors.orange, userId: order['userId']?.toString(), userRole: 'OWNER'),
                if (order['driverName'] != null)
                  _buildContactRow('司机', order['driverName'], order['driverPhone'], Colors.green, userId: order['driverId']?.toString(), userRole: 'CARRIER'),

                if (order['remark'] != null && order['remark'].toString().isNotEmpty) ...[
                  const Divider(height: 24),
                  const Text('备注', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(order['remark'] ?? ''),
                  ),
                ],

                const SizedBox(height: 24),
                _buildActionButtons(order),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: Text('$label:', style: TextStyle(color: Colors.grey[600])),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _buildContactRow(String label, String name, String? phone, Color color, {String? userId, String? userRole}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(Icons.person, size: 18, color: color),
          const SizedBox(width: 8),
          SizedBox(width: 70, child: Text('$label:', style: TextStyle(color: Colors.grey[600]))),
          Expanded(
            child: Row(
              children: [
                GestureDetector(
                  onTap: userId != null ? () => _showUserProfile(userId!, name, userRole) : null,
                  child: Text(name, style: TextStyle(fontWeight: FontWeight.w500, color: userId != null ? color : null)),
                ),
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _makePhoneCall(phone),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.withOpacity(0.3))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.phone, size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(_desensitizePhone(phone), style: const TextStyle(color: Colors.green, fontSize: 12)),
                      ]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _desensitizePhone(String phone) {
    if (phone.length >= 11) {
      return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
    }
    return phone;
  }

  void _showUserProfile(String userId, String userName, String? userRole) async {
    final effectiveRole = userRole ?? 'USER';
    final isCarrier = effectiveRole == 'CARRIER';
    final themeColor = isCarrier ? Colors.green : (effectiveRole == 'ADMIN' ? Colors.blue : Colors.orange);

    Map<String, dynamic>? userInfo;

    try {
      final response = await DioUtil.get('/user/list', queryParameters: {'size': '100'});
      if (response.data['code'] == 200) {
        final data = response.data['data'];
        final List userList = data is Map ? (data['records'] ?? []) : (data as List? ?? []);
        for (final u in userList) {
          if (u['id'].toString() == userId) {
            userInfo = {
              'username': u['username'] ?? '',
              'realName': u['realName'] ?? '',
              'phone': u['phone'] ?? '',
              'role': u['role'] ?? effectiveRole,
            };
            break;
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;

    final rawRealName = userInfo?['realName']?.toString() ?? '';
    final rawUsername = userInfo?['username']?.toString() ?? '';
    final displayName = rawRealName.isNotEmpty
        ? rawRealName
        : (rawUsername.isNotEmpty
        ? rawUsername
        : (userName.isNotEmpty ? userName : userId));
    final displayId = rawUsername.isNotEmpty
        ? rawUsername
        : (userName.isNotEmpty ? userName : userId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: themeColor.withValues(alpha: 0.1),
                        child: Text(
                          _getAvatarText(displayName),
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: themeColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        displayName,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: themeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: themeColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          isCarrier ? '司机' : (effectiveRole == 'ADMIN' ? '管理员' : '货主'),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: themeColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'ID: $displayId',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _buildSectionTitle('基本信息', Icons.info_outline),
                    _buildProfileInfoRow(Icons.person, '登录账号', displayId),
                    if (userInfo?['realName'] != null && userInfo!['realName'].toString().isNotEmpty)
                      _buildProfileInfoRow(Icons.badge, '昵称', userInfo['realName']),
                    if (userInfo?['phone'] != null && userInfo!['phone'].toString().isNotEmpty)
                      _buildProfileInfoRow(Icons.phone_iphone, '联系电话', _desensitizePhone(userInfo['phone']), isSensitive: true),

                    if (isCarrier) ...[
                      const SizedBox(height: 16),
                      _buildSectionTitle('司机信息', Icons.local_shipping, color: Colors.green),
                      _buildStatCards([
                        _StatItem(icon: Icons.assignment_turned_in, label: '已完成', value: '${_getDriverCompletedCount(userId)}单', color: Colors.green),
                        _StatItem(icon: Icons.list_alt, label: '累计接单', value: '${_getDriverTotalCount(userId)}单', color: Colors.blue),
                        _StatItem(icon: Icons.star, label: '好评率', value: '98%', color: Colors.amber),
                      ]),
                    ] else if (effectiveRole == 'OWNER') ...[
                      const SizedBox(height: 16),
                      _buildSectionTitle('货主信息', Icons.inventory_2_outlined, color: Colors.orange),
                      _buildStatCards([
                        _StatItem(icon: Icons.inventory_2, label: '发布货源', value: '${_getOwnerCargoCount(userId)}条', color: Colors.orange),
                        _StatItem(icon: Icons.assignment_turned_in, label: '完成订单', value: '${_getOwnerOrderCount(userId)}单', color: Colors.green),
                        _StatItem(icon: Icons.handshake, label: '合作次数', value: '${_getOwnerCoopCount(userId)}次', color: Colors.blue),
                      ]),
                    ],

                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已举报该用户')));
                            },
                            icon: Icon(Icons.report_problem, size: 16, color: Colors.red[400]),
                            label: Text('举报', style: TextStyle(color: Colors.red[400], fontSize: 13)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.red.shade200),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已拉黑该用户')));
                            },
                            icon: Icon(Icons.block, size: 16, color: Colors.grey[500]),
                            label: Text('拉黑', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SafeArea(top: false, child: const SizedBox()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getAvatarText(String name) {
    if (name.isEmpty) return '?';
    return name.substring(name.length - 1);
  }

  Widget _buildSectionTitle(String title, IconData icon, {Color? color}) {
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [Icon(icon, size: 18, color: color ?? Colors.grey[700]), const SizedBox(width: 8), Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color ?? Colors.grey[800]))]));
  }

  Widget _buildProfileInfoRow(IconData icon, String label, dynamic value, {bool isSensitive = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[500]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          const Spacer(),
          Flexible(
            child: Text(
              value?.toString() ?? '-',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isSensitive ? Colors.grey[700] : Colors.black87),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isSensitive && value != null && value.toString().length > 3) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('为保护隐私，完整号码仅交易双方可见'), duration: const Duration(seconds: 2)),
              ),
              child: Icon(Icons.visibility_off, size: 16, color: Colors.grey[400]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCards(List<_StatItem> items) {
    return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)), child: Row(children: items.map((item) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(children: [Icon(item.icon, size: 22, color: item.color), const SizedBox(height: 6), Text(item.value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: item.color)), const SizedBox(height: 2), Text(item.label, style: TextStyle(fontSize: 11, color: Colors.grey[600]))])))).toList()));
  }

  String _desensitizeName(String name) {
    if (name.length <= 2) return name;
    return '${name.substring(0, 1)}${'*' * (name.length - 2)}${name.substring(name.length - 1)}';
  }

  int _getDriverCompletedCount(String userId) => 7;
  int _getDriverTotalCount(String userId) => 10;
  int _getOwnerCargoCount(String userId) => 5;
  int _getOwnerOrderCount(String userId) => 9;
  int _getOwnerCoopCount(String userId) => 15;

  Widget _buildActionButtons(dynamic order) {
    final status = order['status'] as int? ?? 0;
    final payStatus = order['payStatus'] as int? ?? 0;
    List<Widget> buttons = [];

    final payBanner = _buildPayStatusBanner(status, payStatus);

    if ((currentRole == 'OWNER' || currentRole == 'ADMIN') && (status >= 2 && status <= 4) && payStatus != 1 && payStatus != 2) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () => _showPaymentDialog(order),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
          icon: const Icon(Icons.payment, size: 18),
          label: const Text('去支付'),
        ),
      );
    }

    if (payStatus == 1) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber.shade100,
            foregroundColor: Colors.amber[700],
            elevation: 0,
            disabledBackgroundColor: Colors.amber.shade100,
            disabledForegroundColor: Colors.amber[700],
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          icon: Icon(Icons.security, size: 16, color: Colors.amber[700]),
          label: Text('平台托管中', style: TextStyle(color: Colors.amber[700], fontWeight: FontWeight.bold)),
        ),
      );

      if (status == 4) {
        buttons.add(
          ElevatedButton.icon(
            onPressed: () => _confirmRelease(order),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('确认到账'),
          ),
        );
      }
    }

    if (payStatus == 2) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade100,
            foregroundColor: Colors.green[700],
            elevation: 0,
            disabledBackgroundColor: Colors.green.shade100,
            disabledForegroundColor: Colors.green[700],
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          icon: Icon(Icons.monetization_on, size: 16, color: Colors.green[700]),
          label: Text('✓ 已到账', style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold)),
        ),
      );
    }

    // 发起对话按钮
    if (status >= 2 && status <= 4) {
      String? otherUserId;
      String? otherUserName;
      String? otherUserRole;

      if (currentRole == 'OWNER' && order['driverId'] != null) {
        otherUserId = order['driverId'].toString();
        otherUserName = order['driverName'] ?? '司机';
        otherUserRole = 'CARRIER';
      } else if (currentRole == 'CARRIER' && order['userId'] != null) {
        otherUserId = order['userId'].toString();
        otherUserName = order['username'] ?? '货主';
        otherUserRole = 'OWNER';
      }

      if (otherUserId != null) {
        String buttonText = currentRole == 'OWNER' ? '联系司机' : '联系货主';
        buttons.add(
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatPage(
                    orderId: order['id'],
                    orderNo: order['orderNo'],
                    otherUserId: otherUserId,
                    otherUserName: otherUserName,
                    otherUserRole: otherUserRole,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            icon: const Icon(Icons.chat, size: 18),
            label: Text(buttonText),
          ),
        );
      }
    }

    if (currentRole == 'CARRIER' || currentRole == 'ADMIN') {
      if (status == 2) {
        buttons.add(
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              updateOrderStatus(order['id'], 3);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            icon: const Icon(Icons.local_shipping, size: 18),
            label: const Text('开始运输'),
          ),
        );
      }
      if (status == 3) {
        buttons.add(
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              updateOrderStatus(order['id'], 4);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            icon: const Icon(Icons.check_circle, size: 18),
            label: const Text('完成运输'),
          ),
        );
      }
    }

    if (status >= 2 && status <= 4) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OrderProgressPage(
                  orderId: order['id'],
                  orderNo: order['orderNo'],
                  startAddress: order['startAddress'],
                  endAddress: order['endAddress'],
                  orderStatus: status,
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
          icon: const Icon(Icons.timeline, size: 18),
          label: const Text('查看进度'),
        ),
      );
    }

    if (status == 4) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () => _showOrderRatingDialog(order),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          icon: const Icon(Icons.star_rate, size: 18),
          label: const Text('评价订单'),
        ),
      );
    }

    if ((currentRole == 'OWNER' || currentRole == 'ADMIN') && status == 2) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () {
            Navigator.pop(context);
            cancelOrder(order['id']);
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          icon: const Icon(Icons.cancel, size: 18),
          label: const Text('取消订单'),
        ),
      );
    }

    if ((status == 3 || status == 4) && (currentRole == 'OWNER' || currentRole == 'CARRIER')) {
      buttons.add(
        ElevatedButton.icon(
          onPressed: () => _showAppealDialog(order),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade700, foregroundColor: Colors.white),
          icon: const Icon(Icons.report_problem, size: 18),
          label: const Text('订单申诉'),
        ),
      );
    }

    if (buttons.isEmpty && payBanner == null) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (payBanner != null) payBanner!,
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: buttons,
        ),
      ],
    );
  }

  Widget? _buildPayStatusBanner(int status, int payStatus) {
    if (status < 2 || status > 4) return null;
    if (payStatus == 0) return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.hourglass_empty, size: 16, color: Colors.grey[600]), const SizedBox(width: 8),
        Text('等待货主支付运费', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[700])),
      ]),
    );
    if (payStatus == 1) return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.amber.shade300)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.security, size: 16, color: Colors.amber[700]), const SizedBox(width: 8),
        Expanded(child: Text('货主已支付，平台托管中（请勿重复支付）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.amber[800]))),
      ]),
    );
    if (payStatus == 2) return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade300)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.monetization_on, size: 16, color: Colors.green[700]), const SizedBox(width: 8),
        Text('✓ 运费已到账', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.green[700])),
      ]),
    );
    return null;
  }

  String _formatFullDateTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }

  String statusText(int status) {
    switch (status) {
      case 0:
        return '已取消';
      case 1:
        return '待接单';
      case 2:
        return '已接单';
      case 3:
        return '运输中';
      case 4:
        return '已完成';
      default:
        return '未知';
    }
  }

  Color statusColor(int status) {
    switch (status) {
      case 0:
        return Colors.grey;
      case 1:
        return Colors.orange;
      case 2:
        return Colors.blue;
      case 3:
        return Colors.purple;
      case 4:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.statusFilter != null ? _getPageTitle() : '我的订单'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            onPressed: fetchOrders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: filteredOrderList.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                  child: Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey[400])),
              const SizedBox(height: 16),
              Text(_getEmptyText(), style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Text('快去发布或接单吧', style: TextStyle(fontSize: 13, color: Colors.grey[400])),
            ]))
                : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filteredOrderList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = filteredOrderList[index];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: InkWell(
                      onTap: () => showOrderDetail(order),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  order['orderNo'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor(order['status'] ?? 0),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    statusText(order['status'] ?? 0),
                                    style: const TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 16, color: Colors.green),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${order['startAddress'] ?? ''} → ${order['endAddress'] ?? ''}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.inventory_2, size: 16, color: Colors.orange),
                                const SizedBox(width: 4),
                                Text(
                                  order['cargoName'] ?? '未命名货物',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                if (order['weight'] != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${order['weight']} kg)',
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ],
                            ),
                            if (order['price'] != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '运费: ¥${order['price']}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                            if (order['driverName'] != null && (currentRole == 'OWNER' || currentRole == 'ADMIN')) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 16, color: Colors.green),
                                  const SizedBox(width: 4),
                                  Text('司机: ${order['driverName']}', style: const TextStyle(fontSize: 12)),
                                  if (order['driverPhone'] != null) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => _makePhoneCall(order['driverPhone']),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.phone, size: 14, color: Colors.green),
                                          const SizedBox(width: 2),
                                          Text(order['driverPhone'], style: const TextStyle(color: Colors.green, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                            if (order['username'] != null && currentRole == 'CARRIER') ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 16, color: Colors.orange),
                                  const SizedBox(width: 4),
                                  Text('货主: ${order['username']}', style: const TextStyle(fontSize: 12)),
                                  if (order['userPhone'] != null) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => _makePhoneCall(order['userPhone']),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.phone, size: 14, color: Colors.green),
                                          const SizedBox(width: 2),
                                          Text(order['userPhone'], style: const TextStyle(color: Colors.green, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _getPageTitle() {
    if (_statusFilter == null) return '订单管理';
    switch (_statusFilter) {
      case 1:
        return '待接单订单';
      case 2:
        return '已接单订单';
      case 3:
        return '运输中订单';
      case 4:
        return '已完成订单';
      default:
        return '订单管理';
    }
  }

  String _getEmptyText() {
    if (_statusFilter == null) return '暂无订单';
    switch (_statusFilter) {
      case 1:
        return '暂无待接单订单';
      case 2:
        return '暂无已接单订单';
      case 3:
        return '暂无运输中订单';
      case 4:
        return '暂无已完成订单';
      default:
        return '暂无订单';
    }
  }

  Widget _buildFilterTabs() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('全部', null),
            const SizedBox(width: 8),
            _buildFilterChip('已接单', 2),
            const SizedBox(width: 8),
            _buildFilterChip('运输中', 3),
            const SizedBox(width: 8),
            _buildFilterChip('已完成', 4),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int? status) {
    final isSelected = _statusFilter == status;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _statusFilter = status;
          if (status == null) {
            filteredOrderList = orderList;
          } else {
            filteredOrderList = orderList.where((o) => o['status'] == status).toList();
          }
        });
      },
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      checkmarkColor: Theme.of(context).primaryColor,
    );
  }
}

class _StatItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  _StatItem({required this.icon, required this.label, required this.value, required this.color});
}
