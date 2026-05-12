import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationListPage extends StatefulWidget {
  final String? role;
  final String? filterType;
  const NotificationListPage({super.key, this.role, this.filterType});

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  List<dynamic> notifications = [];
  int unreadCount = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('zh', timeago.ZhCnMessages());
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      final response = await DioUtil.get('/notification/list');
      if (response.data['code'] == 200) {
        final allNotifications = response.data['data'] as List;
        setState(() {
          if (widget.filterType != null) {
            notifications = allNotifications.where((n) => n['type'] == widget.filterType).toList();
          } else {
            notifications = allNotifications;
          }
          unreadCount = notifications.where((n) => n['isRead'] == false).length;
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

  Future<void> _markAsRead(dynamic id) async {
    try {
      await DioUtil.put('/notification/read/$id');
      _loadNotifications();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败：$e')),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final response = await DioUtil.put('/notification/read-all');
      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('全部已标记为已读')),
          );
          _loadNotifications();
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

  Future<void> _deleteNotification(dynamic id) async {
    try {
      final response = await DioUtil.delete('/notification/$id');
      if (response.data['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('删除成功')),
          );
          _loadNotifications();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败：$e')),
        );
      }
    }
  }

  void _showNotificationDetail(dynamic notification) {
    if (notification['isRead'] == false) {
      _markAsRead(notification['id']);
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            _getTypeIcon(notification['type']),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                notification['title'] ?? '',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              notification['content'] ?? '',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Text(
              '发送者：${notification['sender'] ?? '系统'}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            Text(
              '时间：${_formatTime(notification['createTime'])}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Widget _getTypeIcon(String? type) {
    switch (type) {
      case 'system':
        return const Icon(Icons.info, color: Colors.blue);
      case 'order':
        return const Icon(Icons.receipt_long, color: Colors.orange);
      case 'vehicle':
        return const Icon(Icons.directions_car, color: Colors.green);
      case 'cargo':
        return const Icon(Icons.inventory_2, color: Colors.purple);
      default:
        return const Icon(Icons.notifications, color: Colors.grey);
    }
  }

  Color _getTypeColor(String? type) {
    switch (type) {
      case 'system':
        return Colors.blue;
      case 'order':
        return Colors.orange;
      case 'vehicle':
        return Colors.green;
      case 'cargo':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getTypeName(String? type) {
    switch (type) {
      case 'system':
        return '系统通知';
      case 'order':
        return '订单通知';
      case 'vehicle':
        return '车辆通知';
      case 'cargo':
        return '货源通知';
      default:
        return '通知';
    }
  }

  String _getPageTitle() {
    if (widget.filterType == null) return '消息通知';
    return _getTypeName(widget.filterType);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getPageTitle()),
        centerTitle: true,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text('全部已读'),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('暂无消息通知', style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final notification = notifications[index];
                    final isUnread = notification['isRead'] == false;

                    return Dismissible(
                      key: Key(notification['id'].toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) {
                        _deleteNotification(notification['id']);
                      },
                      child: Card(
                        elevation: isUnread ? 3 : 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isUnread
                              ? BorderSide(color: _getTypeColor(notification['type']).withOpacity(0.5))
                              : BorderSide.none,
                        ),
                        child: ListTile(
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                backgroundColor: _getTypeColor(notification['type']).withOpacity(0.1),
                                child: _getTypeIcon(notification['type']),
                              ),
                              if (isUnread)
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  notification['title'] ?? '',
                                  style: TextStyle(
                                    fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getTypeColor(notification['type']).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _getTypeName(notification['type']),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: _getTypeColor(notification['type']),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                notification['content'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(notification['createTime']),
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          onTap: () => _showNotificationDetail(notification),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
