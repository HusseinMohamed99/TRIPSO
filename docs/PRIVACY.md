# TRIPSO privacy — source text (ar/en)

Source for the public privacy page; update the live page from this
file when Stage 2 ships. Honest description of what the app sends.

## English

- **Account & plans:** your email, profile, saved places and plans are
  stored in Firebase (Firestore) under your account only. Guests keep
  data on the device until they create an account.
- **Backup:** optional backup goes to YOUR Google Drive app-data
  folder. We cannot read it.
- **Location:** used on the device only to order what's near you.
  Never saved, never sent.
- **Notifications:** trip reminders are local. Optional push
  notifications (updates/maintenance/occasions) use Firebase Cloud
  Messaging topics by language; no personal data is sent in them.
  Denying permission turns them off completely.
- **Analytics:** Firebase Analytics counts anonymous product events
  (app open, search result count bucket, city/place opened, save,
  plan created, share, backup result). No name, email, precise
  location, or search text is ever sent.
- **Performance:** Firebase Performance measures app startup and
  screen/network timings anonymously.
- **Crash reporting:** Firebase Crashlytics (and Sentry when enabled
  in the build) receive crash reports with screen name, language and
  app version — no personal data or user content.
- **Silent restore:** a restore credential created while signed in
  lets a new phone sign you back in automatically. It is cleared on
  sign-out and account deletion. No device identifiers like MAC
  address are used.
- **Delete:** deleting your account removes your Firestore data and
  revokes restore credentials.

## العربية

- **الحساب والخطط:** إيميلك وبياناتك وأماكنك المحفوظة وخططك محفوظة في
  Firebase تحت حسابك بس. الضيف بياناته على جهازه لحد ما يعمل حساب.
- **النسخة الاحتياطية:** اختيارية وبتروح لملف التطبيق في Google Drive
  بتاعك. إحنا ما نقدرش نقراها.
- **الموقع:** بيستخدم على الجهاز بس لترتيب القريب منك. مش بيتحفظ ومش
  بيتبعت لأي مكان.
- **الإشعارات:** تذكيرات الرحلة محلية. إشعارات التحديثات والصيانة
  والمناسبات اختيارية عبر Firebase Cloud Messaging حسب اللغة، من غير
  أي بيانات شخصية. رفض الإذن بيقفلها تمامًا.
- **التحليلات:** Firebase Analytics بيعد أحداث استخدام مجهولة (فتح
  التطبيق، عدد نتائج البحث في صورة فئة، فتح مدينة/مكان، حفظ، إنشاء
  خطة، مشاركة، نتيجة النسخ الاحتياطي). مفيش اسم أو إيميل أو موقع دقيق
  أو نص بحث بيتبعت أبدًا.
- **الأداء:** Firebase Performance بيقيس سرعة الفتح والشاشات والشبكة
  بشكل مجهول.
- **تقارير الأعطال:** Firebase Crashlytics (وSentry لو مفعل في النسخة)
  بيستقبلوا تقارير أعطال فيها اسم الشاشة واللغة ونسخة التطبيق — من غير
  بيانات شخصية أو محتوى مستخدم.
- **الاستعادة الصامتة:** مفتاح استعادة بيتعمل وانت داخل بيخلي موبايلك
  الجديد يدخلك تلقائيًا. بيتمسح عند الخروج وحذف الحساب. مفيش أي معرفات
  جهاز زي عنوان MAC بتستخدم.
- **الحذف:** حذف الحساب بيمسح بياناتك من Firestore وبيلغي مفاتيح
  الاستعادة.
