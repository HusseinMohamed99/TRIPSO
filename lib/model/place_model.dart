class PlaceModel {
  String category;
  String name;
  String image;
  String history;
  String location;
  List<String> timeOfDay;
  String tickets;
  String pId;
  String address;
  String rate;
  bool isPopular;

  PlaceModel({
    this.category = '',
    required this.name,
    required this.history,
    required this.timeOfDay,
    required this.image,
    required this.location,
    required this.tickets,
    required this.pId,
    required this.isPopular,
    required this.address,
    required this.rate,
  });

  PlaceModel.fromFireStore(Map data, {String? documentId})
    : name = data['name'] as String? ?? '',
      image = data['image'] as String? ?? '',
      history = data['history'] as String? ?? '',
      location = data['location'] as String? ?? '',
      category = data['category'] is String ? data['category'] as String : '',
      timeOfDay = data['timeOfDay'] is List
          ? (data['timeOfDay'] as List)
                .map((value) => value is String ? value : '')
                .toList()
          : <String>[],
      tickets = data['tickets']?.toString() ?? '',
      pId = (data['pId'] is String && (data['pId'] as String).trim().isNotEmpty)
          ? data['pId'] as String
          : documentId ?? '',
      isPopular = data['isPopular'] is bool ? data['isPopular'] as bool : false,
      address = data['address'] is String ? data['address'] as String : '',
      rate = data['rate']?.toString() ?? '';

  Map<String, dynamic> toFireStore() {
    return {
      if (category.trim().isNotEmpty) 'category': category,
      'name': name,
      'image': image,
      'history': history,
      'location': location,
      'tickets': tickets,
      'timeOfDay': timeOfDay,
      'pId': pId,
      'isPopular': isPopular,
      'address': address,
      'rate': rate,
    };
  }
}
