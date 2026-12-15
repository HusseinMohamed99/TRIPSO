import 'package:tripso/shared/services/catalog_cleanup.dart';
import 'package:tripso/shared/services/image_rights.dart';

class CityModel {
  String cId;
  String image;
  String name;
  String history;
  String country;
  bool isPopular;
  String? source;
  String? license;
  String? imageAuthor;
  DateTime? verifiedAt;
  String? nameAr;
  String? historyAr;

  CityModel({
    required this.name,
    required this.cId,
    required this.image,
    required this.history,
    required this.country,
    required this.isPopular,
    this.source,
    this.license,
    this.imageAuthor,
    this.verifiedAt,
    this.nameAr,
    this.historyAr,
  });

  CityModel.fromFireStore(Map<String, dynamic> data, {String? documentId})
    : this(
        name: CatalogCleanup.cleanName(data['name'] as String? ?? ''),
        image: ImageRights.catalogImage(
          data['image'] as String? ?? '',
          city: data['name'] as String? ?? '',
          place: data['name'] as String? ?? '',
        ),
        cId:
            (data['cId'] is String && (data['cId'] as String).trim().isNotEmpty)
            ? data['cId'] as String
            : documentId ?? '',
        history: data['history'] is String ? data['history'] as String : '',
        country: CatalogCleanup.displayCountry(
          data['name'] as String? ?? '',
          data['country'] is String ? data['country'] as String : '',
        ),
        isPopular: data['isPopular'] is bool
            ? data['isPopular'] as bool
            : false,
        source: data['source'] is String ? data['source'] as String : null,
        license: data['license'] is String ? data['license'] as String : null,
        imageAuthor: data['imageAuthor'] is String
            ? data['imageAuthor'] as String
            : null,
        verifiedAt: data['verifiedAt'] is String
            ? DateTime.tryParse(data['verifiedAt'] as String)
            : null,
        nameAr: data['nameAr'] is String ? data['nameAr'] as String : null,
        historyAr: data['historyAr'] is String
            ? data['historyAr'] as String
            : null,
      );

  Map<String, dynamic> toFireStore() {
    return {
      'name': name,
      'image': image,
      'cId': cId,
      'history': history,
      'country': country,
      'isPopular': isPopular,
      if (source != null) 'source': source,
      if (license != null) 'license': license,
      if (imageAuthor != null) 'imageAuthor': imageAuthor,
      if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
      if (nameAr != null) 'nameAr': nameAr,
      if (historyAr != null) 'historyAr': historyAr,
    };
  }
}
