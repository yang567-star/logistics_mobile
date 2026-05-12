import 'package:flutter/material.dart';
import 'package:logistics_mobile/utils/dio_util.dart';
import 'cargo_page.dart';

class FavoriteCargoPage extends StatefulWidget {
  const FavoriteCargoPage({super.key});

  @override
  State<FavoriteCargoPage> createState() => _FavoriteCargoPageState();
}

class _FavoriteCargoPageState extends State<FavoriteCargoPage> {
  List<dynamic> favorites = [];
  Map<int, dynamic> cargoMap = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    try {
      final favResponse = await DioUtil.get('/favorite/list');
      if (favResponse.data['code'] == 200) {
        final favList = _extractList(favResponse.data['data']);
        if (favList.isEmpty) {
          setState(() {
            favorites = [];
            cargoMap = {};
            loading = false;
          });
          return;
        }
        final cargoResponse = await DioUtil.get('/cargo/list');
        if (cargoResponse.data['code'] == 200) {
          final allCargos = _extractList(cargoResponse.data['data']);
          final Map<int, dynamic> tempMap = {};
          for (var c in allCargos) {
            tempMap[c['id'] as int] = c;
          }
          final List<dynamic> filtered = [];
          for (var f in favList) {
            final cid = f['cargoId'] as int;
            if (tempMap.containsKey(cid)) {
              filtered.add(tempMap[cid]!);
            }
          }
          setState(() {
            favorites = filtered;
            cargoMap = tempMap;
            loading = false;
          });
        }
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) return data['records'] is List ? data['records'] as List : [];
    return [];
  }

  Future<void> _removeFavorite(dynamic cargoId) async {
    try {
      await DioUtil.delete('/favorite/$cargoId');
      setState(() {
        favorites.removeWhere((c) => c['id'] == cargoId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已取消收藏')),
        );
      }
    } catch (e) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的收藏'),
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
          : favorites.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('暂无收藏货源', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            const SizedBox(height: 8),
            Text('浏览货源时点击爱心图标即可收藏', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('去浏览货源'),
            ),
          ],
        ),
      )
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: favorites.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _buildFavoriteCard(favorites[index]);
        },
      ),
    );
  }

  Widget _buildFavoriteCard(dynamic cargo) {
    final startAddr = cargo['startAddress']?.toString() ?? '';
    final endAddr = cargo['endAddress']?.toString() ?? '';
    final routeText = '$startAddr -> $endAddr';

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CargoPage())),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cargo['cargoName']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text('编号：${cargo['cargoNo']?.toString() ?? '-'}', style: TextStyle(fontSize: 11, color: Colors.grey[500], fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _removeFavorite(cargo['id']),
                    icon: const Icon(Icons.favorite, color: Colors.red, size: 22),
                    tooltip: '取消收藏',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: Colors.green),
                  const SizedBox(width: 4),
                  Expanded(child: Text(routeText, style: TextStyle(fontSize: 12, color: Colors.grey[700]), overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (cargo['cargoType'] != null)
                    Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)), child: Text('${cargo['cargoType']}', style: TextStyle(fontSize: 10, color: Colors.blue[700]))),
                  const SizedBox(width: 6),
                  if (cargo['weight'] != null) Text('${cargo['weight']}kg', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  const Spacer(),
                  Text('¥${cargo['price']?.toString() ?? '-'}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
