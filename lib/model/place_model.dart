import 'package:tripso/model/ticket_prices.dart';
import 'package:tripso/shared/services/catalog_cleanup.dart';
import 'package:tripso/shared/services/image_rights.dart';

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
  // Provenance (optional, backward compatible): documented source/license
  // for image & facts, and when they were last verified. Null = unknown,
  // never displayed as verified.
  // Verified coordinates (optional). Only meaningful together with
  // [verifiedAt]; Near Me / City Map ignore places without both.
  double? latitude;
  double? longitude;
  String? source;
  String? license;
  String? imageAuthor;
  DateTime? verifiedAt;
  // Official ticket categories with provenance (optional). Null = not
  // verified; the curated TicketCatalog may still match by name.
  TicketPriceCategories? ticketPrices;
  String? nameAr;
  String? historyAr;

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
    this.latitude,
    this.longitude,
    this.source,
    this.license,
    this.imageAuthor,
    this.verifiedAt,
    this.ticketPrices,
    this.nameAr,
    this.historyAr,
  });

  PlaceModel.fromFireStore(Map data, {String? documentId})
    : name = CatalogCleanup.cleanName(data['name'] as String? ?? ''),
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
      rate = data['rate']?.toString() ?? '',
      latitude = _coordinate(data['latitude'], -90, 90),
      longitude = _coordinate(data['longitude'], -180, 180),
      source = data['source'] is String ? data['source'] as String : null,
      license = data['license'] is String ? data['license'] as String : null,
      imageAuthor = data['imageAuthor'] is String
          ? data['imageAuthor'] as String
          : null,
      verifiedAt = data['verifiedAt'] is String
          ? DateTime.tryParse(data['verifiedAt'] as String)
          : null,
      ticketPrices = TicketPriceCategories.fromMap(data['ticketPrices']),
      nameAr = data['nameAr'] is String ? data['nameAr'] as String : null,
      historyAr = data['historyAr'] is String
          ? data['historyAr'] as String
          : null;

  /// Parses a stored coordinate (number or numeric string); anything
  /// unparseable or out of range becomes null — never a guessed point.
  static double? _coordinate(Object? value, double min, double max) {
    final parsed = value is num
        ? value.toDouble()
        : value is String
        ? double.tryParse(value.trim())
        : null;
    if (parsed == null || parsed < min || parsed > max) return null;
    return parsed;
  }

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
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (source != null) 'source': source,
      if (license != null) 'license': license,
      if (imageAuthor != null) 'imageAuthor': imageAuthor,
      if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
      if (ticketPrices != null) 'ticketPrices': ticketPrices!.toMap(),
      if (nameAr != null) 'nameAr': nameAr,
      if (historyAr != null) 'historyAr': historyAr,
    };
  }
}
