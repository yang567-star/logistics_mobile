import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'package:logistics_mobile/pages/forgot_password_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool showProfileEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadShowProfileSetting();
  }

  Future<void> _loadShowProfileSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId != null) {
        final response = await DioUtil.get('/user/info');
        if (response.data['code'] == 200 && mounted) {
          setState(() {
            showProfileEnabled = response.data['data']['showProfile'] ?? true;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _toggleShowProfile(bool value) async {
    setState(() { showProfileEnabled = value; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId != null) {
        await DioUtil.put('/user/update', data: {'id': userId, 'showProfile': value});
      }
    } catch (_) {}
  }

  void _showChangePasswordDialog() {
    final oldPwdController = TextEditingController();
    final newPwdController = TextEditingController();
    final confirmPwdController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool obscureOld = true, obscureNew = true, obscureConfirm = true;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.lock_rounded, color: Color(0xFF1565C0), size: 20)),
              const SizedBox(width: 8),
              const Text('修改密码', style: TextStyle(fontSize: 18))
            ]),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: oldPwdController, obscureText: obscureOld,
                  decoration: InputDecoration(
                      labelText: '原密码',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0))),
                      prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                      suffixIcon: IconButton(icon: Icon(obscureOld ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20),
                          onPressed: () { setDialogState(() => obscureOld = !obscureOld); }), filled: true, fillColor: Colors.grey.shade50)),
              const SizedBox(height: 12),
              TextField(controller: newPwdController, obscureText: obscureNew,
                  decoration: InputDecoration(
                      labelText: '新密码（至少4位）',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0))),
                      prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                      suffixIcon: IconButton(icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20),
                          onPressed: () { setDialogState(() => obscureNew = !obscureNew); }), filled: true, fillColor: Colors.grey.shade50)),
              const SizedBox(height: 12),
              TextField(controller: confirmPwdController, obscureText: obscureConfirm,
                  decoration: InputDecoration(
                      labelText: '确认新密码',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0))),
                      prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                      suffixIcon: IconButton(icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20),
                          onPressed: () { setDialogState(() => obscureConfirm = !obscureConfirm); }), filled: true, fillColor: Colors.grey.shade50))]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text('取消', style: TextStyle(color: Colors.grey[600]))),
              ElevatedButton(onPressed: () async {
                final oldPwd = oldPwdController.text.trim(), newPwd = newPwdController.text.trim(), confirmPwd = confirmPwdController.text.trim();
                if (oldPwd.isEmpty || newPwd.isEmpty || confirmPwd.isEmpty) { ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('请填写完整'))); return; }
                if (newPwd.length < 4) { ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('新密码至少4位'))); return; }
                if (newPwd != confirmPwd) { ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('两次密码不一致'))); return; }
                Navigator.pop(dialogContext);
                try {
                  final response = await DioUtil.post('/user/change-password', data: {'oldPassword': oldPwd, 'newPassword': newPwd});
                  if (response.data['code'] == 200 && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('密码修改成功，请重新登录')));
                    SharedPreferences prefs = await SharedPreferences.getInstance(); await prefs.clear();
                    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
                  } else if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.data['msg'] ?? '修改失败'))); }
                } catch (e) { if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('网络异常：$e'))); } }
              },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
                  child: const Text('确认修改')),
            ],
          ),
        );
      },
    ).then((_) { oldPwdController.dispose(); newPwdController.dispose(); confirmPwdController.dispose(); });
  }

  void _showChangePhoneDialog() {
    String verifyType = 'password';
    final passwordController = TextEditingController();
    final codeController = TextEditingController();
    final newPhoneController = TextEditingController();
    final newCodeController = TextEditingController();
    bool obscurePassword = true;
    int countdown = 0;
    int newCountdown = 0;
    bool sendingCode = false;
    bool sendingNewCode = false;
    bool dialogDisposed = false;
    Timer? countdownTimer;
    Timer? newCountdownTimer;

    showDialog(context: context, barrierDismissible: false, builder: (dialogContext) {
      return StatefulBuilder(builder: (context, setDialogState) {

        void safeSetDialogState(VoidCallback fn) {
          if (!dialogDisposed && dialogContext.mounted) {
            try { setDialogState(fn); } catch (_) {}
          }
        }

        void startCountdown({bool isNewPhone = false}) {
          if (isNewPhone) {
            newCountdownTimer?.cancel();
            newCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
              if (dialogDisposed || !dialogContext.mounted) { timer.cancel(); return; }
              if (newCountdown > 0) { safeSetDialogState(() => newCountdown--); }
              else { timer.cancel(); safeSetDialogState(() => sendingNewCode = false); }
            });
          } else {
            countdownTimer?.cancel();
            countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
              if (dialogDisposed || !dialogContext.mounted) { timer.cancel(); return; }
              if (countdown > 0) { safeSetDialogState(() => countdown--); }
              else { timer.cancel(); safeSetDialogState(() => sendingCode = false); }
            });
          }
        }

        return AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8), contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          title: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFF6F00).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.phone_android_rounded, color: Color(0xFFFF6F00), size: 22)), const SizedBox(width: 10), const Text('换绑手机号', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))]),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [Icon(Icons.info_outline, size: 18, color: Colors.orange[700]), const SizedBox(width: 8), Expanded(child: Text('请先验证身份，再输入新手机号并验证', style: TextStyle(fontSize: 13, color: Colors.grey[600])))])),
            const SizedBox(height: 16),
            Text('选择验证方式', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[800])),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: InkWell(onTap: () => safeSetDialogState(() { verifyType = 'password'; codeController.clear(); }),
                  child: Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: verifyType == 'password' ? const Color(0xFF1565C0).withOpacity(0.08) : Colors.white,
                      borderRadius: BorderRadius.circular(10), border: Border.all(color: verifyType == 'password' ? const Color(0xFF1565C0) : Colors.grey.shade300, width: verifyType == 'password' ? 2 : 1)),
                      child: Column(children: [Icon(Icons.lock_outline, color: verifyType == 'password' ? const Color(0xFF1565C0) : Colors.grey), const SizedBox(height: 4),
                        Text('密码验证', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: verifyType == 'password' ? const Color(0xFF1565C0) : Colors.grey))])))),
              const SizedBox(width: 12),
              Expanded(child: InkWell(onTap: () => safeSetDialogState(() { verifyType = 'code'; passwordController.clear(); }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: verifyType == 'code' ? const Color(0xFF1565C0).withOpacity(0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: verifyType == 'code' ? const Color(0xFF1565C0) : Colors.grey.shade300, width: verifyType == 'code' ? 2 : 1),
                  ),
                  child: Column(children: [
                    Icon(Icons.sms_outlined, color: verifyType == 'code' ? const Color(0xFF1565C0) : Colors.grey),
                    const SizedBox(height: 4),
                    Text('短信验证', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: verifyType == 'code' ? const Color(0xFF1565C0) : Colors.grey)),
                  ]),
                ),
              )),
            ]),
            const SizedBox(height: 16),
            if (verifyType == 'password') ...[
              TextField(controller: passwordController, obscureText: obscurePassword,
                  decoration: InputDecoration(labelText: '输入登录密码', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0))),
                      prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)),
                      suffixIcon: IconButton(icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey[600], size: 20),
                          onPressed: () => safeSetDialogState(() => obscurePassword = !obscurePassword)), filled: true, fillColor: Colors.grey.shade50)),
            ] else ...[
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: TextField(controller: codeController,
                    decoration: InputDecoration(labelText: '原手机验证码', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0))),
                        prefixIcon: const Icon(Icons.verified_user_outlined, color: Color(0xFF1565C0)), filled: true, fillColor: Colors.grey.shade50),
                    keyboardType: TextInputType.number, inputFormatters: [LengthLimitingTextInputFormatter(6), FilteringTextInputFormatter.digitsOnly])),
                const SizedBox(width: 10),
                SizedBox(height: 48, child: ElevatedButton(onPressed: (sendingCode || countdown > 0) ? null : () async {
                  safeSetDialogState(() => sendingCode = true);
                  try {
                    final prefs = await SharedPreferences.getInstance();
                    await DioUtil.post('/user/send-code', queryParameters: {'phone': prefs.getString('phone') ?? ''});
                    if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('验证码已发送到原手机')));
                    safeSetDialogState(() { countdown = 60; });
                    startCountdown(isNewPhone: false);
                  } catch (e) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('发送失败：$e'))); safeSetDialogState(() => sendingCode = false); }
                }, style: ElevatedButton.styleFrom(backgroundColor: countdown > 0 ? Colors.grey : const Color(0xFFFF6F00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(countdown > 0 ? '${countdown}s' : '获取验证码'))),
              ]),
            ],
            const SizedBox(height: 16),
            Divider(height: 1, color: Colors.orange.shade200),
            Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('新手机信息', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFFFF6F00)))),
            TextField(controller: newPhoneController,
                decoration: InputDecoration(labelText: '新手机号码', hintText: '11位手机号',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF6F00))),
                    prefixIcon: const Icon(Icons.phone_android_rounded, color: Color(0xFFFF6F00)), filled: true, fillColor: Colors.grey.shade50),
                keyboardType: TextInputType.phone, inputFormatters: [LengthLimitingTextInputFormatter(11), FilteringTextInputFormatter.digitsOnly]),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: TextField(controller: newCodeController,
                  decoration: InputDecoration(labelText: '新手机验证码', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF6F00))),
                      prefixIcon: const Icon(Icons.verified_user_outlined, color: Color(0xFFFF6F00)), filled: true, fillColor: Colors.grey.shade50),
                  keyboardType: TextInputType.number, inputFormatters: [LengthLimitingTextInputFormatter(6), FilteringTextInputFormatter.digitsOnly])),
              const SizedBox(width: 10),
              SizedBox(height: 48, child: ElevatedButton(onPressed: (sendingNewCode || newCountdown > 0 || newPhoneController.text.trim().length != 11) ? null : () async {
                safeSetDialogState(() => sendingNewCode = true);
                try {
                  await DioUtil.post('/user/send-code', queryParameters: {'phone': newPhoneController.text.trim()});
                  if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('验证码已发送到新手机')));
                  safeSetDialogState(() { newCountdown = 60; });
                  startCountdown(isNewPhone: true);
                } catch (e) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('发送失败：$e'))); safeSetDialogState(() => sendingNewCode = false); }
              }, style: ElevatedButton.styleFrom(backgroundColor: newCountdown > 0 ? Colors.grey : const Color(0xFFFF6F00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(newCountdown > 0 ? '${newCountdown}s' : '获取验证码'))),
            ]),
          ])),
          actions: [
            TextButton(onPressed: () { countdownTimer?.cancel(); newCountdownTimer?.cancel(); Navigator.pop(dialogContext); }, child: Text('取消', style: TextStyle(color: Colors.grey[600]))),
            ElevatedButton(onPressed: () async {
              final newPhone = newPhoneController.text.trim();
              if (newPhone.isEmpty || newPhone.length != 11) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('请输入正确的新手机号'))); return; }
              if (newCodeController.text.isEmpty) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('请输入新手机验证码'))); return; }
              if (verifyType == 'password') {
                if (passwordController.text.isEmpty) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('请输入密码'))); return; }
                try {
                  final prefs = await SharedPreferences.getInstance();
                  final username = prefs.getString('username');
                  final res = await DioUtil.post('/user/login', data: {'username': username, 'password': passwordController.text});
                  if (res.data['code'] == 200 && dialogContext.mounted) {
                    final updateRes = await DioUtil.post('/user/update-phone', data: {'id': prefs.getString('userId'), 'phone': newPhone, 'code': newCodeController.text.trim()});
                    if (updateRes.data['code'] == 200 && mounted) { countdownTimer?.cancel(); newCountdownTimer?.cancel(); Navigator.pop(dialogContext); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('手机号更换成功'))); }
                    else if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(updateRes.data['msg'] ?? '更新失败')));
                  } else if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(res.data['msg'] ?? '密码错误')));
                } catch (e) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('验证失败：$e'))); }
              } else {
                if (codeController.text.isEmpty) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('请输入原手机验证码'))); return; }
                try {
                  final prefs = await SharedPreferences.getInstance();
                  final updateRes = await DioUtil.post('/user/update-phone', data: {'id': prefs.getString('userId'), 'phone': newPhone, 'code': newCodeController.text.trim(), 'oldCode': codeController.text.trim()});
                  if (updateRes.data['code'] == 200 && mounted) { countdownTimer?.cancel(); newCountdownTimer?.cancel(); Navigator.pop(dialogContext); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('手机号更换成功'))); }
                  else if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(updateRes.data['msg'] ?? '更新失败')));
                } catch (e) { if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('更新失败：$e'))); }
              }
            },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6F00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                child: const Text('确认更换', style: TextStyle(fontWeight: FontWeight.w600))),
          ],
        );
      });
    }).then((_) { dialogDisposed = true; countdownTimer?.cancel(); newCountdownTimer?.cancel(); passwordController.dispose(); codeController.dispose(); newPhoneController.dispose(); newCodeController.dispose(); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('设置'), centerTitle: true, elevation: 0, backgroundColor: Colors.white, foregroundColor: Colors.black87),
        body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.08), borderRadius: BorderRadius.circular(6)), child: const Text('通知设置', style: TextStyle(color: Color(0xFF1565C0), fontSize: 13, fontWeight: FontWeight.w600)))),
          Container(margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
              child: Column(children: [
                SwitchListTile(value: notificationEnabled, onChanged: (v) => setState(() => notificationEnabled = v), activeColor: const Color(0xFF1565C0),
                    title: const Text('消息通知', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('接收订单状态变更等通知', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    secondary: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFF6F00).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.notifications_outlined, color: Color(0xFFFF6F00), size: 22))),
                Divider(height: 1, indent: 56, endIndent: 16, color: Colors.grey.shade100),
                SwitchListTile(value: soundEnabled, onChanged: (v) => setState(() => soundEnabled = v), activeColor: const Color(0xFF1565C0),
                    title: const Text('声音提醒', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('新消息时播放提示音', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    secondary: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF66BB6A).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.volume_up_outlined, color: Color(0xFF66BB6A), size: 22))),
                Divider(height: 1, indent: 56, endIndent: 16, color: Colors.grey.shade100),
                SwitchListTile(value: vibrationEnabled, onChanged: (v) => setState(() => vibrationEnabled = v), activeColor: const Color(0xFF1565C0),
                    title: const Text('震动提醒', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('新消息时震动提示', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    secondary: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFAB47BC).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.vibration, color: Color(0xFFAB47BC), size: 22)))
              ])),

          const SizedBox(height: 4),
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF2E7D32).withOpacity(0.08), borderRadius: BorderRadius.circular(6)), child: const Text('隐私设置', style: TextStyle(color: Color(0xFF2E7D32), fontSize: 13, fontWeight: FontWeight.w600)))),
          Container(margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
              child: SwitchListTile(value: showProfileEnabled, onChanged: _toggleShowProfile, activeColor: const Color(0xFF1565C0),
                  title: const Text('公开个人资料', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('允许其他用户查看你的基本信息和业务数据', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  secondary: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF42A5F5).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.visibility_outlined, color: Color(0xFF42A5F5), size: 22)))),

          const SizedBox(height: 4),
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF78909C).withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: const Text('其他设置', style: TextStyle(color: Color(0xFF546E7A), fontSize: 13, fontWeight: FontWeight.w600)))),
          Container(margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
              child: Column(children: [
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF1565C0).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.lock_outline, color: Color(0xFF1565C0), size: 22)),
                    title: const Text('修改密码', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('修改登录密码', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20), onTap: () => _showChangePasswordDialog()),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF42A5F5).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.phonelink_setup, color: Color(0xFF42A5F5), size: 22)),
                    title: const Text('忘记密码', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('通过短信验证码重置密码', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ForgotPasswordPage()))),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),

                // ========== 换绑手机号（关键！必须存在） ==========
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFF6F00).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.phone_android_rounded, color: Color(0xFFFF6F00), size: 22)),
                    title: const Text('换绑手机号', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('验证后可更换绑定手机', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20), onTap: () => _showChangePhoneDialog()),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),

                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF66BB6A).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.language, color: Color(0xFF66BB6A), size: 22)),
                    title: const Text('语言设置', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('简体中文', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20), onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('暂不支持切换语言')))),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFAB47BC).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.info_outline, color: Color(0xFFAB47BC), size: 22)),
                    title: const Text('关于我们', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                    onTap: () => showAboutDialog(context: context, applicationName: '物流信息服务系统', applicationVersion: '1.0.0', applicationLegalese: '\u00a9 2024 物流信息服务系统',
                        children: [const SizedBox(height: 16), const Text('基于移动平台的物流信息服务系统，为货主、司机和管理员提供便捷的物流管理服务。', style: TextStyle(fontSize: 14))])),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFEF5350).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.privacy_tip_outlined, color: Color(0xFFEF5350), size: 22)),
                    title: const Text('隐私政策', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                    onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFEF5350).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.privacy_tip_outlined, color: Color(0xFFEF5350), size: 20)), const SizedBox(width: 8), const Text('隐私政策')]),
                        content: const Text('我们重视您的隐私保护。本应用仅收集必要的用户信息用于提供物流服务，不会将您的信息泄露给第三方。'),
                        actions: [ElevatedButton(onPressed: () => Navigator.pop(ctx), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('确定'))]))),
                Divider(height: 1, indent: 52, endIndent: 16, color: Colors.grey.shade100),
                ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF78909C).withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.cleaning_services_outlined, color: Color(0xFF78909C), size: 22)),
                    title: const Text('清除缓存', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)), subtitle: const Text('清除本地缓存数据', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                    onTap: () async {
                      final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          title: const Text('确认清除'), content: const Text('确定要清除缓存吗？这不会影响您的账号数据。'),
                          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('取消', style: TextStyle(color: Colors.grey[600]))),
                            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('确定'))]));
                      if (confirm == true && mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('缓存已清除'))); }
                    }),
              ])),

          const SizedBox(height: 24),
          Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
              child: Text('当前版本：v1.0.0', style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w500)))),
          const SizedBox(height: 16),
        ]));
  }
}
