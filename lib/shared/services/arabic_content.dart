import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/arabic_content_generated.dart';

/// Arabic content for priority Egypt cities/places.
///
/// Summaries are short excerpts adapted from Arabic Wikipedia
/// (CC BY-SA) — every entry carries its article title and URL for
/// attribution, shown in the UI when the Arabic summary is displayed.
/// Places without a sourced Arabic summary fall back to the stored
/// history honestly; nothing is machine-invented.
class ArabicEntry {
  const ArabicEntry({
    required this.nameAr,
    this.summaryAr,
    required this.sourceTitle,
    required this.sourceUrl,
  });

  final String nameAr;
  final String? summaryAr;
  final String sourceTitle;
  final String sourceUrl;

  String get attribution =>
      'المصدر: ويكيبيديا العربية — $sourceTitle (CC BY-SA)';
}

class ArabicContent {
  ArabicContent._();

  static const Map<String, ArabicEntry> _entries = {
    // Egypt expansion cities.
    'sharm el sheikh': ArabicEntry(
      nameAr: 'شرم الشيخ',
      summaryAr:
          'مدينة سياحية مصرية تقع عند ملتقى خليجي العقبة والسويس على ساحل البحر الأحمر، وتعد أكبر مدن محافظة جنوب سيناء. تشتهر بأنها أحد مراكز الغوص العالمية، ومن أهم مناطقها خليج نعمة ومحمية رأس محمد جنوبها ومحمية نبق بينها وبين دهب.',
      sourceTitle: 'شرم الشيخ',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%B4%D8%B1%D9%85_%D8%A7%D9%84%D8%B4%D9%8A%D8%AE',
    ),
    'dahab': ArabicEntry(
      nameAr: 'دهب',
      summaryAr:
          'مدينة مصرية سياحية تتبع محافظة جنوب سيناء وتقع على خليج العقبة، وتبعد حوالي 100 كم عن مدينة شرم الشيخ و87 كم عن مدينة نويبع، وسُمّيت بهذا الاسم تيمناً بلون رمالها الذهبي.',
      sourceTitle: 'دهب',
      sourceUrl: 'https://ar.wikipedia.org/wiki/%D8%AF%D9%87%D8%A8',
    ),
    'marsa alam': ArabicEntry(
      nameAr: 'مرسى علم',
      summaryAr:
          'مدينة سياحية مصرية تتبع محافظة البحر الأحمر، بدأت تنميتها عام 1995، وتقع على بعد 274 كم جنوب الغردقة. تعتبر مركزاً عالمياً للصيد والغوص والرحلات البحرية، ومن أجمل مناطق الغطس في مصر والعالم.',
      sourceTitle: 'مرسى علم',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%85%D8%B1%D8%B3%D9%89_%D8%B9%D9%84%D9%85',
    ),
    'fayoum': ArabicEntry(
      nameAr: 'الفيوم',
      summaryAr:
          'مدينة مصرية عاصمة محافظة الفيوم، تقع في منخفض الفيوم على بعد 100 كيلومتر جنوب غرب القاهرة. تشتهر ببحيرة قارون ومحميتي وادي الريان ووادي الحيتان والسواقي.',
      sourceTitle: 'الفيوم',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D9%81%D9%8A%D9%88%D9%85',
    ),
    'el gouna': ArabicEntry(
      nameAr: 'الجونة',
      summaryAr:
          'منتجع سياحي يقع بمدينة الغردقة على ساحل البحر الأحمر. تعود نشأة المنتجع إلى عام 1990 حين طورته شركة أوراسكوم للفنادق والتنمية على مجموعة من الجزر كأحد مشروعاتها السياحية. تبعد الجونة عن مطار الغردقة الدولي 22 كم إلى الشمال.',
      sourceTitle: 'الجونة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D8%AC%D9%88%D9%86%D8%A9',
    ),
    // El Gouna places: Arabic names only — no sourced Arabic summary
    // verified, so summaryAr stays null and UI falls back honestly.
    'abu tig marina': ArabicEntry(
      nameAr: 'مارينا أبو تيج',
      sourceTitle: 'الجونة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D8%AC%D9%88%D9%86%D8%A9',
    ),
    'zeytouna beach': ArabicEntry(
      nameAr: 'شاطئ الزيتونة',
      sourceTitle: 'الجونة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D8%AC%D9%88%D9%86%D8%A9',
    ),
    // Egypt expansion places.
    'al-sahaba mosque': ArabicEntry(
      nameAr: 'مسجد الصحابة',
      summaryAr:
          'أحد مساجد مدينة شرم الشيخ، أُنشئ بمنطقة السوق التجاري القديم وافتُتح في 24 مارس 2017. مقام على مساحة 3 آلاف متر، ويشتمل على مئذنتين ارتفاع كل منهما 76 متراً، وهو ثاني أكبر مساجد شرم الشيخ بعد مسجد المصطفى.',
      sourceTitle: 'مسجد الصحابة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%85%D8%B3%D8%AC%D8%AF_%D8%A7%D9%84%D8%B5%D8%AD%D8%A7%D8%A8%D8%A9',
    ),
    'nabq reserve': ArabicEntry(
      nameAr: 'محمية نبق',
      summaryAr:
          'تقع محمية نبق على مساحة 600 كم² في المنطقة ما بين شرم الشيخ ودهب ووادي أم عدوي في جنوب سيناء، وتبعد نحو 35 كم عن شرم الشيخ، وأُعلنت محمية طبيعية عام 1992.',
      sourceTitle: 'شرم الشيخ',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%B4%D8%B1%D9%85_%D8%A7%D9%84%D8%B4%D9%8A%D8%AE',
    ),
    'ras muhammad national park': ArabicEntry(
      nameAr: 'محمية رأس محمد',
      summaryAr:
          'تقع محمية رأس محمد عند التقاء خليج السويس وخليج العقبة في جنوب سيناء على بعد نحو 12 كم من شرم الشيخ. أُعلنت محمية طبيعية عام 1983 وتبلغ مساحتها 850 كم²، وتتميز بالشعاب المرجانية والأسماك الملونة والسلاحف البحرية المهددة بالانقراض.',
      sourceTitle: 'شرم الشيخ',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%B4%D8%B1%D9%85_%D8%A7%D9%84%D8%B4%D9%8A%D8%AE',
    ),
    'abu gallum': ArabicEntry(
      nameAr: 'محمية أبو جالوم',
      summaryAr:
          'محمية طبيعية متعددة الأغراض بمحافظة جنوب سيناء، تطل على خليج العقبة على الطريق بين شرم الشيخ وطابا بمنطقة وادي الرساسة، وأُعلنت محمية عام 1992. تشتهر بنظام كهفي تحت الماء يمتد لأعماق تصل لأكثر من 100 متر.',
      sourceTitle: 'محمية أبو جالوم',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%85%D8%AD%D9%85%D9%8A%D8%A9_%D8%A3%D8%A8%D9%88_%D8%AC%D8%A7%D9%84%D9%88%D9%85',
    ),
    'port ghalib': ArabicEntry(
      nameAr: 'بورت غالب',
      summaryAr:
          'منتجع سياحي يقع على مساحة 8 ملايين م² بمدينة مرسى علم على ساحل البحر الأحمر.',
      sourceTitle: 'مرسى علم',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%85%D8%B1%D8%B3%D9%89_%D8%B9%D9%84%D9%85',
    ),
    'wadi elrayan': ArabicEntry(
      nameAr: 'محمية وادي الريان',
      summaryAr:
          'تقع محمية وادي الريان في الجزء الجنوبي الغربي لمحافظة الفيوم، ويتكون من البحيرة العليا والبحيرة السفلى ومنطقة الشلالات التي تصل بينهما. يتميز ببيئته الصحراوية المتكاملة من كثبان رملية وعيون طبيعية وحفريات بحرية.',
      sourceTitle: 'محمية وادي الريان',
      sourceUrl: 'https://ar.wikipedia.org/wiki/محمية_وادي_الريان',
    ),
    'wadi al-hitan': ArabicEntry(
      nameAr: 'وادي الحيتان',
      summaryAr:
          'يقع وادي الحيتان داخل محمية وادي الريان بمحافظة الفيوم. عُثر فيه على هياكل كاملة لحيتان كانت تعيش قبل نحو 40 مليون سنة حين كانت المنطقة جزءاً من محيط كبير، وصُنّف عام 2005 منطقة تراث عالمي لدى اليونسكو.',
      sourceTitle: 'وادي الحيتان',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%88%D8%A7%D8%AF%D9%8A_%D8%A7%D9%84%D8%AD%D9%8A%D8%AA%D8%A7%D9%86',
    ),
    'lake qarun protected area': ArabicEntry(
      nameAr: 'محمية قارون',
      summaryAr:
          'محمية طبيعية تقع في الفيوم في الجزء الشمالي الغربي لمنخفض وادي الريان، مساحتها 1385 كم² وتحتوي بحيرة قارون التي تعد من أقدم البحيرات الطبيعية في العالم وهي ما تبقى من بحيرة موريس القديمة.',
      sourceTitle: 'محمية قارون',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%85%D8%AD%D9%85%D9%8A%D8%A9_%D9%82%D8%A7%D8%B1%D9%88%D9%86',
    ),
    'karanis': ArabicEntry(
      nameAr: 'كارانيس',
      summaryAr:
          'كارانيس، الواقعة فيما يعرف الآن بكوم أوشيم، كانت بلدة زراعية في المملكة البطلمية في الركن الشمالي الشرقي من الفيوم، وأُنشئت في منطقة أرسينويتي تحت قيادة بطليموس الثاني.',
      sourceTitle: 'كارنيس',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%83%D8%A7%D8%B1%D9%86%D9%8A%D8%B3',
    ),
    'qasr qarun': ArabicEntry(
      nameAr: 'قصر قارون',
      summaryAr:
          'موقع أثري عبارة عن معبد من العصر اليوناني الروماني يقع بالقرب من بحيرة قارون بمحافظة الفيوم، وخُصص لعبادة الإله سوبك وديونيسيوس، وأطلق عليه سكان المنطقة في العصور الإسلامية اسم قصر قارون لقربه من البحيرة.',
      sourceTitle: 'قصر قارون',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%82%D8%B5%D8%B1_%D9%82%D8%A7%D8%B1%D9%88%D9%86',
    ),
    // Top Egypt places.
    'pyramids of giza': ArabicEntry(
      nameAr: 'أهرام الجيزة',
      summaryAr:
          'مجمع أهرامات الجيزة موقع أثري على هضبة الجيزة على مشارف القاهرة، ويشمل الأهرامات الثلاثة الكبرى (خوفو وخفرع ومنقرع) وأبو الهول العظيم. بُنيت هذه المعالم خلال عصر الأسرة الرابعة بين حوالي 2600 و2500 قبل الميلاد، والهرم الأكبر هو الأثر الوحيد الباقي من عجائب الدنيا السبع.',
      sourceTitle: 'أهرام الجيزة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A3%D9%87%D8%B1%D8%A7%D9%85_%D8%A7%D9%84%D8%AC%D9%8A%D8%B2%D8%A9',
    ),
    'giza plateau': ArabicEntry(
      nameAr: 'هضبة الجيزة',
      summaryAr:
          'مجمع أهرامات الجيزة موقع أثري على هضبة الجيزة على مشارف القاهرة، ويشمل الأهرامات الثلاثة الكبرى (خوفو وخفرع ومنقرع) وأبو الهول العظيم، وبُنيت معالمه خلال عصر الأسرة الرابعة بين حوالي 2600 و2500 قبل الميلاد.',
      sourceTitle: 'أهرام الجيزة',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A3%D9%87%D8%B1%D8%A7%D9%85_%D8%A7%D9%84%D8%AC%D9%8A%D8%B2%D8%A9',
    ),
    'egyptian museum': ArabicEntry(
      nameAr: 'المتحف المصري',
      summaryAr:
          'أحد أكبر وأشهر المتاحف العالمية، يقع في قلب القاهرة بالجهة الشمالية لميدان التحرير وافتُتح في موقعه الحالي عام 1902. يضم أكثر من 180 ألف قطعة أثرية تعبر عن جميع مراحل التاريخ المصري القديم.',
      sourceTitle: 'المتحف المصري',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D9%85%D8%AA%D8%AD%D9%81_%D8%A7%D9%84%D9%85%D8%B5%D8%B1%D9%8A',
    ),
    'karnak temple': ArabicEntry(
      nameAr: 'معابد الكرنك',
      summaryAr:
          'مجمع معابد الكرنك أحد أضخم المجمعات الدينية في العالم القديم، يضم مزيجاً واسعاً من المعابد والأبهاء الضخمة والمقاصير، ويقع بالقرب من مدينة الأقصر. بدأ تشييده في عصر الدولة الوسطى واستمر بناؤه وتوسيعه حتى العهد البطلمي، وأُدرج عام 1979 ضمن قائمة التراث العالمي لليونسكو.',
      sourceTitle: 'الكرنك',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D8%A7%D9%84%D9%83%D8%B1%D9%86%D9%83',
    ),
    'valley of the kings': ArabicEntry(
      nameAr: 'وادي الملوك',
      summaryAr:
          'وادٍ في مصر استُخدم على مدار 500 سنة خلال القرنين السادس عشر والحادي عشر قبل الميلاد لتشييد مقابر فراعنة ونبلاء الدولة الحديثة، ويقع على الضفة الغربية لنهر النيل في مواجهة الأقصر. يضم 63 مقبرة مكتشفة حتى الآن، واعتُمد موقعاً للتراث العالمي عام 1979.',
      sourceTitle: 'وادي الملوك',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%88%D8%A7%D8%AF%D9%8A_%D8%A7%D9%84%D9%85%D9%84%D9%88%D9%83',
    ),
    'qaitbay citadel': ArabicEntry(
      nameAr: 'قلعة قايتباي',
      summaryAr:
          'قلعة في نهاية جزيرة فاروس بأقصى غرب الإسكندرية، شُيدت على أنقاض منارة الإسكندرية القديمة إحدى عجائب الدنيا السبع. بدأ السلطان الأشرف قايتباي بناءها سنة 882 هـ وانتهى منها سنة 884 هـ.',
      sourceTitle: 'قلعة قايتباي',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%82%D9%84%D8%B9%D8%A9_%D9%82%D9%8A%D8%AA%D8%A8%D8%A7%D9%8A',
    ),
    'citadel of salah al-din': ArabicEntry(
      nameAr: 'قلعة صلاح الدين الأيوبي',
      summaryAr:
          'حصن دفاعي شُيّد في العصور الإسلامية بمدينة القاهرة، وضع حجر أساسه السلطان صلاح الدين الأيوبي عام 1176م واستكمل بناءه الحكام الذين تعاقبوا من بعده. تضم القلعة اليوم معالم أثرية ومتاحف من عصور مختلفة، وأُدرجت ضمن قائمة التراث العالمي لليونسكو.',
      sourceTitle: 'قلعة صلاح الدين الأيوبي (القاهرة)',
      sourceUrl:
          'https://ar.wikipedia.org/wiki/%D9%82%D9%84%D8%B9%D8%A9_%D8%B5%D9%84%D8%A7%D8%AD_%D8%A7%D9%84%D8%AF%D9%8A%D9%86_%D8%A7%D9%84%D8%A3%D9%8A%D9%88%D8%A8%D9%8A_(%D8%A7%D9%84%D9%82%D8%A7%D9%87%D8%B1%D8%A9)',
    ),
  };

