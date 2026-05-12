import 'package:flutter/material.dart';
import 'package:logistics_mobile/pages/user_manage_page.dart';
import 'package:logistics_mobile/pages/cargo_page.dart';
import 'package:logistics_mobile/pages/vehicle_page.dart';
import 'package:logistics_mobile/pages/vehicle_audit_page.dart';
import 'package:logistics_mobile/pages/order_page.dart';
import 'package:logistics_mobile/pages/profile_page.dart';
import 'package:logistics_mobile/pages/settings_page.dart';
import 'package:logistics_mobile/pages/message_center_page.dart';
import 'package:logistics_mobile/pages/statistics_page.dart';
import 'package:logistics_mobile/widgets/app_bottom_nav.dart';
import 'package:logistics_mobile/utils/avatar_util.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _currentIndex = 0;
  String? username;
  String? realName;
  int avatarIndex = 0;
  int pendingVehicleCount = 0;
  int userCount = 0;
  int cargoCount = 0;
  int orderCount = 0;
  int unreadMessageCount = 0;
  bool loading = true;
  DateTime? _lastPressedTime;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetchStatistics();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      username = prefs.getString('username');
      realName = prefs.getString('realName') ?? prefs.getString('username');
      avatarIndex = prefs.getInt('avatarIndex') ?? 0;
    });
    try {
      final userId = prefs.getString('userId');
      if (userId != null) {
        final response = await DioUtil.get('/user/info');
        if (response.data['code'] == 200 && mounted) {
          setState(() {
            username = response.data['data']['username'];
            realName = response.data['data']['realName'] ?? username;
            avatarIndex = response.data['data']['avatarIndex'] ?? avatarIndex;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchStatistics() async {
    try {
      final vehicleRes = await DioUtil.get('/vehicle/pending-audit');
      final userRes = await DioUtil.get('/user/list');
      final cargoRes = await DioUtil.get('/cargo/list');
      final orderRes = await DioUtil.get('/order/list');
      final unreadRes = await DioUtil.get('/chat/unread-count');

      setState(() {
        pendingVehicleCount = vehicleRes.data['code'] == 200 ? _getListLength(vehicleRes.data['data']) : 0;
        userCount = userRes.data['code'] == 200 ? _getTotalCount(userRes.data['data']) : 0;
        cargoCount = cargoRes.data['code'] == 200 ? _getTotalCount(cargoRes.data['data']) : 0;
        orderCount = orderRes.data['code'] == 200 ? _getTotalCount(orderRes.data['data']) : 0;
        unreadMessageCount = unreadRes.data['code'] == 200 ? (unreadRes.data['data'] ?? 0) : 0;
        loading = false;
      });
    } catch (e) { setState(() { loading = false; }); }
  }

  int _getListLength(dynamic data) {
    if (data is List) return data.length;
    if (data is Map) {
      final records = data['records'];
      if (records is List) return records.length;
    }
    return 0;
  }

  int _getTotalCount(dynamic data) {
    if (data is Map) {
      final total = data['total'];
      if (total is int) return total;
      final records = data['records'];
      if (records is List) return records.length;
    }
    if (data is List) return data.length;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }
        final now = DateTime.now();
        if (_lastPressedTime == null || now.difference(_lastPressedTime!) > const Duration(seconds: 2)) {
          _lastPressedTime = now;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('再按一次退出应用')));
          }
        } else if (mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: _buildBody(),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _currentIndex,
          unreadCount: unreadMessageCount,
          pendingTaskCount: pendingVehicleCount,
          onTap: (index) {
            setState(() => _currentIndex = index);
            if (index == 3) _fetchStatistics();
          },
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0: return _buildHomePage();
      case 1: return const OrderPageContent(role: 'ADMIN');
      case 2: return _buildTaskPage();
      case 3: return _buildMessagePage();
      case 4: return _buildMinePage();
      default: return _buildHomePage();
    }
  }

  Widget _buildHomePage() {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('管理员首页'), centerTitle: true, elevation: 0, backgroundColor: Colors.transparent,
        actions: [
          Container(margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
            child: IconButton(onPressed: () => _showNotifications(), icon: Stack(clipBehavior: Clip.none, children: [
              const Icon(Icons.notifications_outlined, color: Colors.white),
              if (unreadMessageCount > 0)
                Positioned(right: -6, top: -6, child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(unreadMessageCount > 99 ? '99+' : unreadMessageCount.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold), textAlign: TextAlign.center))),
            ])),
          ),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: _fetchStatistics,
        child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 100, 20, 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1565C0), Color(0xFF1976D2), Color(0xFF42A5F5)]),
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
                boxShadow: [BoxShadow(color: const Color(0xFF1565C0).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: Column(children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5)),
                      child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 32)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('欢迎回来，${realName ?? username ?? "管理员"}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5, shadows: [Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))])),
                    const SizedBox(height: 4),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                        child: Text('物流信息服务系统', style: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 13, fontWeight: FontWeight.w500))),
                  ])),
                ]),
                const SizedBox(height: 24),
                Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _buildEnhancedMiniStat('用户数', userCount.toString(), const Color(0xFF42A5F5), Icons.people, () {}),
                    Container(width: 1, height: 50, color: Colors.white.withOpacity(0.3)),
                    _buildEnhancedMiniStat('货源数', cargoCount.toString(), const Color(0xFFFFA726), Icons.inventory_2, () {}),
                    Container(width: 1, height: 50, color: Colors.white.withOpacity(0.3)),
                    _buildEnhancedMiniStat('订单数', orderCount.toString(), const Color(0xFFAB47BC), Icons.list_alt, () {}),
                  ]),
                ),
              ]),
            ),
            if (pendingVehicleCount > 0) ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 24, 16, 0), child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0xFFFFA726).withOpacity(0.15), const Color(0xFFFF6F00).withOpacity(0.08)]), borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFF6F00).withOpacity(0.25), width: 1.5)),
                  child: Row(children: [
                    Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFF6F00).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.directions_car, color: Color(0xFFFF6F00), size: 22)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('待审核车辆', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFFFF6F00).withOpacity(0.9))),
                      Text('有 $pendingVehicleCount 辆车等待审核', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ])),
                    ElevatedButton.icon(onPressed: () { Navigator.push(context, MaterialPageRoute(builder: (context) => const VehicleAuditPage())).then((_) => _fetchStatistics()); },
                        icon: const Icon(Icons.check_circle_outline, size: 16), label: const Text('去审核'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6F00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8))),
                  ],
                  ))),
            ],
            const SizedBox(height: 24),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF1976D2)]), borderRadius: BorderRadius.circular(8)),
                  child: const Text('功能管理', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))),
            ])),
            const SizedBox(height: 12),
            ..._buildMenuList(),
          ]),
        ),
      ),
    );
  }

  List<Widget> _buildMenuList() {
    final menus = [
      {'icon': Icons.people_rounded, 'title': '用户管理', 'subtitle': '管理系统用户账号', 'count': userCount, 'color': const Color(0xFF1565C0), 'page': () => Navigator.push(context, MaterialPageRoute(builder: (context) => const UserManagePage()))},
      {'icon': Icons.inventory_2_rounded, 'title': '货源管理', 'subtitle': '管理货源信息', 'count': cargoCount, 'color': const Color(0xFFFF6F00), 'page': () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CargoPage(role: 'ADMIN')))},
      {'icon': Icons.directions_car_rounded, 'title': '车辆管理', 'subtitle': '管理车辆信息', 'color': const Color(0xFF66BB6A), 'page': () => Navigator.push(context, MaterialPageRoute(builder: (context) => const VehiclePage(role: 'ADMIN')))},
      {'icon': Icons.fact_check_rounded, 'title': '车辆审核', 'subtitle': '审核司机提交的车辆', 'count': pendingVehicleCount, 'color': const Color(0xFF26A69A), 'showBadge': true, 'page': () => Navigator.push(context, MaterialPageRoute(builder: (context) => const VehicleAuditPage())).then((_) => _fetchStatistics())},
      {'icon': Icons.list_alt_rounded, 'title': '订单管理', 'subtitle': '管理运输订单', 'count': orderCount, 'color': const Color(0xFFAB47BC), 'page': () => setState(() => _currentIndex = 1)},
      {'icon': Icons.bar_chart_rounded, 'title': '数据统计', 'subtitle': '查看平台数据报表', 'color': const Color(0xFF5C6BC0), 'page': () => Navigator.push(context, MaterialPageRoute(builder: (context) => StatisticsPage()))},
    ];
    return menus.map((m) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: _buildMenuCard(context,
      icon: m['icon'] as IconData, title: m['title'].toString(), subtitle: m['subtitle'].toString(),
      color: m['color'] as Color, count: m['count'] as int?, showBadge: m['showBadge'] == true, onTap: m['page'] as VoidCallback,
    ))).toList();
  }

  Widget _buildEnhancedMiniStat(String title, String count, Color color, IconData icon, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(count, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.85), fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, int? count, bool showBadge = false, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 2))],
          border: Border.all(color: color.withOpacity(0.08), width: 1),
        ),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 26)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              if (showBadge && count != null) ...[const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                  child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))]]),
            const SizedBox(height: 3), Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          ])),
          if (count != null && !showBadge) ...[
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                child: Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14))),
          ],
          const SizedBox(width: 6), Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
        ]),
      ),
    );
  }

  void _showNotifications() {
    showModalBottomSheet(context: context, builder: (context) => Container(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('消息通知', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (pendingVehicleCount > 0)
          ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFF6F00).withOpacity(0.15), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.directions_car, color: Color(0xFFFF6F00))),
              title: const Text('车辆审核提醒', style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text('有 $pendingVehicleCount 辆车待审核'),
              onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const VehicleAuditPage())).then((_) => _fetchStatistics()); }),
        if (pendingVehicleCount == 0)
          ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF66BB6A).withOpacity(0.15), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.check_circle, color: Color(0xFF66BB6A))),
              title: const Text('暂无新通知', style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: const Text('当前没有待处理的通知')),
      ]),
    ));
  }

  Widget _buildTaskPage() {
    return Scaffold(appBar: AppBar(title: const Text('任务中心'), centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          _buildTaskCard('待审核车辆', pendingVehicleCount.toString(), const Color(0xFFFF6F00), Icons.directions_car, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const VehicleAuditPage())).then((_) => _fetchStatistics())),
          _buildTaskCard('用户管理', userCount.toString(), const Color(0xFF1565C0), Icons.people, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const UserManagePage()))),
          _buildTaskCard('货源管理', cargoCount.toString(), const Color(0xFFFF6F00), Icons.inventory_2, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CargoPage(role: 'ADMIN')))),
          _buildTaskCard('订单管理', orderCount.toString(), const Color(0xFFAB47BC), Icons.list_alt, () => setState(() => _currentIndex = 1)),
        ]));
  }

  Widget _buildTaskCard(String title, String count, Color color, IconData icon, VoidCallback onTap) {
    return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
                  child: Text(count, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
              const SizedBox(width: 8), const Icon(Icons.chevron_right),
            ]), onTap: onTap));
  }

  Widget _buildMessagePage() => MessageCenterPage(role: 'ADMIN', onRefresh: _fetchStatistics);

  Widget _buildMinePage() {
    return Scaffold(appBar: AppBar(title: const Text('个人中心'), centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Column(children: [
            buildAvatarWidget(40, avatarIndex, fallbackText: realName ?? username ?? '管理员', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage())).then((_) => _loadUserInfo())),
            const SizedBox(height: 12), Text(realName ?? username ?? '管理员', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4), const Text('系统管理员', style: TextStyle(color: Colors.grey)),
          ])),
          const SizedBox(height: 24),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.person, color: Color(0xFF1565C0)), title: const Text('个人信息'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage())))),
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.settings, color: Color(0xFF78909C)), title: const Text('系统设置'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())))),
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.logout, color: Colors.red), title: const Text('退出登录', style: TextStyle(color: Colors.red)), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () async {
                    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('确认退出'), content: const Text('确定要退出登录吗？'),
                        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')), ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('确定'))]));
                    if (confirm == true) { final prefs = await SharedPreferences.getInstance(); await prefs.clear(); if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false); }
                  })),
        ]));
  }
}
