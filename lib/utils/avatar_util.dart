import 'package:flutter/material.dart';

const List<Map<String, String>> _allAvatars = [
  {'url': 'https://api.dicebear.com/7.x/initials/png?seed=Admin&backgroundColor=1e40af&text=A', 'name': '管理员默认'},
  {'url': 'https://api.dicebear.com/7.x/initials/png?seed=Owner&backgroundColor=c2410c&text=O', 'name': '货主默认'},
  {'url': 'https://api.dicebear.com/7.x/initials/png?seed=Driver&backgroundColor=15803d&text=D', 'name': '司机默认'},
  {'url': 'https://api.dicebear.com/7.x/adventurer-neutral/png?seed=Felix', 'name': '阳光男孩'},
  {'url': 'https://api.dicebear.com/7.x/adventurer-neutral/png?seed=Lily', 'name': '甜美女孩'},
  {'url': 'https://api.dicebear.com/7.x/adventurer-neutral/png?seed=Leo', 'name': '成熟男士'},
  {'url': 'https://api.dicebear.com/7.x/adventurer-neutral/png?seed=Mia', 'name': '可爱女生'},
  {'url': 'https://api.dicebear.com/7.x/notionists-neutral/png?seed=Aaron', 'name': '职场男生'},
  {'url': 'https://api.dicebear.com/7.x/notionists-neutral/png?seed=Emma', 'name': '职场女生'},
  {'url': 'https://api.dicebear.com/7.x/bottts-neutral/png?seed=Max', 'name': '机器人Max'},
  {'url': 'https://api.dicebear.com/7.x/bottts-neutral/png?seed=Coco', 'name': '机器人Coco'},
  {'url': 'https://api.dicebear.com/7.x/fun-emoji/png?seed=Happy', 'name': '开心表情'},
  {'url': 'https://api.dicebear.com/7.x/fun-emoji/png?seed=Love', 'name': '爱心表情'},
  {'url': 'https://api.dicebear.com/7.x/fun-emoji/png?seed=Cool', 'name': '酷炫表情'},
  {'url': 'https://api.dicebear.com/7.x/fun-emoji/png?seed=Sleep', 'name': '困困表情'},
  {'url': 'https://api.dicebear.com/7.x/pixel-art/png?seed=Retro', 'name': '像素男孩'},
  {'url': 'https://api.dicebear.com/7.x/pixel-art/png?seed=Nova', 'name': '像素女孩'},
  {'url': 'https://api.dicebear.com/7.x/thumbs/png?seed=Lucas', 'name': '卡通男孩'},
  {'url': 'https://api.dicebear.com/7.x/thumbs/png?seed=Chloe', 'name': '卡通女孩'},
  {'url': 'https://api.dicebear.com/7.x/thumbs/png?seed=Milo', 'name': '卡通萌娃'},
  {'url': 'https://api.dicebear.com/7.x/lorelei-neutral/png?seed=Oliver', 'name': '精灵男孩'},
  {'url': 'https://api.dicebear.com/7.x/lorelei-neutral/png?seed=Isla', 'name': '精灵女孩'},
];

List<Map<String, String>> get avatarOptions => _allAvatars;

String getAvatarUrl(int globalIndex) {
  if (globalIndex < 0 || globalIndex >= _allAvatars.length) globalIndex = 0;
  return _allAvatars[globalIndex]['url']!;
}

int getDefaultAvatarIndex(String? role) {
  switch (role) {
    case 'ADMIN':
      return 0;
    case 'OWNER':
      return 1;
    case 'CARRIER':
      return 2;
    default:
      return 3;
  }
}

List<int> _getVisibleIndices(String? role) {
  final commonStart = 3;
  switch (role) {
    case 'ADMIN':
      return [0, ...List.generate(_allAvatars.length - commonStart, (i) => commonStart + i)];
    case 'OWNER':
      return [1, ...List.generate(_allAvatars.length - commonStart, (i) => commonStart + i)];
    case 'CARRIER':
      return [2, ...List.generate(_allAvatars.length - commonStart, (i) => commonStart + i)];
    default:
      return List.generate(_allAvatars.length, (i) => i);
  }
}

List<Map<String, String>> getDisplayAvatars(String? role) {
  final indices = _getVisibleIndices(role);
  return indices.map((i) => _allAvatars[i]).toList();
}

int localToGlobalIndex(int localIndex, String? role) {
  return _getVisibleIndices(role)[localIndex];
}

int globalToLocalIndex(int globalIndex, String? role) {
  final indices = _getVisibleIndices(role);
  final idx = indices.indexOf(globalIndex);
  return idx >= 0 ? idx : 0;
}

Widget buildAvatarWidget(double radius, int globalIndex, {VoidCallback? onTap, String? fallbackText}) {
  final displayText = (fallbackText != null && fallbackText.isNotEmpty)
      ? fallbackText.substring(fallbackText.length - 1)
      : null;
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _getDefaultColor(globalIndex).withValues(alpha: 0.08),
        boxShadow: [
          BoxShadow(color: Colors.grey.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 3))
        ],
        border: Border.all(color: _getDefaultColor(globalIndex).withValues(alpha: 0.3), width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (displayText != null)
            Text(displayText, style: TextStyle(fontSize: radius * 0.6, fontWeight: FontWeight.bold, color: _getDefaultColor(globalIndex))),
          ClipOval(
            child: Image.network(
              getAvatarUrl(globalIndex),
              fit: BoxFit.cover,
              headers: const {'Cache-Control': 'max-age=86400'},
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox.shrink();
              },
              errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    ),
  );
}

Color _getDefaultColor(int index) {
  final colors = [
    const Color(0xFF1E40AF),
    const Color(0xFFC2410C),
    const Color(0xFF15803D),
    Colors.orange.shade300,
    Colors.pink.shade200,
    Colors.blue.shade300,
    Colors.purple.shade200,
    Colors.indigo.shade300,
    Colors.cyan.shade200,
    Colors.teal.shade300,
    Colors.green.shade300,
    Colors.amber.shade300,
    Colors.deepPurple.shade200,
    Colors.pink.shade300,
    Colors.lime.shade300,
    Colors.red.shade200,
    Colors.blueGrey.shade300,
    Colors.pink.shade300,
    Colors.green.shade200,
    Colors.orange.shade200,
    Colors.brown.shade300,
    Colors.pink.shade300,
  ];
  return colors[index % colors.length];
}
