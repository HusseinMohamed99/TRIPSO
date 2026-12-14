import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// App language: device language by default, Profile toggle persisted.
/// Content data (city/place names, history) stays as stored; UI strings
/// translate via [tr]. Arabic gives full RTL through MaterialApp locale.
ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('en'));
const String _localeKey = 'tripso_locale';
const List<Locale> supportedLocales = [Locale('en'), Locale('ar')];

Future<void> loadAppLocale() async {
  final stored = CacheHelper.getData(key: _localeKey) as String?;
  if (stored == 'ar' || stored == 'en') {
    appLocale.value = Locale(stored!);
    return;
  }
  final device = ui.PlatformDispatcher.instance.locale.languageCode;
  appLocale.value = Locale(device == 'ar' ? 'ar' : 'en');
}

Future<void> saveAppLocale(Locale locale) async {
  await CacheHelper.saveData(key: _localeKey, value: locale.languageCode);
  appLocale.value = locale;
}

const Map<String, Map<String, String>> _strings = {
  'en': {
    'explore': 'Explore',
    'plan': 'Plan',
    'wishlist': 'Wishlist',
    'profile': 'Profile',
    'dark_mode': 'Dark mode',
    'notifications': 'Notifications',
    'language': 'Language',
    'edit_profile': 'Edit profile',
    'change_password': 'Change password',
    'delete_account': 'Delete account',
    'privacy_policy': 'Privacy policy',
    'log_out': 'Log out',
    'cities_explored': 'Cities explored',
    'yes': 'Yes',
    'cancel': 'Cancel',
    'loading': 'Loading',
    'forgot_password': 'Forgot Password ?',
    'sign_in': 'Sign in',
    'sign_up': 'Sign up',
    'search': 'Search',
    'surprise_me': 'Surprise me',
    'trip_mode': 'Trip Mode',
    'start_my_trip': 'Start my trip',
    'near_me': 'Near me',
    'weekend': 'Weekend Explorer',
    'city_map': 'City map',
    'offline_pack': 'Offline pack',
    'offline_packs': 'Offline packs',
    'download_pack': 'Download pack',
    'update_pack': 'Update pack',
    'delete_pack': 'Delete pack',
    'data_saver': 'Data saver',
    'admission': 'Admission',
    'ticket_egyptian': 'Egyptian',
    'ticket_egyptian_student': 'Egyptian student',
    'ticket_foreigner': 'Foreigner',
    'ticket_foreigner_student': 'Foreigner student',
    'ticket_unavailable':
        'Official ticket prices unavailable for this place yet.',
    'ticket_check_official':
        'Prices can change — check the official source before you go.',
    'trip_tools': 'Packing & expenses',
    'living_passport': 'Living Passport',
    'share_recap': 'Share recap card',
    'city_stamps': 'City stamps',
    'place_stamps': 'Place stamps',
    'country_completion': 'Country completion',
    'city_completion': 'City completion',
    'travel_journal': 'Travel journal',
    'story_trails': 'Story trails',
    'landmark_lens': 'Landmark Lens',
    'packing_list': 'Packing list',
    'expenses': 'Expenses',
    'best_plans': 'Best plans',
    'my_plans': 'My plans',
    'keepsakes': 'Keepsakes',
    'notifications_soon': 'Notifications coming soon',
    'confirm_logout': 'Are you sure logOut?',
    'confirm_delete':
        'This permanently deletes your account, wishlist and plans. Enter your password to confirm.',
    'password': 'Password',
    'maintenance_title': 'TRIPSO is under maintenance',
    'maintenance_body':
        'We are improving your travel experience. Please close the app and try again in a little while.',
  },
  'ar': {
    'explore': 'استكشف',
    'plan': 'خطتي',
    'wishlist': 'المفضلة',
    'profile': 'حسابي',
    'dark_mode': 'الوضع الليلي',
    'notifications': 'الإشعارات',
    'language': 'اللغة',
    'edit_profile': 'تعديل الحساب',
    'change_password': 'تغيير كلمة السر',
    'delete_account': 'حذف الحساب',
    'privacy_policy': 'سياسة الخصوصية',
    'log_out': 'تسجيل الخروج',
    'cities_explored': 'مدينة للاستكشاف',
    'yes': 'نعم',
    'cancel': 'إلغاء',
    'loading': 'جار التحميل',
    'forgot_password': 'نسيت كلمة السر؟',
    'sign_in': 'تسجيل الدخول',
    'sign_up': 'حساب جديد',
    'search': 'بحث',
    'surprise_me': 'فاجئني',
    'trip_mode': 'وضع الرحلة',
    'start_my_trip': 'ابدأ رحلتي',
    'near_me': 'قريب مني',
    'weekend': 'مستكشف الويك إند',
    'city_map': 'خريطة المدينة',
    'offline_pack': 'حزمة دون اتصال',
    'offline_packs': 'الحزم دون اتصال',
    'download_pack': 'تنزيل الحزمة',
    'update_pack': 'تحديث الحزمة',
    'delete_pack': 'حذف الحزمة',
    'data_saver': 'توفير البيانات',
    'admission': 'التذاكر',
    'ticket_egyptian': 'مصري',
    'ticket_egyptian_student': 'طالب مصري',
    'ticket_foreigner': 'أجنبي',
    'ticket_foreigner_student': 'طالب أجنبي',
    'ticket_unavailable': 'أسعار التذاكر الرسمية غير متاحة لهذا المكان بعد.',
    'ticket_check_official':
        'الأسعار قد تتغير — راجع المصدر الرسمي قبل الذهاب.',
    'trip_tools': 'التجهيز والمصاريف',
    'living_passport': 'جواز سفري الحي',
    'share_recap': 'شارك بطاقة الملخص',
    'city_stamps': 'أختام المدن',
    'place_stamps': 'أختام الأماكن',
    'country_completion': 'اكتمال الدول',
    'city_completion': 'اكتمال المدن',
    'travel_journal': 'مذكرات السفر',
    'story_trails': 'مسارات الحكاية',
    'landmark_lens': 'عدسة المعالم',
    'packing_list': 'قائمة التجهيز',
    'expenses': 'المصاريف',
    'best_plans': 'خطط جاهزة',
    'my_plans': 'خططي',
    'keepsakes': 'أماكني المحفوظة',
    'notifications_soon': 'الإشعارات قريبًا',
    'confirm_logout': 'متأكد إنك عاوز تسجل خروج؟',
    'confirm_delete':
        'ده هيحذف حسابك والمفضلة والخطط نهائيًا. دخّل كلمة السر للتأكيد.',
    'password': 'كلمة السر',
    'maintenance_title': 'التطبيق تحت الصيانة',
    'maintenance_body': 'بنحسّن تجربة سفرك. اقفل التطبيق وحاول بعد شوية.',
  },
};

extension AppStrings on BuildContext {
  String tr(String key) {
    final lang =
        Localizations.maybeLocaleOf(this)?.languageCode ??
        appLocale.value.languageCode;
    return _strings[lang]?[key] ?? _strings['en']?[key] ?? key;
  }
}
