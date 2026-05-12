import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic> overview = {};
  List<dynamic> orderTrend = [];
  List<dynamic> roleDistribution = [];
  List<dynamic> orderStatusDistribution = [];
  List<dynamic> monthlyStats = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait([
        DioUtil.get('/statistics/overview'),
        DioUtil.get('/statistics/order-trend?days=7'),
        DioUtil.get('/statistics/role-distribution'),
        DioUtil.get('/statistics/order-status-distribution'),
        DioUtil.get('/statistics/monthly-stats?months=6'),
      ]);

      if (mounted) {
        setState(() {
          overview = results[0].data['code'] == 200 ? results[0].data['data'] : {};
          orderTrend = results[1].data['code'] == 200 ? results[1].data['data'] : [];
          roleDistribution = results[2].data['code'] == 200 ? results[2].data['data'] : [];
          orderStatusDistribution = results[3].data['code'] == 200 ? results[3].data['data'] : [];
          monthlyStats = results[4].data['code'] == 200 ? results[4].data['data'] : [];
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('数据统计', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).primaryColor,
          tabs: const [
            Tab(text: '总览'),
            Tab(text: '趋势'),
            Tab(text: '分布'),
            Tab(text: '月报'),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAllData),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadAllData,
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(),
            _buildTrendTab(),
            _buildDistributionTab(),
            _buildMonthlyTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blue.shade600, Colors.blue.shade800]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('平台总览', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildOverviewItem('总用户', '${overview['totalUsers'] ?? 0}', Icons.people),
                    _buildOverviewItem('总订单', '${overview['totalOrders'] ?? 0}', Icons.receipt_long),
                    _buildOverviewItem('总货源', '${overview['totalCargos'] ?? 0}', Icons.inventory_2),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildStatCard('货主', '${overview['ownerCount'] ?? 0}', Colors.green, Icons.person)),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('司机', '${overview['carrierCount'] ?? 0}', Colors.orange, Icons.drive_eta)),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('管理员', '${overview['adminCount'] ?? 0}', Colors.purple, Icons.admin_panel_settings)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildStatCard('已完成', '${overview['completedOrders'] ?? 0}', Colors.teal, Icons.check_circle)),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('进行中', '${overview['inProgressOrders'] ?? 0}', Colors.blue, Icons.local_shipping)),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('待接货源', '${overview['availableCargos'] ?? 0}', Colors.amber, Icons.assignment)),
            ],
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildOverviewItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 24),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildTrendTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('近7天订单趋势', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('每日新增订单与完成订单对比', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 250,
                    child: orderTrend.isEmpty
                        ? const Center(child: Text('暂无数据'))
                        : LineChart(LineChartData(
                      gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 1),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx >= 0 && idx < orderTrend.length) {
                              return Padding(padding: const EdgeInsets.only(top: 8),
                                  child: Text(orderTrend[idx]['date']?.toString() ?? '', style: const TextStyle(fontSize: 10)));
                            }
                            return const Text('');
                          },
                          reservedSize: 30,
                        )),
                        leftTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 35,
                          getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10)),
                        )),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: orderTrend.asMap().entries.map((e) => FlSpot(e.key.toDouble(), ((e.value['total'] as num?) ?? 0).toDouble())).toList(),
                          isCurved: true,
                          color: Colors.blue,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(show: true, color: Colors.blue.withOpacity(0.1)),
                        ),
                        LineChartBarData(
                          spots: orderTrend.asMap().entries.map((e) => FlSpot(e.key.toDouble(), ((e.value['completed'] as num?) ?? 0).toDouble())).toList(),
                          isCurved: true,
                          color: Colors.green,
                          barWidth: 2,
                          dotData: const FlDotData(show: true),
                        ),
                      ],
                    )),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Colors.blue, '总订单'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Colors.green, '已完成'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildDistributionTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('用户角色分布', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 220,
                    child: roleDistribution.isEmpty
                        ? const Center(child: Text('暂无数据'))
                        : PieChart(PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: roleDistribution.map((item) {
                        final count = ((item['count'] as num?) ?? 0).toInt();
                        final total = roleDistribution.fold<int>(0, (sum, e) => sum + ((e['count'] as num?) ?? 0).toInt());
                        return PieChartSectionData(
                          value: count.toDouble(),
                          title: '$count\n${total > 0 ? ((count / total) * 100).toStringAsFixed(1) : 0}%',
                          color: Color((item['color'] as int?) ?? 0xFF9CA3AF),
                          radius: 60,
                          titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                        );
                      }).toList(),
                    )),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: roleDistribution.map((item) => _buildLegendItem(Color((item['color'] as int?) ?? 0xFF9CA3AF), '${item['roleName']?.toString() ?? ''}(${((item['count'] as num?) ?? 0).toInt()})')).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('订单状态分布', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 250,
                    child: orderStatusDistribution.isEmpty
                        ? const Center(child: Text('暂无数据'))
                        : BarChart(BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (orderStatusDistribution.fold<double>(0, (max, e) {
                        final count = ((e['count'] as num?) ?? 0).toDouble();
                        return count > max ? count : max;
                      }) * 1.2).clamp(1, double.infinity),
                      barTouchData: BarTouchData(enabled: true),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx >= 0 && idx < orderStatusDistribution.length) {
                              final name = orderStatusDistribution[idx]['statusName']?.toString() ?? '';
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text(name.length > 2 ? name.substring(0, 2) : name, style: const TextStyle(fontSize: 10)));
                            }
                            return const Text('');
                          },
                          reservedSize: 24,
                        )),
                        leftTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10)),
                        )),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: orderStatusDistribution.asMap().entries.map((e) {
                        final count = ((e.value['count'] as num?) ?? 0).toDouble();
                        final color = Color((e.value['color'] as int?) ?? 0xFF9CA3AF);
                        return BarChartGroupData(x: e.key, barRods: [
                          BarChartRodData(
                            toY: count,
                            fromY: 0,
                            width: 28,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            color: count > 0 ? color : color.withOpacity(0.3),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              color: color.withOpacity(0.1),
                              toY: 1.0,
                            ),
                          )
                        ]);
                      }).toList(),
                    )),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    spacing: 8,
                    runSpacing: 4,
                    children: orderStatusDistribution.asMap().entries.map((e) {
                      final count = ((e.value['count'] as num?) ?? 0).toInt();
                      final color = Color((e.value['color'] as int?) ?? 0xFF9CA3AF);
                      final name = e.value['statusName']?.toString() ?? '';
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$count', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
                          Text(name, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildMonthlyTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ...monthlyStats.asMap().entries.map((entry) {
            final data = entry.value;
            final month = data['month'] ?? '';
            final orderCount = (data['orderCount'] as num?) ?? 0;
            final totalAmount = (data['totalAmount'] as num?) ?? 0;
            final completedCount = (data['completedCount'] as num?) ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(month, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                          child: Text('${orderCount.toInt()} 单', style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w500, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 20),
                              const SizedBox(height: 4),
                              Text('${completedCount.toInt()}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                              Text('完成', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 40, color: Colors.grey.shade200),
                        Expanded(
                          child: Column(
                            children: [
                              Icon(Icons.attach_money, color: Colors.red, size: 20),
                              const SizedBox(height: 4),
                              Text('¥${totalAmount}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                              Text('总金额', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 40, color: Colors.grey.shade200),
                        Expanded(
                          child: Column(
                            children: [
                              Icon(Icons.pie_chart, color: Colors.orange, size: 20),
                              const SizedBox(height: 4),
                              Text(orderCount > 0 ? '${((completedCount / orderCount) * 100).toStringAsFixed(1)}%' : '0%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
                              Text('完成率', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (orderCount > 0) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (completedCount / orderCount).clamp(0.0, 1.0),
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          if (monthlyStats.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('暂无月度数据'))),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