  static String _key(String name) => name.trim().toLowerCase();

  static ArabicEntry? entryFor(String englishName) =>
      _entries[_key(englishName)] ??
      ArabicContentGenerated.entries[_key(englishName)];

  static Iterable<String> get coveredNames => {
    ..._entries.keys,
    ...ArabicContentGenerated.entries.keys,
  };

  /// Display name for the active language: stored Arabic name first,
  /// then the curated catalog, then the stored (English) name.
  static String displayName({
    required String name,
    String? nameAr,
    required String languageCode,
  }) {
    if (languageCode != 'ar') return name;
    if (nameAr != null && nameAr.trim().isNotEmpty) return nameAr.trim();
    return entryFor(name)?.nameAr ?? name;
  }

  /// Display history + attribution (attribution non-null only when the
  /// curated Arabic Wikipedia summary is what is shown).
  static ({String text, String? attribution}) displayHistory({
    required String name,
    required String history,
    String? historyAr,
    required String languageCode,
  }) {
    if (languageCode == 'ar') {
      if (historyAr != null && historyAr.trim().isNotEmpty) {
        return (text: historyAr.trim(), attribution: null);
      }
      final entry = entryFor(name);
      if (entry?.summaryAr != null) {
        return (text: entry!.summaryAr!, attribution: entry.attribution);
      }
    }
    return (text: history.trim(), attribution: null);
  }

  static String cityName(CityModel city, String languageCode) => displayName(
    name: city.name,
    nameAr: city.nameAr,
    languageCode: languageCode,
  );

  static String placeName(PlaceModel place, String languageCode) => displayName(
    name: place.name,
    nameAr: place.nameAr,
    languageCode: languageCode,
  );
}
