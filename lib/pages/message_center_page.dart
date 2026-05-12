import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/avatar_util.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:logistics_mobile/pages/chat_page.dart';
import 'package:logistics_mobile/pages/notification_list_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;

class MessageCenterPage extends StatefulWidget {
  final String? role;
  final VoidCallback? onRefresh;
  const MessageCenterPage({super.key, this.role, this.onRefresh});

  @override
  State<MessageCenterPage> createState() => _MessageCenterPageState();
}

class _MessageCenterPageState extends State<MessageCenterPage> {
  List<dynamic> chatConversations = [];
  List<dynamic> notifications = [];
  Map<String, dynamic> latestSystemNotification = {};
  int unreadNotificationCount = 0;
  bool loading = true;
  String? currentUserId;
  String? currentRole;
  Map<String, dynamic> userInfoMap = {};

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('zh', timeago.ZhCnMessages());
    _loadUserInfo();
    _loadData();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUserId = prefs.getString('userId');
      currentRole = prefs.getString('role');
    });
  }

  Future<void> _loadData() async {
    try {
      final chatRes = await DioUtil.get('/chat/conversations');
      final notificationRes = await DioUtil.get('/notification/list');

      setState(() {
        if (chatRes.data['code'] == 200) {
          chatConversations = chatRes.data['data'] as List;
        }
        if (notificationRes.data['code'] == 200) {
          notifications = notificationRes.data['data'] as List;
          unreadNotificationCount = notifications.where((n) => n['isRead'] == false).length;
          final systemNotifications = notifications.where((n) => n['type'] == 'system').toList();
          if (systemNotifications.isNotEmpty) {
            latestSystemNotification = systemNotifications.first;
          }
        }
        loading = false;
      });
      _loadConversationAvatars();
      widget.onRefresh?.call();
    } catch (e) {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('消息中心'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: IconButton(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh, color: Color(0xFF1565C0), size: 20),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionHeader('对话消息', Icons.chat),
            const SizedBox(height: 8),
            _buildChatList(),
            const SizedBox(height: 24),
            _buildSectionHeader('通知消息', Icons.notifications),
            const SizedBox(height: 8),
            _buildNotificationCategories(),
            if (currentRole != 'ADMIN') ...[
              const SizedBox(height: 24),
              _buildCustomerServiceCard(),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _loadConversationAvatars() async {
    final Map<String, dynamic> tempInfo = {};
    for (final conv in chatConversations) {
      final uid = conv['otherUserId']?.toString();
      if (uid != null && uid != currentUserId) {
        tempInfo[uid] = {
          'avatarIndex': conv['otherAvatarIndex'],
          'role': conv['otherUserRole'],
          'username': conv['otherUserName'],
        };
      }
    }
    if (mounted) {
      setState(() {
        userInfoMap = tempInfo;
      });
    }
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF1565C0)),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1565C0))),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    if (chatConversations.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.chat_bubble_outline, size: 40, color: Colors.grey[400]),
                const SizedBox(height: 8),
                Text('暂无对话消息', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: chatConversations.map((conv) => _buildChatCard(conv)).toList(),
    );
  }

  Widget _buildChatCard(dynamic conv) {
    final unreadCount = conv['unreadCount'] ?? 0;
    final otherUid = conv['otherUserId']?.toString();
    final userInfo = userInfoMap[otherUid];
    final avatarIdx = userInfo != null ? (userInfo['avatarIndex'] ?? getDefaultAvatarIndex(userInfo['role'])) : getDefaultAvatarIndex(conv['otherUserRole']);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: ListTile(
          leading: buildAvatarWidget(20, avatarIdx),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  conv['otherUserName'] ?? '用户',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              if (unreadCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                conv['lastMessage'] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                _formatTime(conv['lastMessageTime']),
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ],
          ),
          trailing: conv['orderNo'] != null
              ? Text(
            '订单: ${conv['orderNo']}',
            style: TextStyle(color: Colors.grey[500], fontSize: 11),
          )
              : null,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatPage(
                  orderId: conv['orderId'],
                  orderNo: conv['orderNo'],
                  otherUserId: conv['otherUserId'],
                  otherUserName: conv['otherUserName'],
                  otherUserRole: conv['otherUserRole'],
                ),
              ),
            ).then((_) => _loadData());
          },
        ),
      ),
    );
  }

  Widget _buildNotificationCategories() {
    final systemNotifications = notifications.where((n) => n['type'] == 'system').toList();
    final orderNotifications = notifications.where((n) => n['type'] == 'order').toList();
    final cargoNotifications = notifications.where((n) => n['type'] == 'cargo').toList();
    final vehicleNotifications = notifications.where((n) => n['type'] == 'vehicle').toList();

    return Column(
      children: [
        _buildNotificationCategoryCard(
          '系统通知',
          Icons.info,
          Colors.blue,
          systemNotifications.length,
          systemNotifications.where((n) => n['isRead'] == false).length,
          systemNotifications.isNotEmpty ? systemNotifications.first : null,
          'system',
        ),
        _buildNotificationCategoryCard(
          '订单通知',
          Icons.receipt_long,
          Colors.orange,
          orderNotifications.length,
          orderNotifications.where((n) => n['isRead'] == false).length,
          orderNotifications.isNotEmpty ? orderNotifications.first : null,
          'order',
        ),
        _buildNotificationCategoryCard(
          '货源通知',
          Icons.inventory_2,
          Colors.purple,
          cargoNotifications.length,
          cargoNotifications.where((n) => n['isRead'] == false).length,
          cargoNotifications.isNotEmpty ? cargoNotifications.first : null,
          'cargo',
        ),
        if (widget.role == 'CARRIER' || widget.role == 'ADMIN')
          _buildNotificationCategoryCard(
            '车辆通知',
            Icons.directions_car,
            Colors.green,
            vehicleNotifications.length,
            vehicleNotifications.where((n) => n['isRead'] == false).length,
            vehicleNotifications.isNotEmpty ? vehicleNotifications.first : null,
            'vehicle',
          ),
      ],
    );
  }

  Widget _buildNotificationCategoryCard(
      String title,
      IconData icon,
      Color color,
      int totalCount,
      int unreadCount,
      dynamic latestNotification,
      String type,
      ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.1),
                child: Icon(icon, color: color),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
          title: Text(title),
          subtitle: latestNotification != null
              ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                latestNotification['title'] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          )
              : Text('暂无通知', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (totalCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$totalCount条',
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NotificationListPage(role: widget.role, filterType: type),
              ),
            ).then((_) => _loadData());
          },
        ),
      ),
    );
  }

  Widget _buildCustomerServiceCard() {
    return Column(
      children: [
        _buildSectionHeader('客服咨询', Icons.support_agent),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: const Icon(Icons.support_agent, color: Colors.blue),
            ),
            title: const Text('联系客服'),
            subtitle: const Text('咨询问题、反馈建议'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _startCustomerServiceChat(),
          ),
        ),
      ],
    );
  }

  Future<void> _startCustomerServiceChat() async {
    try {
      final response = await DioUtil.get('/user/list?size=100');
      if (response.data['code'] == 200) {
        final pageData = response.data['data'];
        final List allUsers = pageData is Map ? (pageData['records'] ?? []) : [];
        final admins = allUsers.where((u) => u['role'] == 'ADMIN').toList();

        if (admins.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('暂无可用客服')));
          }
          return;
        }

        if (admins.length == 1) {
          final admin = admins.first;
          Navigator.push(context, MaterialPageRoute(builder: (context) => ChatPage(
            orderId: null,
            orderNo: null,
            otherUserId: admin['id'].toString(),
            otherUserName: admin['realName'] ?? admin['username'] ?? '客服',
            otherUserRole: 'ADMIN',
            isCustomerService: true,
          ))).then((_) => _loadData());
        } else {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text('选择客服'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: admins.length,
                    itemBuilder: (context, index) {
                      final admin = admins[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: const Icon(Icons.support_agent, color: Colors.blue),
                        ),
                        title: Text(admin['realName'] ?? admin['username'] ?? '客服'),
                        subtitle: Text(admin['username'] ?? ''),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => ChatPage(
                            orderId: null,
                            orderNo: null,
                            otherUserId: admin['id'].toString(),
                            otherUserName: admin['realName'] ?? admin['username'] ?? '客服',
                            otherUserRole: 'ADMIN',
                            isCustomerService: true,
                          ))).then((_) => _loadData());
                        },
                      );
                    },
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ],
              );
            },
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.data['msg'] ?? '获取客服列表失败')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('获取客服列表失败：$e')));
      }
    }
  }

  Color _getAvatarColor(String? role) {
    switch (role) {
      case 'ADMIN':
        return Colors.blue;
      case 'OWNER':
        return Colors.orange;
      case 'CARRIER':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getRoleIcon(String? role) {
    switch (role) {
      case 'ADMIN':
        return Icons.admin_panel_settings;
      case 'OWNER':
        return Icons.inventory_2;
      case 'CARRIER':
        return Icons.drive_eta;
      default:
        return Icons.person;
    }
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null) return '';
    try {
      final dt = DateTime.parse(timeStr);
      return timeago.format(dt, locale: 'zh');
    } catch (e) {
      return timeStr;
    }
  }
}
