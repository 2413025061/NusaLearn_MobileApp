class HeroItem {
  final String id;
  final String title;
  final String img;
  final String region; // 'Sumatera', 'Jawa', 'Kalimantan', 'Sulawesi', 'Bali & Nusa Tenggara', 'Maluku & Papua'
  final String info; // e.g. "Asal: Kalimantan Timur | Wafat: Wajo, Sulsel"
  final String desc; // Peran perjuangan
  final String fakta; // Fakta menarik

  const HeroItem({
    required this.id,
    required this.title,
    required this.img,
    required this.region,
    required this.info,
    required this.desc,
    required this.fakta,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'img': img,
        'region': region,
        'info': info,
        'desc': desc,
        'fakta': fakta,
      };

  factory HeroItem.fromMap(Map<String, dynamic> map) {
    return HeroItem(
      id: map['id'] as String,
      title: map['title'] as String,
      img: map['img'] as String,
      region: map['region'] as String,
      info: map['info'] as String,
      desc: map['desc'] as String,
      fakta: map['fakta'] as String,
    );
  }
}
