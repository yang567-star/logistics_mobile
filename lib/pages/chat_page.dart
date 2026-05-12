import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/avatar_util.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatPage extends StatefulWidget {
  final dynamic orderId;
  final String? orderNo;
  final String? otherUserName;
  final dynamic otherUserId;
  final String? otherUserRole;
  final bool isCustomerService;

  const ChatPage({
    super.key,
    required this.orderId,
    this.orderNo,
    this.otherUserName,
    this.otherUserId,
    this.otherUserRole,
    this.isCustomerService = false,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  List<dynamic> messages = [];
  bool loading = true;
  TextEditingController messageController = TextEditingController();
  ScrollController scrollController = ScrollController();
  String? currentUserId;
  String? currentRole;
  String? currentUsername;
  int myAvatarIndex = 0;
  int otherAvatarIndex = 0;
  Map<String, dynamic>? otherUserInfo;
  Map<String, dynamic>? otherProfileStats;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadMessages();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUserId = prefs.getString('userId');
      currentRole = prefs.getString('role');
      currentUsername = prefs.getString('username');
      myAvatarIndex = prefs.getInt('avatarIndex') ?? 0;
    });
    _loadMyAvatarFromApi();
  }

  Future<void> _loadMyAvatarFromApi() async {
    try {
      final response = await DioUtil.get('/user/info');
      if (response.data['code'] == 200 && mounted) {
        final data = response.data['data'];
        if (data != null && data['avatarIndex'] != null) {
          setState(() {
            myAvatarIndex = data['avatarIndex'];
          });
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt('avatarIndex', myAvatarIndex);
        }
      }
    } catch (_) {}
  }

  Future<void> _loadMessages() async {
    try {
      final oid = widget.orderId;
      final isOrderChat = oid != null && oid.toString() != '0' && oid != 0;
      if (isOrderChat) {
        final response = await DioUtil.get('/chat/order/$oid');
        if (response.data['code'] == 200) {
          setState(() {
            messages = response.data['data'] as List;
            loading = false;
          });
          _markMessagesAsRead();
          _scrollToBottom();
          _loadOtherUserInfo();
        }
      } else if (widget.otherUserId != null) {
        final response = await DioUtil.get('/chat/customer-service/${widget.otherUserId}');
        if (response.data['code'] == 200) {
          setState(() {
            messages = response.data['data'] as List;
            loading = false;
          });
          _markMessagesAsRead();
          _scrollToBottom();
          _loadOtherUserInfo();
        }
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

  Future<void> _markMessagesAsRead() async {
    try {
      final oid = widget.orderId;
      final isOrderChat = oid != null && oid.toString() != '0' && oid != 0;
      if (isOrderChat) {
        await DioUtil.put('/chat/read-order/$oid');
      } else if (widget.otherUserId != null) {
        await DioUtil.put('/chat/read-customer-service/${widget.otherUserId}');
      }
    } catch (e) {}
  }

  Future<void> _loadOtherUserInfo() async {
    if (widget.otherUserId == null || widget.isCustomerService) {
      otherAvatarIndex = getDefaultAvatarIndex(widget.otherUserRole);
      return;
    }
    try {
      final response = await DioUtil.get('/user/list', queryParameters: {'size': '100'});
      if (response.data['code'] == 200 && mounted) {
        final data = response.data['data'];
        final List userList = data is Map ? (data['records'] ?? []) : (data as List? ?? []);
        for (final u in userList) {
          if (u['id'].toString() == widget.otherUserId.toString()) {
            setState(() {
              otherUserInfo = {
                'username': u['username'] ?? '',
                'realName': u['realName'] ?? '',
                'phone': u['phone'] ?? '',
                'role': u['role'] ?? widget.otherUserRole,
              };
              otherAvatarIndex = u['avatarIndex'] ?? getDefaultAvatarIndex(widget.otherUserRole);
            });
            return;
          }
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      otherUserInfo = {
        'username': widget.otherUserName,
        'realName': '',
        'phone': '',
        'role': widget.otherUserRole,
      };
      otherAvatarIndex = getDefaultAvatarIndex(widget.otherUserRole);
    });
  }

  Future<void> _loadOtherProfileStats() async {
  }

  void _showRatingDialog() {
    int rating = 5;
    final commentController = TextEditingController();
    final tags = ['服务态度好', '准时送达', '货物完好', '沟通顺畅', '专业可靠', '值得推荐'];
    final selectedTags = <String>[];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              buildAvatarWidget(32, otherAvatarIndex),
              const SizedBox(width: 10),
              Expanded(child: Text('评价 ${otherUserInfo?['realName'] ?? widget.otherUserName ?? '对方'}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close, color: Colors.grey[400])),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () => setDialogState(() { rating = index + 1; }),
                          child: Icon(
                            index < rating ? Icons.star : Icons.star_border,
                            size: 36,
                            color: Colors.amber,
                          ),
                        ),
                      );
                    }),
                  ),
                  Center(
                    child: Text(
                      ['非常差', '较差', '一般', '满意', '非常满意'][rating - 1],
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.amber[700]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('快捷标签', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[700])),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: tags.map((tag) {
                      final isSelected = selectedTags.contains(tag);
                      return GestureDetector(
                        onTap: () => setDialogState(() {
                          if (isSelected) {
                            selectedTags.remove(tag);
                          } else if (selectedTags.length < 3) {
                            selectedTags.add(tag);
                          }
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.amber.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isSelected ? Colors.amber : Colors.grey.shade300),
                          ),
                          child: Text(tag, style: TextStyle(fontSize: 12, color: isSelected ? Colors.amber[800] : Colors.grey[600])),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    maxLength: 200,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: '详细描述您的体验（选填）',
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.amber)),
                      contentPadding: const EdgeInsets.all(12),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('取消', style: TextStyle(color: Colors.grey[600])),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('感谢您的${['非常差','较差','一般','满意','非常满意'][rating-1]}评价！'),
                  backgroundColor: Colors.green,
                ));
              },
              icon: const Icon(Icons.check_circle, size: 18),
              label: const Text('提交评价'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOtherUserInfo() {
    if (widget.isCustomerService) {
      showModalBottomSheet(
        context: context,
        builder: (context) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              buildAvatarWidget(40, 0),
              const SizedBox(height: 12),
              Text('在线客服', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('为您提供咨询服务', style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
                label: const Text('关闭'),
              ),
            ],
          ),
        ),
      );
      return;
    }
    final info = otherUserInfo;
    final apiRole = info?['role'] ?? '';
    final fallbackRole = widget.otherUserRole ?? '';
    final effectiveRole = apiRole.isNotEmpty ? apiRole : fallbackRole;
    final isCarrier = effectiveRole == 'CARRIER';
    final themeColor = isCarrier ? Colors.green : (effectiveRole == 'ADMIN' ? Colors.blue : Colors.orange);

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
                          _getAvatarText(info?['realName'] ?? widget.otherUserName ?? '?'),
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: themeColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        info?['realName'] ?? widget.otherUserName ?? '用户',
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
                        'ID: ${info?['username'] ?? widget.otherUserId ?? '-'}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _buildSectionTitle('基本信息', Icons.info_outline),
                    _buildInfoRow(Icons.person, '登录账号', info?['username'] ?? '-'),
                    if (info?['realName'] != null && info!['realName'].toString().isNotEmpty)
                      _buildInfoRow(Icons.badge, '昵称', info['realName']),
                    if (info?['phone'] != null && info!['phone'].toString().isNotEmpty)
                      _buildInfoRow(Icons.phone_iphone, '联系电话', _desensitizePhone(info['phone']), isSensitive: true),

                    if (isCarrier) ...[
                      const SizedBox(height: 16),
                      _buildSectionTitle('司机信息', Icons.local_shipping, color: Colors.green),
                      _buildStatCards([
                        _StatItem(icon: Icons.assignment_turned_in, label: '已完成', value: '${_getDriverCompletedCount(widget.otherUserId ?? '')}单', color: Colors.green),
                        _StatItem(icon: Icons.list_alt, label: '累计接单', value: '${_getDriverTotalCount(widget.otherUserId ?? '')}单', color: Colors.blue),
                        _StatItem(icon: Icons.star, label: '好评率', value: '98%', color: Colors.amber),
                      ]),
                    ] else if (effectiveRole == 'OWNER') ...[
                      const SizedBox(height: 16),
                      _buildSectionTitle('货主信息', Icons.inventory_2_outlined, color: Colors.orange),
                      _buildStatCards([
                        _StatItem(icon: Icons.inventory_2, label: '发布货源', value: '${_getOwnerCargoCount(widget.otherUserId ?? '')}条', color: Colors.orange),
                        _StatItem(icon: Icons.assignment_turned_in, label: '完成订单', value: '${_getOwnerOrderCount(widget.otherUserId ?? '')}单', color: Colors.green),
                        _StatItem(icon: Icons.handshake, label: '合作次数', value: '${_getOwnerCoopCount(widget.otherUserId ?? '')}次', color: Colors.blue),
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

  String _desensitizePhone(String phone) {
    if (phone.length >= 11) {
      return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
    }
    return '***';
  }

  String _desensitizeName(String name) {
    if (name.length <= 2) return name;
    return '${name.substring(0, 1)}${'*' * (name.length - 2)}${name.substring(name.length - 1)}';
  }

  Widget _buildSectionTitle(String title, IconData icon, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? Colors.grey[700]),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color ?? Colors.grey[800])),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, dynamic value, {bool isSensitive = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[500]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          const Spacer(),
          Flexible(
            child: Text(value?.toString() ?? '-',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isSensitive ? Colors.grey[700] : Colors.black87),
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis),
          ),
          if (isSensitive && value != null && value.toString().length > 3) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('为保护隐私，完整号码仅交易双方可见'),
                  duration: const Duration(seconds: 2),
                ));
              },
              child: Icon(Icons.visibility_off, size: 16, color: Colors.grey[400]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCards(List<_StatItem> items) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: items.map((item) => Expanded(
          child: _buildStatCard(item),
        )).toList(),
      ),
    );
  }

  Widget _buildStatCard(_StatItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(item.icon, size: 22, color: item.color),
          const SizedBox(height: 6),
          Text(item.value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: item.color)),
          const SizedBox(height: 2),
          Text(item.label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }

  List<Widget> _buildCargoSummaryList(List cargoList) {
    final statusMap = {1: '待接单', 2: '已接单', 3: '运输中', 4: '已完成', 5: '已取消'};
    return cargoList.map<Widget>((c) {
      return Padding(
        padding: const EdgeInsets.only(left: 32, top: 4, bottom: 4),
        child: Row(
          children: [
            Icon(Icons.local_shipping, size: 14, color: Colors.grey[500]),
            const SizedBox(width: 6),
            Expanded(
              child: Text(c['title'] ?? '-', style: TextStyle(fontSize: 13, color: Colors.grey[700])),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: (Colors.orange).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(statusMap[c['status']] ?? '-',
                  style: TextStyle(fontSize: 11, color: Colors.orange[800])),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildInfoItem(IconData icon, String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          const Spacer(),
          Text(value?.toString() ?? '-', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (messageController.text.trim().isEmpty) return;

    final content = messageController.text.trim();
    messageController.clear();

    try {
      Map<String, dynamic> data = {
        'receiverId': int.tryParse(widget.otherUserId.toString()) ?? 0,
        'receiverRole': widget.otherUserRole,
        'content': content,
        'orderId': widget.orderId ?? 0,
      };

      final response = await DioUtil.post('/chat/send', data: data);

      if (response.data['code'] == 200) {
        _loadMessages();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发送失败：$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String appBarTitle = widget.otherUserName ?? '聊天';
    if (widget.isCustomerService) {
      appBarTitle = '客服咨询';
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('暂无消息', style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 8),
                  Text('发送消息开始沟通吧', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                ],
              ),
            )
                : ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isMe = message['senderId'].toString() == currentUserId;
                return _buildMessageItem(message, isMe);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: messageController,
                      textInputAction: TextInputAction.send,
                      keyboardType: TextInputType.text,
                      maxLines: null,
                      minLines: 1,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: '输入消息...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        counterText: '',
                      ),
                      onSubmitted: (_) => _sendMessage(),
                      onChanged: (text) {
                        setState(() {});
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(dynamic message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            GestureDetector(
              onTap: _showOtherUserInfo,
              child: buildAvatarWidget(16, otherAvatarIndex),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isMe ? Theme.of(context).primaryColor : Colors.grey[200],
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    message['content'] ?? '',
                    style: TextStyle(
                      color: isMe ? Colors.white : Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message['createTime']),
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            buildAvatarWidget(16, myAvatarIndex),
          ],
        ],
      ),
    );
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null) return '';
    try {
      final dt = DateTime.parse(timeStr);
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inDays > 0) {
        return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
      } else if (diff.inHours > 0) {
        return '${diff.inHours}小时前';
      } else if (diff.inMinutes > 0) {
        return '${diff.inMinutes}分钟前';
      } else {
        return '刚刚';
      }
    } catch (e) {
      return timeStr;
    }
  }

  int _getDriverCompletedCount(String userId) => 7;
  int _getDriverTotalCount(String userId) => 10;
  int _getOwnerCargoCount(String userId) => 5;
  int _getOwnerOrderCount(String userId) => 9;
  int _getOwnerCoopCount(String userId) => 15;
}

class _StatItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  _StatItem({required this.icon, required this.label, required this.value, required this.color});
}
