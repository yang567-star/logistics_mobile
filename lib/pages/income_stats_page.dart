import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IncomeStatsPage extends StatefulWidget {
  const IncomeStatsPage({super.key});

  @override
  State<IncomeStatsPage> createState() => _IncomeStatsPageState();
}

class _IncomeStatsPageState extends State<IncomeStatsPage> {
  List<dynamic> completedOrders = [];
  bool loading = true;
  double totalIncome = 0;
  double monthIncome = 0;
  double weekIncome = 0;
  int totalOrders = 0;
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUserId = prefs.getString('userId');
    });
    _loadIncomeData();
  }

  Future<void> _loadIncomeData() async {
    try {
      final response = await DioUtil.get('/order/my-driver');
      if (response.data['code'] == 200) {
        final allOrders = _extractList(response.data['data']);
        final completed = allOrders.where((o) => o['status'] == 4 && (o['payStatus'] == 2 || o['pay_status'] == 2)).toList();

        final now = DateTime.now();
        final weekAgo = now.subtract(const Duration(days: 7));
        final monthAgo = DateTime(now.year, now.month, 1);

        double total = 0;
        double month = 0;
        double week = 0;

        for (var order in completed) {
          double price = double.tryParse(order['price']?.toString() ?? '0') ?? 0;
          total += price;

          if (order['updateTime'] != null) {
            try {
              final updateTime = DateTime.parse(order['updateTime']);
              if (updateTime.isAfter(monthAgo)) {
                month += price;
              }
              if (updateTime.isAfter(weekAgo)) {
                week += price;
              }
            } catch (e) {
              // ignore parse error
            }
          }
        }

        setState(() {
          completedOrders = completed;
          totalIncome = total;
          monthIncome = month;
          weekIncome = week;
          totalOrders = completed.length;
          loading = false;
        });
      }
    } catch (e) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('收入统计'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            onPressed: _loadIncomeData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadIncomeData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIncomeOverview(),
              const SizedBox(height: 24),
              _buildMonthlyStats(),
              const SizedBox(height: 24),
              _buildIncomeList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomeOverview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade400, Colors.teal.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '累计收入',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            '¥${totalIncome.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本月收入',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '¥${monthIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本周收入',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '¥${weekIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '完成订单',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$totalOrders 单',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyStats() {
    Map<String, double> monthlyData = _getMonthlyData();
    List<String> months = monthlyData.keys.toList()..sort();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '月度收入',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (monthlyData.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('暂无数据', style: TextStyle(color: Colors.grey[600])),
                ),
              )
            else
              ...months.reversed.take(6).map((month) {
                final income = monthlyData[month]!;
                final maxIncome = monthlyData.values.reduce((a, b) => a > b ? a : b);
                final percentage = maxIncome > 0 ? (income / maxIncome) : 0.0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${month.split('-')[0]}年${month.split('-')[1]}月',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            '¥${income.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.teal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percentage,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Map<String, double> _getMonthlyData() {
    Map<String, double> data = {};
    for (var order in completedOrders) {
      if (order['updateTime'] != null && order['price'] != null) {
        try {
          final updateTime = DateTime.parse(order['updateTime']);
          final monthKey = '${updateTime.year}-${updateTime.month.toString().padLeft(2, '0')}';
          double price = double.tryParse(order['price'].toString()) ?? 0;
          data[monthKey] = (data[monthKey] ?? 0) + price;
        } catch (e) {
          // ignore
        }
      }
    }
    return data;
  }

  Widget _buildIncomeList() {
    final recentOrders = completedOrders.take(10).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '最近收入',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '共${completedOrders.length}笔',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (recentOrders.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('暂无收入记录', style: TextStyle(color: Colors.grey[600])),
                ),
              )
            else
              ...recentOrders.map((order) => _buildIncomeItem(order)),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomeItem(dynamic order) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order['cargoName'] ?? '货物运输',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDate(order['updateTime']),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Text(
            '+¥${order['price'] ?? '0'}',
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }
}
