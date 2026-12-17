class LiveViewer {
  LiveViewer.fromJson(Map<String, dynamic> json)
    : userId = json['userId'] as String,
      name = (json['name'] as String).trim(),
      avatarUrl = json['avatarUrl'] as String?,
      joinedAt = DateTime.fromMillisecondsSinceEpoch(json['joinedAt'] as int);

  final String userId;
  final String name;
  final String? avatarUrl;
  final DateTime joinedAt;
}

class LiveViewerList {
  LiveViewerList.fromJson(Map<String, dynamic> json)
    : viewers = (json['viewers'] as List)
          .map(
            (item) =>
                LiveViewer.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      guests = json['guests'] as int,
      total = json['total'] as int;

  final List<LiveViewer> viewers;
  final int guests;
  final int total;
}
