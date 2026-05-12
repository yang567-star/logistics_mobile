import 'package:flutter/material.dart';
import 'package:logistics_mobile/pages/order_page.dart';
import 'package:logistics_mobile/pages/cargo_page.dart';
import 'package:logistics_mobile/pages/profile_page.dart';
import 'package:logistics_mobile/pages/my_vehicle_page.dart';
import 'package:logistics_mobile/pages/settings_page.dart';
import 'package:logistics_mobile/pages/message_center_page.dart';
import 'package:logistics_mobile/pages/income_stats_page.dart';
import 'package:logistics_mobile/pages/recommend_page.dart';
import 'package:logistics_mobile/pages/favorite_cargo_page.dart';
import 'package:logistics_mobile/pages/wallet_page.dart';
import 'package:logistics_mobile/widgets/app_bottom_nav.dart';
import 'package:logistics_mobile/utils/avatar_util.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CarrierHomePage extends StatefulWidget {
  const CarrierHomePage({super.key});

  @override
  State<CarrierHomePage> createState() => _CarrierHomePageState();
}

class _CarrierHomePageState extends State<CarrierHomePage> {
  int _currentIndex = 0;
  String? username;
  int avatarIndex = 2;
  int availableCargoCount = 0;
  int myOrderCount = 0;
  int inProgressCount = 0;
  int completedCount = 0;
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
      avatarIndex = prefs.getInt('avatarIndex') ?? 2;
    });
    try {
      final userId = prefs.getString('userId');
      if (userId != null) {
        final response = await DioUtil.get('/user/info');
        if (response.data['code'] == 200 && mounted) {
          final data = response.data['data'];
          setState(() {
            username = data['username'];
            final apiRole = data['role'] ?? 'CARRIER';
            avatarIndex = data['avatarIndex'] ?? getDefaultAvatarIndex(apiRole);
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchStatistics() async {
    try {
      final availableRes = await DioUtil.get('/cargo/available');
      final myOrderRes = await DioUtil.get('/order/my-driver');
      final unreadRes = await DioUtil.get('/chat/unread-count');

      setState(() {
        final availableList = _extractList(availableRes.data['data']);
        final orderList = _extractList(myOrderRes.data['data']);
        availableCargoCount = availableList.length;
        myOrderCount = orderList.length;
        inProgressCount = orderList.where((o) => o['status'] == 3).length;
        final acceptedCount = orderList.where((o) => o['status'] == 2).length;
        completedCount = orderList.where((o) => o['status'] == 4).length;
        unreadMessageCount = unreadRes.data['code'] == 200 ? (unreadRes.data['data'] ?? 0) : 0;
        loading = false;
      });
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
          pendingTaskCount: 0,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
            if (index == 3) {
              _fetchStatistics();
            }
          },
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildHomePage();
      case 1:
        return const OrderPageContent(role: 'CARRIER');
      case 2:
        return _buildTaskPage();
      case 3:
        return _buildMessagePage();
      case 4:
        return _buildMinePage();
      default:
        return _buildHomePage();
    }
  }

  Widget _buildHomePage() {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('司机首页'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              onPressed: () => setState(() => _currentIndex = 3),
              icon: Stack(clipBehavior: Clip.none, children: [
                const Icon(Icons.notifications_outlined, color: Colors.white),
                if (unreadMessageCount > 0)
                  Positioned(right: -6, top: -6, child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)), constraints: const BoxConstraints(minWidth: 18, minHeight: 18), child: Text(unreadMessageCount > 99 ? '99+' : unreadMessageCount.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold), textAlign: TextAlign.center))),
              ]),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _fetchStatistics,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 100, 20, 24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2E7D32), Color(0xFF43A047), Color(0xFF66BB6A)]),
                  borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
                  boxShadow: [BoxShadow(color: const Color(0xFF2E7D32).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Column(children: [
                  Row(children: [
                    Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5)),
                        child: const Icon(Icons.drive_eta, color: Colors.white, size: 32)),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('欢迎，${username ?? "司机"}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5, shadows: [Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))])),
                      const SizedBox(height: 4),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: Text('接单赚钱，轻松配送', style: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 13, fontWeight: FontWeight.w500))),
                    ])),
                  ]),
                  const SizedBox(height: 24),
                  Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _buildEnhancedMiniStat('待接货源', availableCargoCount.toString(), const Color(0xFFFFA726), Icons.inventory_2, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CargoPage(role: 'CARRIER', statusFilter: 1)))),
                      Container(width: 1, height: 50, color: Colors.white.withOpacity(0.3)),
                      _buildEnhancedMiniStat('运输中', inProgressCount.toString(), const Color(0xFFAB47BC), Icons.local_shipping, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 3)))),
                      Container(width: 1, height: 50, color: Colors.white.withOpacity(0.3)),
                      _buildEnhancedMiniStat('已完成', completedCount.toString(), const Color(0xFF26A69A), Icons.check_circle, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 4)))),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF43A047)]), borderRadius: BorderRadius.circular(8)),
                    child: const Text('常用功能', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))),
              ])),
              const SizedBox(height: 12),
              GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, padding: const EdgeInsets.symmetric(horizontal: 16), childAspectRatio: 0.9,
                children: [
                  _buildGridItem(Icons.auto_awesome_rounded, '智能推荐', const Color(0xFFAB47BC), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RecommendPage()))),
                  _buildGridItem(Icons.assignment_rounded, '待接货源', const Color(0xFFFFA726), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CargoPage(role: 'CARRIER', statusFilter: 1)))),
                  _buildGridItem(Icons.directions_car_rounded, '我的车辆', const Color(0xFF66BB6A), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MyVehiclePage()))),
                  _buildGridItem(Icons.wallet_rounded, '收入统计', const Color(0xFF26A69A), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const IncomeStatsPage()))),
                  _buildGridItem(Icons.history_rounded, '历史订单', const Color(0xFF7E57C2), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 4)))),
                  _buildGridItem(Icons.favorite_rounded, '我的收藏', const Color(0xFFEC407A), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FavoriteCargoPage()))),
                  _buildGridItem(Icons.account_balance_wallet_rounded, '我的钱包', const Color(0xFF5C6BC0), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const WalletPage()))),
                  _buildGridItem(Icons.settings_rounded, '系统设置', const Color(0xFF78909C), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage()))),
                ],
              ),
              if (inProgressCount > 0) ...[
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [const Color(0xFF42A5F5).withOpacity(0.15), const Color(0xFF1976D2).withOpacity(0.08)]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1976D2).withOpacity(0.3), width: 1.5),
                      boxShadow: [BoxShadow(color: const Color(0xFF1976D2).withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: const Color(0xFF1976D2).withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.local_shipping, color: Color(0xFF1976D2), size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text('运输中的订单', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF1976D2).withOpacity(0.9))),
                          const Spacer(),
                          Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFF1976D2), borderRadius: BorderRadius.circular(14),
                                  boxShadow: [BoxShadow(color: const Color(0xFF1976D2).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2))]),
                              child: Text('$inProgressCount 单', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                        ]),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF1976D2), Color(0xFF42A5F5)]),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [BoxShadow(color: const Color(0xFF1976D2).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                          ),
                          child: ElevatedButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 3))),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                              padding: EdgeInsets.zero,
                            ),
                            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.visibility_rounded, size: 18, color: Colors.white), SizedBox(width: 8),
                              Text('查看运输中订单', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white))
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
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

  Widget _buildGridItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))], border: Border.all(color: color.withOpacity(0.08), width: 1)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withOpacity(0.12), color.withOpacity(0.04)]), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22)),
        const SizedBox(height: 6), Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey[700]), textAlign: TextAlign.center),
      ]),
    ));
  }

  Widget _buildTaskPage() {
    return Scaffold(appBar: AppBar(title: const Text('任务中心'), centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          _buildTaskCard('待接货源', availableCargoCount.toString(), Colors.orange, Icons.inventory_2, () => Navigator.push(context, MaterialPageRoute(builder: (context) => _buildAvailableCargoPage())).then((_) => _fetchStatistics())),
          _buildTaskCard('运输中订单', inProgressCount.toString(), Colors.purple, Icons.local_shipping, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 3))).then((_) => _fetchStatistics())),
          _buildTaskCard('已完成订单', completedCount.toString(), Colors.green, Icons.check_circle, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderPageContent(role: 'CARRIER', statusFilter: 4))).then((_) => _fetchStatistics())),
        ]));
  }

  Widget _buildAvailableCargoPage() { return Scaffold(appBar: AppBar(title: const Text('待接货源'), centerTitle: true), body: const Center(child: Text('待接货源'))); }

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

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature功能开发中，敬请期待')));
  }

  Widget _buildMessagePage() => MessageCenterPage(role: 'CARRIER', onRefresh: _fetchStatistics);

  Widget _buildMinePage() {
    return Scaffold(appBar: AppBar(title: const Text('个人中心'), centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Column(children: [
            buildAvatarWidget(40, avatarIndex, fallbackText: username ?? '司机', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage())).then((_) => _loadUserInfo())),
            const SizedBox(height: 12), Text(username ?? '司机', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4), const Text('承运司机', style: TextStyle(color: Colors.grey)),
          ])),
          const SizedBox(height:24),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.person, color: Color(0xFF1565C0)), title: const Text('个人信息'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage())))),
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.directions_car, color: Color(0xFF66BB6A)), title: const Text('我的车辆'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MyVehiclePage())))),
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.account_balance_wallet, color: Color(0xFF7E57C2)), title: const Text('我的钱包'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const WalletPage())))),
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), margin: EdgeInsets.zero, elevation: 0,
              child: ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.settings, color: Color(0xFF78909C)), title: const Text('设置'), trailing: const Icon(Icons.chevron_right, color: Colors.grey),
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
