import 'package:flutter/material.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadCount;
  final int pendingTaskCount;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadCount = 0,
    this.pendingTaskCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: const Color(0xFF1565C0),
        unselectedItemColor: Colors.grey[500],
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        items: [
          BottomNavigationBarItem(
            icon: Icon(currentIndex == 0 ? Icons.home_rounded : Icons.home_outlined, size: 24),
            label: '首页',
          ),
          BottomNavigationBarItem(
            icon: Icon(currentIndex == 1 ? Icons.receipt_long : Icons.receipt_long_outlined, size: 24),
            label: '订单',
          ),
          _buildNavItem(
            currentIndex == 2 ? Icons.task_alt : Icons.task_alt_outlined,
            '任务',
            pendingTaskCount,
            2,
          ),
          _buildNavItem(
            currentIndex == 3 ? Icons.notifications : Icons.notifications_outlined,
            '消息',
            unreadCount,
            3,
          ),
          BottomNavigationBarItem(
            icon: Icon(currentIndex == 4 ? Icons.person : Icons.person_outline, size: 24),
            label: '我的',
          ),
        ],
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem(IconData icon, String label, int count, int index) {
    return BottomNavigationBarItem(
      icon: Stack(clipBehavior: Clip.none, children: [
        Icon(icon, size: 24),
        if (count > 0)
          Positioned(right: -8, top: -8, child: Container(
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFEF5350), borderRadius: BorderRadius.circular(10)),
              child: Text(count > 99 ? '99+' : '$count', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)))),
      ]),
      label: label,
    );
  }
}
