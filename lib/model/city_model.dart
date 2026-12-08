class CityModel {
  String cId;
  String image;
  String name;
  String history;
  String country;
  bool isPopular;

  CityModel({
    required this.name,
    required this.cId,
    required this.image,
    required this.history,
    required this.country,
    required this.isPopular,
  });

  CityModel.fromFireStore(Map<String, dynamic> data, {String? documentId})
    : this(
        name: data['name'] as String? ?? '',
        image: data['image'] as String? ?? '',
        cId:
            (data['cId'] is String && (data['cId'] as String).trim().isNotEmpty)
            ? data['cId'] as String
            : documentId ?? '',
        history: data['history'] is String ? data['history'] as String : '',
        country: data['country'] is String ? data['country'] as String : '',
        isPopular: data['isPopular'] is bool
            ? data['isPopular'] as bool
            : false,
      );

  Map<String, dynamic> toFireStore() {
    return {
      'name': name,
      'image': image,
      'cId': cId,
      'history': history,
      'country': country,
      'isPopular': isPopular,
    };
  }
}
