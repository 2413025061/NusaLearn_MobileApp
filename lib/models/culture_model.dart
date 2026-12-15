import 'dart:convert';

class CultureDetail {
  final String title;
  final String content;

  const CultureDetail({
    required this.title,
    required this.content,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'content': content,
      };

  factory CultureDetail.fromJson(Map<String, dynamic> json) {
    return CultureDetail(
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
    );
  }
}

class CultureItem {
  final String id;
  final String title;
  final String img;
  final String region; // 'Sumatera', 'Jawa', 'Kalimantan', 'Sulawesi', 'Bali & Nusa Tenggara', 'Maluku & Papua'
  final String desc;
  final List<CultureDetail> details;

  const CultureItem({
    required this.id,
    required this.title,
    required this.img,
    required this.region,
    required this.desc,
    required this.details,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'img': img,
        'region': region,
        'desc': desc,
        'details_json': jsonEncode(details.map((d) => d.toJson()).toList()),
      };

  factory CultureItem.fromMap(Map<String, dynamic> map) {
    final rawDetails = jsonDecode(map['details_json'] as String? ?? '[]') as List<dynamic>;
    return CultureItem(
      id: map['id'] as String,
      title: map['title'] as String,
      img: map['img'] as String,
      region: map['region'] as String,
      desc: map['desc'] as String,
      details: rawDetails
          .map((e) => CultureDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  String get traditionalDance {
    final dance = details.firstWhere(
      (d) => d.title.toLowerCase().contains('tari'),
      orElse: () => const CultureDetail(title: '', content: '-'),
    );
    return dance.content;
  }

  String get traditionalHouse {
    final house = details.firstWhere(
      (d) => d.title.toLowerCase().contains('rumah'),
      orElse: () => const CultureDetail(title: '', content: '-'),
    );
    return house.content;
  }

  String get traditionalLanguage {
    final lang = details.firstWhere(
      (d) => d.title.toLowerCase().contains('bahasa'),
      orElse: () => const CultureDetail(title: '', content: '-'),
    );
    return lang.content;
  }
}
