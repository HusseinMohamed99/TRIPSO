import 'package:tripso/shared/services/image_rights.dart';

class PlanModel {
  // Read-only presentation state; never included in Firestore writes.
  String? unavailableReason;
  String uId;
  String planCityID;
  String planName;
  String planImage;
  String planHistory;
  String planLocation;
  List<String> planTimeOfDay;
  String planTickets;
  String planId;
  String planAddress;
  String planRate;
  bool planIsPopular;
  bool planAdded;
  int indexOfDays;
  DateTime dateTime;

  PlanModel({
    this.unavailableReason,
    required this.uId,
    required this.planCityID,
    required this.planName,
    required this.planHistory,
    required this.planTimeOfDay,
    required this.planImage,
    required this.planLocation,
    required this.planTickets,
    required this.planId,
    required this.planIsPopular,
    required this.planAddress,
    required this.planRate,
    required this.indexOfDays,
    required this.dateTime,
    this.planAdded = true,
  });

  PlanModel.fromFireStore(Map<String, dynamic> data)
    : this(
        uId: (data['uId'] as String?) ?? '',
        planCityID: (data['planCityID'] as String?) ?? '',
        planName: (data['planName'] as String?) ?? '',
        planImage: ImageRights.catalogImage(
          (data['planImage'] as String?) ?? '',
          city: (data['planCityID'] as String?) ?? '',
          place: (data['planName'] as String?) ?? '',
        ),
        planHistory: (data['planHistory'] as String?) ?? '',
        planLocation: (data['planLocation'] as String?) ?? '',
        planTimeOfDay: (data['planTimeOfDay'] is List
            ? (data['planTimeOfDay'] as List).whereType<String>().toList()
            : <String>[]),
        planTickets: (data['planTickets'] as String?) ?? '',
        planId: (data['planId'] as String?) ?? '',
        planIsPopular: (data['planIsPopular'] as bool?) ?? false,
        planAddress: (data['planAddress'] as String?) ?? '',
        planRate: (data['planRate'] as String?) ?? '',
        planAdded: (data['planAdded'] as bool?) ?? true,
        indexOfDays: data['indexOfDays'],
        dateTime: DateTime.fromMillisecondsSinceEpoch(data['dateTime']),
      );

  Map<String, dynamic> toFireStore() {
    return {
      'uId': uId,
      'planCityID': planCityID,
      'planName': planName,
      'planImage': planImage,
      'planHistory': planHistory,
      'planLocation': planLocation,
      'planTickets': planTickets,
      'planTimeOfDay': planTimeOfDay,
      'planId': planId,
      'planIsPopular': planIsPopular,
      'planAddress': planAddress,
      'planRate': planRate,
      'planAdded': planAdded,
      'indexOfDays': indexOfDays,
      'dateTime': dateTime.millisecondsSinceEpoch,
    };
  }
}
