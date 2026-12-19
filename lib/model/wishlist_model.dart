import 'package:tripso/shared/services/image_rights.dart';

class WishListModel {
  // Read-only presentation state; never included in Firestore writes.
  String? unavailableReason;
  String uId;
  String wishListCityID;
  String wishListCityName;
  String wishListCityNameAr;
  String wishListName;
  String wishListImage;
  String wishListHistory;
  String wishListLocation;
  List<String> wishListTimeOfDay;
  String wishListTickets;
  String wishListId;
  String wishListAddress;
  String wishListRate;
  bool wishListIsPopular;
  bool isWishList;

  WishListModel({
    this.unavailableReason,
    required this.uId,
    required this.wishListCityID,
    this.wishListCityName = '',
    this.wishListCityNameAr = '',
    required this.wishListName,
    required this.wishListHistory,
    required this.wishListTimeOfDay,
    required this.wishListImage,
    required this.wishListLocation,
    required this.wishListTickets,
    required this.wishListId,
    required this.wishListIsPopular,
    required this.wishListAddress,
    required this.wishListRate,
    this.isWishList = true,
  });

  WishListModel.fromFireStore(Map data)
    : this(
        uId: (data['uId'] as String?) ?? '',
        wishListCityID: (data['wishListCityID'] as String?) ?? '',
        wishListCityName: (data['wishListCityName'] as String?) ?? '',
        wishListCityNameAr: (data['wishListCityNameAr'] as String?) ?? '',
        wishListName: (data['wishListName'] as String?) ?? '',
        wishListImage: ImageRights.catalogImage(
          (data['wishListImage'] as String?) ?? '',
          city: (data['wishListCityID'] as String?) ?? '',
          place: (data['wishListName'] as String?) ?? '',
        ),
        wishListHistory: (data['wishListHistory'] as String?) ?? '',
        wishListLocation: (data['wishListLocation'] as String?) ?? '',
        wishListTimeOfDay: (data['wishListTimeOfDay'] is List
            ? (data['wishListTimeOfDay'] as List).whereType<String>().toList()
            : <String>[]),
        wishListTickets: (data['wishListTickets'] as String?) ?? '',
        wishListId: (data['wishListId'] as String?) ?? '',
        wishListIsPopular: (data['wishListIsPopular'] as bool?) ?? false,
        wishListAddress: (data['wishListAddress'] as String?) ?? '',
        wishListRate: (data['wishListRate'] as String?) ?? '',
        isWishList: (data['isWishList'] as bool?) ?? true,
      );

  Map<String, dynamic> toFireStore() {
    return {
      'uId': uId,
      'wishListCityID': wishListCityID,
      'wishListCityName': wishListCityName,
      'wishListCityNameAr': wishListCityNameAr,
      'wishListName': wishListName,
      'wishListImage': wishListImage,
      'wishListHistory': wishListHistory,
      'wishListLocation': wishListLocation,
      'wishListTickets': wishListTickets,
      'wishListTimeOfDay': wishListTimeOfDay,
      'wishListId': wishListId,
      'wishListIsPopular': wishListIsPopular,
      'wishListAddress': wishListAddress,
      'wishListRate': wishListRate,
      'isWishList': isWishList,
    };
  }
}
