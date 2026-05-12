import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserManagePage extends StatefulWidget {
  const UserManagePage({super.key});

  @override
  State<UserManagePage> createState() => _UserManagePageState();
}

class _UserManagePageState extends State<UserManagePage> {
  List<dynamic> userList = [];
  bool loading = false;
  String? currentRole;
  bool isSuperAdmin = false;
  String selectedRoleFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadCurrentRole();
  }

  Future<void> _loadCurrentRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentRole = prefs.getString('role');
    });
    _checkSuperAdmin();
    fetchUsers();
  }

  Future<void> _checkSuperAdmin() async {
    try {
      final response = await DioUtil.get('/user/is-super-admin');
      if (response.data['code'] == 200) {
        setState(() {
          isSuperAdmin = response.data['data'] == true;
        });
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> fetchUsers() async {
    setState(() {
      loading = true;
    });

    try {
      final response = await DioUtil.get('/user/list');
      final res = response.data;

      if (res['code'] == 200) {
        final data = res['data'];
        setState(() {
          userList = data is List ? data : (data is Map ? (data['records'] ?? []) : []);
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

  List<dynamic> get filteredUserList {
    if (selectedRoleFilter == 'ALL') {
      return userList;
    }
    return userList.where((u) => u['role'] == selectedRoleFilter).toList();
  }

  void _showUserForm({Map<String, dynamic>? user}) {
    final usernameController =
    TextEditingController(text: user?['username']?.toString() ?? '');
    final passwordController = TextEditingController();
    final realNameController =
    TextEditingController(text: user?['realName']?.toString() ?? '');
    final phoneController =
    TextEditingController(text: user?['phone']?.toString() ?? '');
    String role = user?['role']?.toString() ?? 'OWNER';
    int status = user?['status'] ?? 1;
    bool setAsSuperAdmin = user?['isSuperAdmin'] == true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(user == null ? '新增用户' : '编辑用户'),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: usernameController,
                      decoration: const InputDecoration(
                        labelText: '登录账号 *',
                        hintText: '4-20位字母或数字',
                        border: OutlineInputBorder(),
                        helperText: '用于系统登录的唯一标识，创建后不可修改',
                      ),
                      enabled: user == null,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(20),
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (user == null)
                      TextField(
                        controller: passwordController,
                        decoration: const InputDecoration(
                          labelText: '登录密码',
                          hintText: '6-20位，留空默认123456',
                          border: OutlineInputBorder(),
                          helperText: '建议包含字母和数字',
                        ),
                        obscureText: true,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(20),
                        ],
                      ),
                    if (user == null) const SizedBox(height: 12),
                    TextField(
                      controller: realNameController,
                      decoration: const InputDecoration(
                        labelText: '用户昵称',
                        hintText: '最多20个字符',
                        border: OutlineInputBorder(),
                        helperText: '显示名称，便于识别',
                      ),
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(20),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(
                        labelText: '手机号码',
                        hintText: '11位手机号',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(11),
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: role,
                      decoration: const InputDecoration(
                        labelText: '用户角色 *',
                        border: OutlineInputBorder(),
                        helperText: '决定用户权限范围',
                      ),
                      items: [
                        if (isSuperAdmin || user?['role'] == 'ADMIN')
                          const DropdownMenuItem(value: 'ADMIN', child: Text('管理员 - 系统全部权限')),
                        const DropdownMenuItem(value: 'OWNER', child: Text('货主 - 发布货源管理')),
                        const DropdownMenuItem(value: 'CARRIER', child: Text('司机 - 承运配送订单')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            role = value;
                          });
                        }
                      },
                    ),
                    if (isSuperAdmin && role == 'ADMIN') ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('超级管理员'),
                        subtitle: const Text('可管理其他管理员账号'),
                        value: setAsSuperAdmin,
                        onChanged: (value) {
                          setDialogState(() {
                            setAsSuperAdmin = value;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: status,
                      decoration: const InputDecoration(
                        labelText: '账号状态',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('启用')),
                        DropdownMenuItem(value: 0, child: Text('禁用')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            status = value;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final username = usernameController.text.trim();

                    if (username.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('登录账号不能为空')),
                      );
                      return;
                    }

                    if (username.length < 4) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('登录账号至少4个字符')),
                      );
                      return;
                    }

                    final phone = phoneController.text.trim();
                    if (phone.isNotEmpty && phone.length != 11) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('手机号应为11位')),
                      );
                      return;
                    }

                    final password = passwordController.text.trim();
                    if (user == null && password.isNotEmpty && password.length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('密码至少6个字符')),
                      );
                      return;
                    }

                    try {
                      if (user == null) {
                        final response = await DioUtil.post(
                          '/user/add',
                          data: {
                            'username': username,
                            'password': password.isEmpty ? '123456' : password,
                            'realName': realNameController.text.trim(),
                            'phone': phone,
                            'role': role,
                            'status': status,
                            'isSuperAdmin': role == 'ADMIN' ? setAsSuperAdmin : false,
                          },
                        );
                        if (response.data['code'] == 200) {
                          if (mounted) {
                            Navigator.pop(context);
                            fetchUsers();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('添加成功')),
                            );
                          }
                        } else {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(response.data['msg'] ?? '添加失败')),
                            );
                          }
                        }
                      } else {
                        final response = await DioUtil.put(
                          '/user/update',
                          data: {
                            'id': user['id'],
                            'username': username,
                            'realName': realNameController.text.trim(),
                            'phone': phone,
                            'role': role,
                            'status': status,
                            'password': user['password'],
                            'isSuperAdmin': role == 'ADMIN' ? setAsSuperAdmin : false,
                          },
                        );
                        if (response.data['code'] == 200) {
                          if (mounted) {
                            Navigator.pop(context);
                            fetchUsers();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('修改成功')),
                            );
                          }
                        } else {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(response.data['msg'] ?? '修改失败')),
                            );
                          }
                        }
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('操作异常：$e')),
                        );
                      }
                    }
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> deleteUser(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除该用户吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await DioUtil.delete('/user/$id');
      if (response.data['code'] == 200) {
        if (mounted) {
          fetchUsers();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('删除成功')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '删除失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除异常：$e')),
        );
      }
    }
  }

  Future<void> toggleUserStatus(Map<String, dynamic> user) async {
    int newStatus = user['status'] == 1 ? 0 : 1;
    try {
      final response = await DioUtil.put(
        '/user/status',
        queryParameters: {'id': user['id'], 'status': newStatus},
      );
      if (response.data['code'] == 200) {
        if (mounted) {
          fetchUsers();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(newStatus == 1 ? '已启用' : '已禁用')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response.data['msg'] ?? '操作失败')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作异常：$e')),
        );
      }
    }
  }

  String roleText(String role) {
    switch (role) {
      case 'ADMIN':
        return '管理员';
      case 'OWNER':
        return '货主';
      case 'CARRIER':
        return '司机';
      default:
        return role;
    }
  }

  Color roleColor(String role) {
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

  IconData roleIcon(String role) {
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

  String statusText(int status) {
    return status == 1 ? '启用' : '禁用';
  }

  Color statusColor(int status) {
    return status == 1 ? Colors.green : Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('用户管理'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            onPressed: fetchUsers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: currentRole == 'ADMIN'
          ? FloatingActionButton(
        onPressed: () => _showUserForm(),
        child: const Icon(Icons.add),
      )
          : null,
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : filteredUserList.isEmpty
                ? const Center(child: Text('暂无用户数据'))
                : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filteredUserList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final user = filteredUserList[index];
                return _buildUserCard(user);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text('角色筛选：', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('全部', 'ALL'),
                  const SizedBox(width: 8),
                  _buildFilterChip('管理员', 'ADMIN'),
                  const SizedBox(width: 8),
                  _buildFilterChip('货主', 'OWNER'),
                  const SizedBox(width: 8),
                  _buildFilterChip('司机', 'CARRIER'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String role) {
    final isSelected = selectedRoleFilter == role;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          selectedRoleFilter = role;
        });
      },
      selectedColor: Colors.blue.withOpacity(0.2),
      checkmarkColor: Colors.blue,
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final role = user['role'] ?? '';
    final status = user['status'] ?? 1;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: roleColor(role).withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: roleColor(role).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(roleIcon(role), color: roleColor(role), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            user['realName'] ?? user['username'] ?? '',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: roleColor(role),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              roleText(role),
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '登录账号：${user['username'] ?? ''}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor(status)),
                  ),
                  child: Text(
                    statusText(status),
                    style: TextStyle(color: statusColor(status), fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.phone, size: 14, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  user['phone'] ?? '未填写手机号',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            if (currentRole == 'ADMIN') ...[
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isSuperAdmin || role != 'ADMIN') ...[
                    TextButton.icon(
                      onPressed: () => toggleUserStatus(user),
                      icon: Icon(
                        status == 1 ? Icons.block : Icons.check_circle,
                        size: 18,
                        color: status == 1 ? Colors.orange : Colors.green,
                      ),
                      label: Text(
                        status == 1 ? '禁用' : '启用',
                        style: TextStyle(color: status == 1 ? Colors.orange : Colors.green),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showUserForm(user: Map<String, dynamic>.from(user)),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('编辑'),
                    ),
                    TextButton.icon(
                      onPressed: () => deleteUser(user['id']),
                      icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                      label: const Text('删除', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                  if (!isSuperAdmin && role == 'ADMIN') ...[
                    Text(
                      '仅查看',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
