import 'package:tripso/shared/services/image_rights.dart';

class BestPLanModel {
  String city;
  String country;

  // String image;
  String name;
  String pId;
  List<String>? days;

  BestPLanModel({
    required this.city,
    required this.country,
    // required this.image,
    required this.name,
    required this.pId,
    required this.days,
  });

  BestPLanModel.fromFireStore(Map<String, dynamic> data)
    : this(
        city: data['city'],
        country: data['country'],
        name: data['name'],
        // image: data['image'],
        pId: data['pId'],
        // days: List.from(
        //   data['days'],
        // ),
        days: data['days'] is Iterable ? List.from(data['days']) : null,
      );

  Map<String, dynamic> toFireStore() {
    return {
      'city': city,
      'country': country,
      'name': name,
      //'image': image,
      'pId': pId,
      'days': days,
    };
  }
}

class Best {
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

  Best({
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

  Best.fromFireStore(Map data, {String? documentId})
    : name = data['name'] as String? ?? '',
      image = ImageRights.catalogImage(data['image'] as String? ?? ''),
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
