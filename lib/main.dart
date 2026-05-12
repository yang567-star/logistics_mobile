import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/dio_util.dart';
import 'pages/login_page.dart';
import 'pages/admin_home_page.dart';
import 'pages/owner_home_page.dart';
import 'pages/carrier_home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      ),
      home: const AuthCheckPage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/admin': (context) => const AdminHomePage(),
        '/owner': (context) => const OwnerHomePage(),
        '/carrier': (context) => const CarrierHomePage(),
      },
    );
  }
}

class AuthCheckPage extends StatefulWidget {
  const AuthCheckPage({super.key});

  @override
  State<AuthCheckPage> createState() => _AuthCheckPageState();
}

class _AuthCheckPageState extends State<AuthCheckPage> {
  String _statusText = '正在初始化...';

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    setState(() => _statusText = '正在检测后端服务...');

    await DioUtil.detectBaseUrl();

    if (!mounted) return;
    setState(() => _statusText = '正在验证登录状态...');

    await _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');

    if (!mounted) return;

    if (token != null && token.isNotEmpty && role != null && role.isNotEmpty) {
      Widget target;
      switch (role) {
        case 'ADMIN':
          target = const AdminHomePage();
          break;
        case 'OWNER':
          target = const OwnerHomePage();
          break;
        case 'CARRIER':
          target = const CarrierHomePage();
          break;
        default:
          target = const LoginPage();
      }
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => target));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(_statusText, style: TextStyle(color: Colors.grey)),
            SizedBox(height: 8),
            Text('后端地址: ${DioUtil.baseUrl.isEmpty ? "检测中..." : DioUtil.baseUrl}',
                style: TextStyle(color: Colors.blueGrey, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
