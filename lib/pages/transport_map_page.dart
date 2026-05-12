import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:logistics_mobile/utils/dio_util.dart';

class TransportMapPage extends StatefulWidget {
  final dynamic orderId;
  final String? orderNo;
  final String? startAddress;
  final String? endAddress;

  const TransportMapPage({
    super.key,
    required this.orderId,
    this.orderNo,
    this.startAddress,
    this.endAddress,
  });

  @override
  State<TransportMapPage> createState() => _TransportMapPageState();
}

class _TransportMapPageState extends State<TransportMapPage>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  bool _loading = true;
  bool _dataLoaded = false;
  String? _errorMsg;

  Map<String, dynamic>? _orderData;
  List<Map<String, dynamic>> _waypoints = [];
  int _currentIndex = 0;
  int _completedCount = 0;
  int _totalNodes = 0;

  Map<String, dynamic>? _startGeo;
  Map<String, dynamic>? _endGeo;

  bool _showBottomSheet = true;
  Timer? _refreshTimer;
  ll.LatLng? _initialCenter;
  double _initialZoom = 10;

  @override
  void initState() {
    super.initState();
    _loadRouteData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _loadRouteData(silent: true);
    });
  }

  void _setInitialView() {
    _dataLoaded = true;
    if (_waypoints.isNotEmpty) {
      final wp = _waypoints[_currentIndex < _waypoints.length ? _currentIndex : 0];
      final lat = wp['latitude'];
      final lng = wp['longitude'];
      if (lat != null && lng != null) {
        _initialCenter = ll.LatLng((lat as num).toDouble(), (lng as num).toDouble());
        _initialZoom = 12;
      } else if (_startGeo != null && _startGeo!['latitude'] != null) {
        _initialCenter = ll.LatLng(
          (_startGeo!['latitude'] as num).toDouble(),
          (_startGeo!['longitude'] as num).toDouble(),
        );
        _initialZoom = 10;
      }
    } else if (_startGeo != null && _startGeo!['latitude'] != null) {
      _initialCenter = ll.LatLng(
        (_startGeo!['latitude'] as num).toDouble(),
        (_startGeo!['longitude'] as num).toDouble(),
      );
      _initialZoom = 10;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_initialCenter != null && mounted) {
        try {
          _mapController.move(_initialCenter!, _initialZoom);
        } catch (_) {}
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRouteData({bool silent = false}) async {
    if (!silent) {
      setState(() => _loading = true);
    }
    try {
      final response =
      await DioUtil.get('/map/order-route/${widget.orderId}');
      if (response.data['code'] == 200) {
        final data = response.data['data'];
        setState(() {
          _orderData = data;
          _waypoints = List<Map<String, dynamic>>.from(data['waypoints'] ?? []);
          _currentIndex = data['currentIndex'] ?? 0;
          _completedCount = data['completedCount'] ?? 0;
          _totalNodes = data['totalNodes'] ?? 0;
          _startGeo = data['startGeo'] != null
              ? Map<String, dynamic>.from(data['startGeo'])
              : null;
          _endGeo = data['endGeo'] != null
              ? Map<String, dynamic>.from(data['endGeo'])
              : null;
          _loading = false;
          _errorMsg = null;
        });
        _setInitialView();
      } else {
        if (!silent) {
          setState(() {
            _loading = false;
            _errorMsg = response.data['msg'] ?? '加载失败';
          });
        }
      }
    } catch (e) {
      if (!silent) {
        setState(() {
          _loading = false;
          _errorMsg = '网络错误：$e';
        });
      }
    }
  }

  void _fitBounds() {
    final points = <ll.LatLng>[];
    for (final wp in _waypoints) {
      final lat = wp['latitude'];
      final lng = wp['longitude'];
      if (lat != null && lng != null) {
        points.add(ll.LatLng(
          (lat as num).toDouble(),
          (lng as num).toDouble(),
        ));
      }
    }
    if (_startGeo != null &&
        _startGeo!['latitude'] != null &&
        _startGeo!['longitude'] != null) {
      points.add(ll.LatLng(
        (_startGeo!['latitude'] as num).toDouble(),
        (_startGeo!['longitude'] as num).toDouble(),
      ));
    }
    if (_endGeo != null &&
        _endGeo!['latitude'] != null &&
        _endGeo!['longitude'] != null) {
      points.add(ll.LatLng(
        (_endGeo!['latitude'] as num).toDouble(),
        (_endGeo!['longitude'] as num).toDouble(),
      ));
    }
    if (points.length >= 2) {
      try {
        double minLat = double.infinity;
        double maxLat = double.negativeInfinity;
        double minLng = double.infinity;
        double maxLng = double.negativeInfinity;
        for (final p in points) {
          if (p.latitude < minLat) minLat = p.latitude;
          if (p.latitude > maxLat) maxLat = p.latitude;
          if (p.longitude < minLng) minLng = p.longitude;
          if (p.longitude > maxLng) maxLng = p.longitude;
        }
        final center = ll.LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
        final latDiff = (maxLat - minLat).abs();
        final lngDiff = (maxLng - minLng).abs();
        final zoom = (latDiff > lngDiff ? latDiff : lngDiff) < 1
            ? 12.0
            : math.max(4.0, 9.0 - (latDiff > lngDiff ? latDiff : lngDiff));
        _mapController.move(center, zoom);
      } catch (_) {}
    } else if (points.isNotEmpty) {
      _mapController.move(points.first, 10);
    }
  }

  void _centerOnCurrent() {
    if (_currentIndex < _waypoints.length) {
      final wp = _waypoints[_currentIndex];
      final lat = wp['latitude'];
      final lng = wp['longitude'];
      if (lat != null && lng != null) {
        _mapController.move(
          ll.LatLng((lat as num).toDouble(), (lng as num).toDouble()),
          12,
        );
      }
    }
  }

  Color _getMarkerColor(int index, String? nodeType) {
    if (index == _currentIndex) return Colors.orange;
    if (nodeType == 'START') return Colors.green;
    if (nodeType == 'END') return Colors.red;
    final status = _waypoints[index]['status'];
    if (status == 1) return Colors.blue;
    return Colors.grey;
  }

  IconData _getMarkerIcon(int index, String? nodeType) {
    if (nodeType == 'START') return Icons.play_arrow;
    if (nodeType == 'END') return Icons.flag;
    if (index == _currentIndex) return Icons.my_location;
    final status = _waypoints[index]['status'];
    if (status == 1) return Icons.check_circle;
    return Icons.radio_button_unchecked;
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    if (_startGeo != null &&
        _startGeo!['latitude'] != null &&
        _startGeo!['longitude'] != null) {
      markers.add(Marker(
        point: ll.LatLng(
          (_startGeo!['latitude'] as num).toDouble(),
          (_startGeo!['longitude'] as num).toDouble(),
        ),
        width: 40,
        height: 40,
        child: _buildMarkerWidget(Icons.local_shipping, Colors.green, 28),
      ));
    }

    for (int i = 0; i < _waypoints.length; i++) {
      final wp = _waypoints[i];
      final lat = wp['latitude'];
      final lng = wp['longitude'];
      if (lat == null || lng == null) continue;

      final nodeType = wp['nodeType'] as String?;
      final color = _getMarkerColor(i, nodeType);
      final icon = _getMarkerIcon(i, nodeType);

      markers.add(Marker(
        point: ll.LatLng((lat as num).toDouble(), (lng as num).toDouble()),
        width: i == _currentIndex ? 44 : 36,
        height: i == _currentIndex ? 44 : 36,
        child: GestureDetector(
          onTap: () => _showWaypointDetail(i),
          child: i == _currentIndex
              ? _buildPulsingMarker(icon, color)
              : _buildMarkerWidget(icon, color, i == _currentIndex ? 26 : 22),
        ),
      ));
    }

    if (_endGeo != null &&
        _endGeo!['latitude'] != null &&
        _endGeo!['longitude'] != null) {
      markers.add(Marker(
        point: ll.LatLng(
          (_endGeo!['latitude'] as num).toDouble(),
          (_endGeo!['longitude'] as num).toDouble(),
        ),
        width: 40,
        height: 40,
        child: _buildMarkerWidget(Icons.location_on, Colors.red, 28),
      ));
    }

    return markers;
  }

  Widget _buildMarkerWidget(IconData icon, Color color, double size) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, color: color, size: size),
    );
  }

  Widget _buildPulsingMarker(IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color, width: 3),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  List<Polyline> _buildPolylines() {
    final points = <ll.LatLng>[];

    if (_startGeo != null &&
        _startGeo!['latitude'] != null &&
        _startGeo!['longitude'] != null) {
      points.add(ll.LatLng(
        (_startGeo!['latitude'] as num).toDouble(),
        (_startGeo!['longitude'] as num).toDouble(),
      ));
    }

    for (final wp in _waypoints) {
      final lat = wp['latitude'];
      final lng = wp['longitude'];
      if (lat != null && lng != null) {
        points.add(ll.LatLng((lat as num).toDouble(), (lng as num).toDouble()));
      }
    }

    if (_endGeo != null &&
        _endGeo!['latitude'] != null &&
        _endGeo!['longitude'] != null) {
      points.add(ll.LatLng(
        (_endGeo!['latitude'] as num).toDouble(),
        (_endGeo!['longitude'] as num).toDouble(),
      ));
    }

    if (points.length < 2) return [];

    final completedPoints = <ll.LatLng>[];
    final pendingPoints = <ll.LatLng>[];
    bool foundPending = false;

    for (int i = 0; i < points.length; i++) {
      if (!foundPending) {
        completedPoints.add(points[i]);
      } else {
        pendingPoints.add(points[i]);
      }
      if (i > 0 && i - 1 < _waypoints.length) {
        if (_waypoints[i - 1]['status'] != 1) {
          foundPending = true;
        }
      }
    }

    final lines = <Polyline>[];

    if (completedPoints.length >= 2) {
      lines.add(Polyline(
        points: completedPoints,
        strokeWidth: 4.0,
        color: Colors.green,
      ));
    }

    if (pendingPoints.isNotEmpty) {
      final allPending = <ll.LatLng>[
        if (completedPoints.isNotEmpty) completedPoints.last,
        ...pendingPoints,
      ];
      if (allPending.length >= 2) {
        lines.add(Polyline(
          points: allPending,
          strokeWidth: 3.0,
          color: Colors.orange,
        ));
      }
    }

    return lines;
  }

  void _showWaypointDetail(int index) {
    final wp = _waypoints[index];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getMarkerColor(index, wp['nodeType'])
                        .withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getMarkerIcon(index, wp['nodeType']),
                    color: _getMarkerColor(index, wp['nodeType']),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wp['nodeName'] ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        wp['location'] ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(wp['status']),
              ],
            ),
            if (wp['description'] != null) ...[
              const SizedBox(height: 16),
              Text(
                wp['description'],
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
            ],
            if (wp['completeTime'] != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    '完成时间: ${_formatDateTime(wp['completeTime'])}',
                    style:
                    TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(dynamic status) {
    final isCompleted = status == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isCompleted
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isCompleted ? '已完成' : '进行中',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isCompleted ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.month}-${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }

  String _getStatusText(int? status) {
    switch (status) {
      case 1: return '待接单';
      case 2: return '已接单';
      case 3: return '运输中';
      case 4: return '已完成';
      default: return '未知';
    }
  }

  Color _getStatusColor(int? status) {
    switch (status) {
      case 1: return Colors.orange;
      case 2: return Colors.blue;
      case 3: return Colors.purple;
      case 4: return Colors.green;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildMapContent(),
          _buildTopBar(),
          _buildFloatingButtons(),
          if (_showBottomSheet && !_loading && _errorMsg == null)
            _buildBottomInfoPanel(),
        ],
      ),
    );
  }

  Widget _buildMapContent() {
    if (_loading && !_dataLoaded) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.map_outlined, size: 56, color: Colors.blue.shade200),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.blue.shade400),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('正在加载路线...', style: TextStyle(fontSize: 15, color: Colors.grey[600], fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Text('${widget.startAddress ?? ''} → ${widget.endAddress ?? ''}', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
          ],
        ),
      );
    }
    if (_errorMsg != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(_errorMsg!, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadRouteData,
              icon: const Icon(Icons.refresh),
              label: const Text('重新加载'),
            ),
          ],
        ),
      );
    }

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _initialCenter ?? ll.LatLng(35.8617, 104.1954),
        initialZoom: _initialZoom,
        minZoom: 3,
        maxZoom: 18,
        interactionOptions: InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate:
          'https://webrd0{s}.is.autonavi.com/appmaptile?lang=zh_cn&size=1&scale=1&style=8&x={x}&y={y}&z={z}',
          subdomains: const ['1', '2', '3', '4'],
          userAgentPackageName: 'com.logistics.mobile',
          maxZoom: 18,
          retinaMode: false,
          tileSize: 256,
        ),
        PolylineLayer(polylines: _buildPolylines()),
        MarkerLayer(markers: _buildMarkers()),
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              '高德地图',
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          children: [
            Material(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.orderNo ?? '运输地图',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_orderData != null)
                      Text(
                        '${widget.startAddress ?? ''} → ${widget.endAddress ?? ''}',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ),
            Material(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _loadRouteData,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.refresh, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingButtons() {
    if (_loading || _errorMsg != null || _waypoints.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned(
      right: 16,
      bottom: _showBottomSheet ? 280 : 100,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'zoom_in',
            onPressed: () {
              final zoom = _mapController.camera.zoom;
              _mapController.move(_mapController.camera.center, zoom + 1);
            },
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            child: const Icon(Icons.add, size: 20),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'zoom_out',
            onPressed: () {
              final zoom = _mapController.camera.zoom;
              _mapController.move(_mapController.camera.center, zoom - 1);
            },
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            child: const Icon(Icons.remove, size: 20),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'center',
            onPressed: _centerOnCurrent,
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            child: const Icon(Icons.my_location, size: 18),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'fit',
            onPressed: _fitBounds,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            child: const Icon(Icons.fit_screen, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInfoPanel() {
    if (_orderData == null) return const SizedBox.shrink();

    final progressPercent =
    _totalNodes > 0 ? (_completedCount / _totalNodes * 100) : 0.0;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: GestureDetector(
        onVerticalDragUpdate: (details) {
          if (details.primaryDelta != null && details.primaryDelta! < -10) {
            setState(() => _showBottomSheet = false);
          }
        },
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.48,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 15,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.route, color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '运输路线 · $_completedCount/$_totalNodes 节点',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(_orderData!['status'])
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getStatusText(_orderData!['status']),
                        style: TextStyle(
                          fontSize: 12,
                          color: _getStatusColor(_orderData!['status']),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progressPercent / 100,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progressPercent >= 100
                          ? Colors.green
                          : Colors.blue,
                    ),
                    minHeight: 6,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${progressPercent.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SizedBox(
                  height: math.min(
                    _waypoints.length * 56.0,
                    MediaQuery.of(context).size.height * 0.32,
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: _waypoints.length,
                    itemBuilder: (context, index) {
                      return _buildWaypointItem(index);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaypointItem(int index) {
    final wp = _waypoints[index];
    final isCompleted = wp['status'] == 1;
    final isCurrent = index == _currentIndex;
    final isLast = index == _waypoints.length - 1;
    final nodeType = wp['nodeType'] as String?;
    final markerColor = _getMarkerColor(index, nodeType);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: isCurrent ? 28 : 24,
                  height: isCurrent ? 28 : 24,
                  decoration: BoxDecoration(
                    color: markerColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getMarkerIcon(index, nodeType),
                    color: Colors.white,
                    size: isCurrent ? 14 : 12,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: isCompleted ? Colors.green : Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => _showWaypointDetail(index),
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? Colors.blue.withValues(alpha: 0.06)
                      : (isCompleted
                      ? Colors.green.withValues(alpha: 0.04)
                      : Colors.grey.shade50),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCurrent
                        ? Colors.blue.withValues(alpha: 0.2)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wp['nodeName'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isCurrent
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isCurrent
                                  ? Colors.blue
                                  : (isCompleted
                                  ? Colors.grey[700]
                                  : Colors.grey[500]),
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (wp['location'] != null)
                            Text(
                              wp['location'],
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(wp['status']),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
