import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final realNameController = TextEditingController();
  final phoneController = TextEditingController();
  final codeController = TextEditingController();

  String selectedRole = 'OWNER';
  bool loading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool sendingCode = false;
  int countdown = 0;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    realNameController.dispose();
    phoneController.dispose();
    codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty || phone.length < 11) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入正确的手机号')));
      return;
    }
    setState(() => sendingCode = true);
    try {
      await DioUtil.post('/user/send-code', queryParameters: {'phone': phone, 'username': usernameController.text.trim()});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('验证码已发送！请在后端控制台查看验证码')));
      setState(() { countdown = 60; });
      while (countdown > 0 && mounted) {
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) setState(() => countdown--);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('发送失败：$e')));
    } finally {
      if (mounted) setState(() => sendingCode = false);
    }
  }

  Future<void> handleRegister() async {
    final username = usernameController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();
    final realName = realNameController.text.trim();
    final phone = phoneController.text.trim();
    final code = codeController.text.trim();

    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入账号')));
      return;
    }
    if (username.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('账号至少4个字符')));
      return;
    }
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入密码')));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('密码至少6个字符')));
      return;
    }
    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('两次密码不一致')));
      return;
    }
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入手机号')));
      return;
    }
    if (phone.length != 11) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('手机号格式不正确')));
      return;
    }
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入验证码')));
      return;
    }

    setState(() { loading = true; });

    try {
      final response = await DioUtil.post('/user/register', data: {
        'username': username, 'password': password, 'realName': realName, 'phone': phone, 'role': selectedRole, 'status': 1,
      });
      final res = response.data;
      if (res['code'] == 200 || res['code'] == '200') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('注册成功，请登录')));
        Navigator.pop(context);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['msg'] ?? '注册失败')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('注册异常：$e')));
    } finally {
      if (mounted) setState(() { loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1565C0), Color(0xFF1976D2), Color(0xFF42A5F5)])),
        child: SafeArea(child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
                  child: const Icon(Icons.person_add_rounded, size: 48, color: Colors.white)),
              const SizedBox(height: 20),
              const Text('创建新账号', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1)),
              const SizedBox(height: 6),
              Text('加入物流服务平台', style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14)),
              const SizedBox(height: 28),
              Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 20, offset: const Offset(0, 10))]),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(controller: usernameController,
                        decoration: InputDecoration(labelText: '账号 *', hintText: '4-20位字母或数字',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                            prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF1565C0)), filled: true, fillColor: Colors.grey.shade50),
                        inputFormatters: [LengthLimitingTextInputFormatter(20), FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]'))]),
                    const SizedBox(height: 14),
                    TextField(controller: passwordController, obscureText: obscurePassword,
                        decoration: InputDecoration(labelText: '密码 *', hintText: '至少6个字符',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                            suffixIcon: IconButton(onPressed: () => setState(() => obscurePassword = !obscurePassword),
                                icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20)),
                            filled: true, fillColor: Colors.grey.shade50),
                        inputFormatters: [LengthLimitingTextInputFormatter(20)]),
                    const SizedBox(height: 14),
                    TextField(controller: confirmPasswordController, obscureText: obscureConfirmPassword,
                        decoration: InputDecoration(labelText: '确认密码 *', hintText: '再次输入密码',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                            suffixIcon: IconButton(onPressed: () => setState(() => obscureConfirmPassword = !obscureConfirmPassword),
                                icon: Icon(obscureConfirmPassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20)),
                            filled: true, fillColor: Colors.grey.shade50),
                        inputFormatters: [LengthLimitingTextInputFormatter(20)]),

                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: _buildRoleCard('OWNER', '货主', '发布货源，管理运输', Icons.inventory_2_rounded, const Color(0xFFFF6F00))),
                      const SizedBox(width: 10),
                      Expanded(child: _buildRoleCard('CARRIER', '司机', '接单配送，赚取运费', Icons.drive_eta_rounded, const Color(0xFF66BB6A))),
                    ]),
                    const SizedBox(height: 14),
                    TextField(controller: realNameController,
                        decoration: InputDecoration(labelText: '真实姓名（选填）',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                            prefixIcon: const Icon(Icons.badge_outlined, color: Color(0xFF1565C0)), filled: true, fillColor: Colors.grey.shade50),
                        inputFormatters: [LengthLimitingTextInputFormatter(20)]),
                    const SizedBox(height: 14),
                    TextField(controller: phoneController,
                        decoration: InputDecoration(labelText: '手机号码 *', hintText: '11位手机号',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                            prefixIcon: const Icon(Icons.phone_outlined, color: Color(0xFF1565C0)), filled: true, fillColor: Colors.grey.shade50),
                        keyboardType: TextInputType.phone,
                        inputFormatters: [LengthLimitingTextInputFormatter(11), FilteringTextInputFormatter.digitsOnly]),
                    const SizedBox(height: 14),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(child: TextField(controller: codeController,
                          decoration: InputDecoration(labelText: '验证码 *', hintText: '输入短信验证码',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
                              prefixIcon: const Icon(Icons.verified_user_outlined, color: Color(0xFF1565C0)), filled: true, fillColor: Colors.grey.shade50),
                          keyboardType: TextInputType.number,
                          inputFormatters: [LengthLimitingTextInputFormatter(6), FilteringTextInputFormatter.digitsOnly])),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: sendingCode || countdown > 0 ? null : _sendCode,
                          style: ElevatedButton.styleFrom(backgroundColor: countdown > 0 ? Colors.grey : const Color(0xFFFF6F00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 16)),
                          child: Text(countdown > 0 ? '${countdown}s' : '获取验证码', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ]),

                    const SizedBox(height: 20),
                    SizedBox(width: double.infinity, height: 48,
                        child: ElevatedButton(
                            onPressed: loading ? null : handleRegister,
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                            child: loading ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('注册', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
                  ])),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('已有账号？', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14)),
                TextButton(onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    child: const Text('立即登录', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
              ]),
            ]),
          ),
        )),
      ),
    );
  }

  Widget _buildRoleCard(String role, String title, String subtitle, IconData icon, Color color) {
    final isSelected = selectedRole == role;
    return InkWell(
      onTap: () => setState(() { selectedRole = role; }),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(duration: const Duration(milliseconds: 200), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: isSelected ? color.withOpacity(0.08) : Colors.grey.withOpacity(0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isSelected ? color : Colors.grey.withOpacity(0.25), width: isSelected ? 2 : 1)),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: isSelected ? color.withOpacity(0.15) : Colors.grey.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: isSelected ? color : Colors.grey[400], size: 26)),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isSelected ? color : Colors.grey[600])),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(fontSize: 10, color: isSelected ? color.withOpacity(0.7) : Colors.grey[500]), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
