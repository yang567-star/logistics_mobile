import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/avatar_util.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:logistics_mobile/pages/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? userInfo;
  bool loading = true;
  bool editing = false;
  int selectedAvatarIndex = 0;
  String userRole = '';

  final realNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');

      if (userId != null) {
        final response = await DioUtil.get('/user/info');
        if (response.data['code'] == 200) {
          setState(() {
            userInfo = response.data['data'];
            realNameController.text = userInfo?['realName'] ?? '';
            phoneController.text = userInfo?['phone'] ?? '';
            emailController.text = userInfo?['email'] ?? '';
            selectedAvatarIndex = userInfo?['avatarIndex'] ?? 0;
            userRole = userInfo?['role'] ?? '';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        final isAuthError = e.toString().contains('401');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAuthError ? '登录已过期，请重新登录' : '加载失败：$e'),
            duration: const Duration(seconds: 3),
            action: isAuthError ? SnackBarAction(label: '去登录', textColor: Colors.white, onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
            }) : null,
          ),
        );
      }
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    try {
      final uid = userInfo?['id'] ?? userInfo?['userId'];
      final data = <String, dynamic>{
        'id': uid,
        'username': userInfo?['username'],
        'realName': realNameController.text.trim(),
        'phone': phoneController.text.trim(),
        'role': userInfo?['role'],
        'status': userInfo?['status'],
        'avatarIndex': selectedAvatarIndex,
      };
      if (userInfo?['password'] != null && userInfo!['password'].toString().isNotEmpty) {
        data['password'] = userInfo!['password'];
      }
      final response = await DioUtil.put('/user/update', data: data);

      if (response.data['code'] == 200) {
        setState(() {
          editing = false;
          userInfo?['realName'] = realNameController.text.trim();
          userInfo?['phone'] = phoneController.text.trim();
          userInfo?['email'] = emailController.text.trim();
          userInfo?['avatarIndex'] = selectedAvatarIndex;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('保存成功')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '保存失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存异常：$e')),
        );
      }
    }
  }

  Future<void> _saveAvatarOnly() async {
    try {
      final uid = userInfo?['id'] ?? userInfo?['userId'];
      final data = <String, dynamic>{
        'id': uid,
        'username': userInfo?['username'],
        'realName': userInfo?['realName'],
        'phone': userInfo?['phone'],
        'role': userInfo?['role'],
        'status': userInfo?['status'],
        'avatarIndex': selectedAvatarIndex,
      };
      if (userInfo?['password'] != null && userInfo!['password'].toString().isNotEmpty) {
        data['password'] = userInfo!['password'];
      }
      final response = await DioUtil.put('/user/update', data: data);
      if (response.data['code'] == 200) {
        setState(() {
          userInfo?['avatarIndex'] = selectedAvatarIndex;
        });
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('avatarIndex', selectedAvatarIndex);
      }
    } catch (_) {}
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('选择头像', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: getDisplayAvatars(userRole).length,
                  itemBuilder: (context, index) {
                    final displayAvatars = getDisplayAvatars(userRole);
                    final globalIdx = localToGlobalIndex(index, userRole);
                    final isSelected = globalIdx == selectedAvatarIndex;
                    return GestureDetector(
                      onTap: () {
                        final oldGlobal = selectedAvatarIndex;
                        setState(() {
                          selectedAvatarIndex = globalIdx;
                        });
                        Navigator.pop(context);
                        if (oldGlobal != globalIdx && userInfo != null) {
                          _saveAvatarOnly();
                        }
                      },
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.blue, width: 3)
                              : Border.all(color: Colors.grey.shade200),
                          boxShadow: isSelected
                              ? [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 8)]
                              : null,
                        ),
                        child: ClipOval(
                          child: Image.network(
                            displayAvatars[index]['url']!,
                            fit: BoxFit.cover,
                            headers: const {'Cache-Control': 'max-age=86400'},
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                      : null,
                                  strokeWidth: 2,
                                  color: Colors.grey[400],
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(Icons.person, size: 30, color: Colors.grey[400]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String roleText(String? role) {
    switch (role) {
      case 'ADMIN':
        return '系统管理员';
      case 'OWNER':
        return '货主';
      case 'CARRIER':
        return '承运司机';
      default:
        return '普通用户';
    }
  }

  IconData roleIcon(String? role) {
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

  Color roleColor(String? role) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('个人信息'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          if (!loading && !editing)
            IconButton(
              onPressed: () => setState(() => editing = true),
              icon: const Icon(Icons.edit),
            ),
          if (editing)
            TextButton(
              onPressed: _saveProfile,
              child: const Text('保存'),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Center(
              child: Column(
                children: [
                  buildAvatarWidget(50, selectedAvatarIndex, onTap: _showAvatarPicker),
                  const SizedBox(height: 16),
                  Text(
                    userInfo?['realName'] ?? userInfo?['username'] ?? '用户',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: roleColor(userInfo?['role']).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: roleColor(userInfo?['role'])),
                    ),
                    child: Text(
                      roleText(userInfo?['role']),
                      style: TextStyle(
                        color: roleColor(userInfo?['role']),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Column(
                children: [
                  _buildProfileItem(Icons.person_outline, '登录账号', userInfo?['username'] ?? '-', const Color(0xFF1565C0), null),
                  Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                  editing
                      ? _buildEditField(Icons.badge_outlined, '用户昵称', realNameController, const Color(0xFFFF6F00), '请输入昵称', [LengthLimitingTextInputFormatter(20)])
                      : _buildProfileItem(Icons.badge_outlined, '用户昵称', userInfo?['realName'] ?? '未设置', const Color(0xFFFF6F00), null),
                  Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                  InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())),
                    child: _buildProfileItem(
                      Icons.phone_outlined,
                      '手机号码',
                      userInfo?['phone'] ?? '未设置',
                      const Color(0xFF66BB6A),
                      const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                      subtitle: editing ? '点击前往设置页换绑' : null,
                    ),
                  ),
                  Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                  editing
                      ? _buildEditField(Icons.email_outlined, '电子邮箱', emailController, const Color(0xFFAB47BC), '请输入邮箱', [LengthLimitingTextInputFormatter(50)], keyboardType: TextInputType.emailAddress)
                      : _buildProfileItem(Icons.email_outlined, '电子邮箱', userInfo?['email'] ?? '未设置', const Color(0xFFAB47BC), null),
                ],
              ),
            ),
            if (editing) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => setState(() => editing = false),
                child: const Text('取消编辑'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(IconData icon, String title, String? value, Color color, Widget? trailing, {String? subtitle}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.grey[800])),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) Text(value, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          if (subtitle != null) Text(subtitle, style: TextStyle(color: Color(0xFFFF6F00), fontSize: 12, fontStyle: FontStyle.italic)),
        ],
      ),
      trailing: trailing,
    );
  }

  Widget _buildEditField(IconData icon, String label, TextEditingController controller, Color color, String hintText, List<TextInputFormatter> formatters, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: label,
                hintText: hintText,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: 2)),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              keyboardType: keyboardType,
              inputFormatters: formatters,
            ),
          ),
        ],
      ),
    );
  }
}
