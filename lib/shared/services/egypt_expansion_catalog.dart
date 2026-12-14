import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';

// Egypt-first expansion published from verified candidates only:
// sourced coordinates (Wikidata), licensed Commons image (author/license
// recorded), history summary from Wikipedia (CC BY-SA, source recorded).
// Ticket prices/hours were not verified from an official source, so they
// stay empty and the UI shows them as unavailable — never invented.
// El Gouna joined 2026-12-15 with 2 places sourced via OpenStreetMap
// coordinates (ODbL) + licensed Commons images; its other candidates
// (Downtown, Mangroovy, Tamr Henna) remain unpublished, unsourced.
class EgyptExpansionCatalog {
  static final DateTime verifiedAt = DateTime(2026, 12, 14);

  static List<CityModel> cities() => [
    CityModel(
      name: 'Sharm El Sheikh',
      cId: 'Sharm El Sheikh',
      image:
          'https://upload.wikimedia.org/wikipedia/commons/6/6e/Sharm_El_Sheikh_aerial.jpg',
      history:
          'The Al-Sahaba Mosque (Arabic: مَسْجِد الصحابة, romanized: Masjid al-Sahaba) is a mosque located in the Old Market District of Sharm El Sheikh, Egypt. Built in 2017, it is the second largest mosque in ',
      country: 'Egypt',
      isPopular: false,
      source:
          'https://commons.wikimedia.org/wiki/File:Sharm_El_Sheikh_aerial.jpg',
      license: 'CC BY 4.0',
      imageAuthor: 'Michael Botros',
      verifiedAt: verifiedAt,
    ),
    CityModel(
      name: 'Dahab',
      cId: 'Dahab',
      image:
          'https://upload.wikimedia.org/wikipedia/commons/6/64/Dahab_evening_01.JPG',
      history:
          'محمية أبو جالوم، محمية طبيعية متعددة الأغراض. تقع بمحافظة جنوب سيناء في مصر، تطل على خليج العقبة على الطريق بين شرم الشيخ وطابا بمنطقة تسمي وادي الرساسة، وقد أعلنت كمحمية بموجب قرار السيد رئيس مجلس ال',
      country: 'Egypt',
      isPopular: false,
      source: 'https://commons.wikimedia.org/wiki/File:Dahab_evening_01.JPG',
      license: 'CC BY-SA 3.0',
      imageAuthor: '',
      verifiedAt: verifiedAt,
    ),
    CityModel(
      name: 'Marsa Alam',
      cId: 'Marsa Alam',
      image:
          'https://upload.wikimedia.org/wikipedia/commons/1/1e/Marsa_Alam%2C_Egypt_2007feb08_byDanielCsorfoly.JPG',
      history:
          'بورت غالب مدينة سياحية متكاملة تتبع مرسى علم بريفييرا البحر الأحمر، وتقع بمنطقة محمية طبيعية. وتضم منتجع ومارينا ومساكن فاخرة ونحو ألف غرفة فندقية من فئة الخمس نجوم، ومركز مؤتمرات يستوعب نحو ثلاثة آلا',
      country: 'Egypt',
      isPopular: false,
      source:
          'https://commons.wikimedia.org/wiki/File:Marsa_Alam,_Egypt_2007feb08_byDanielCsorfoly.JPG',
      license: 'Public domain',
      imageAuthor: 'Daniel Csörföly',
      verifiedAt: verifiedAt,
    ),
    CityModel(
      name: 'Fayoum',
      cId: 'Fayoum',
      image:
          'https://upload.wikimedia.org/wikipedia/commons/c/c7/MadinatFayyumWaterWheel.jpg',
      history:
          'Wadi El Rayan is a unique nature protectorate in Faiyum Governorate, Egypt, under the supervision of the Ministry of Environmental Affairs (EEAA).',
      country: 'Egypt',
      isPopular: false,
      source:
          'https://commons.wikimedia.org/wiki/File:MadinatFayyumWaterWheel.jpg',
      license: 'CC BY-SA 3.0',
      imageAuthor: 'Roland Unger',
      verifiedAt: verifiedAt,
    ),
    CityModel(
      name: 'El Gouna',
      cId: 'El Gouna',
      image:
          'https://upload.wikimedia.org/wikipedia/commons/4/46/El_Gouna_02.jpg',
      history:
          'El Gouna is an Egyptian city located on the Red Sea in the Red Sea Governorate, Egypt. It is located 20 kilometres north of Hurghada. It is part of the Red Sea Riviera, and a host city of the El Gouna Film Festival. It was created in 1990.',
      country: 'Egypt',
      isPopular: false,
      source: 'https://commons.wikimedia.org/wiki/File:El_Gouna_02.jpg',
      license: 'CC BY-SA 2.5',
      imageAuthor: 'Marc Ryckaert',
      verifiedAt: DateTime(2026, 12, 15),
    ),
  ];

  static Map<String, List<PlaceModel>> placesByCity() => {
    'Sharm El Sheikh': [
      PlaceModel(
        name: 'Al-Sahaba Mosque',
        history:
            'The Al-Sahaba Mosque (Arabic: مَسْجِد الصحابة, romanized: Masjid al-Sahaba) is a mosque located in the Old Market District of Sharm El Sheikh, Egypt. Built in 2017, it is the second largest mosque in the city after the Al-Mostafa Mosque. It is named Al-Sahaba (The Companions) after the Companions of the Prophet Muhammad.',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/6/6c/Al_Sahaba_Moschee_.jpg',
        location: 'Sharm El Sheikh, Egypt (None, None)',
        tickets: '',
        pId: 'Al-Sahaba Mosque',
        isPopular: false,
        address: 'Sharm El Sheikh, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q29513942',
        license: 'CC BY-SA 4.0',
        imageAuthor: 'Conny van der Vorst-Schick',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Nabq Reserve',
        history:
            'NABQ Protected Area (NPA) is a 600 km2 (230 mi2) protected area located in the Egypt, South Sinai Governorate. It was established by the Prime Ministerial Decree no.1511/1992 and was extended by Decree 33/1996 where Dahab marine section was added to the protected area as a Dahab Environmentally Managed Area DEMA and finally having NABQ Managed Resource Protected Area which is known shortly as (NMRPA).',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/d/d9/Avicennia_marina_-_Nabq_by_Hatem_Moushir_15.JPG',
        location: 'Sharm El Sheikh, Egypt (None, None)',
        tickets: '',
        pId: 'Nabq Reserve',
        isPopular: false,
        address: 'Sharm El Sheikh, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q4311219',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Hatem Moushir',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Ras Muhammad National Park',
        history:
            'Ras Muhammad (Egyptian Arabic: راس محمد Rās Maḥammad, IPA: [ɾɑːs mæˈħæmmæd]; Arabic: رأس محمد Ra\'s Muḥammad) is a national park in Egypt at the southern extreme of the Sinai Peninsula, overlooking the Gulf of Suez on the west and the Gulf of Aqaba to the east. The park is becoming a center of eco-tourism in the region.',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/0/0f/Ras_Mohammed_Mangrovie.JPG',
        location: 'Sharm El Sheikh, Egypt (None, None)',
        tickets: '',
        pId: 'Ras Muhammad National Park',
        isPopular: false,
        address: 'Sharm El Sheikh, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q1028367',
        license: 'CC BY-SA 3.0',
        imageAuthor: '',
        verifiedAt: verifiedAt,
      ),
    ],
    'Dahab': [
      PlaceModel(
        name: 'Abu Gallum',
        history:
            'محمية أبو جالوم، محمية طبيعية متعددة الأغراض. تقع بمحافظة جنوب سيناء في مصر، تطل على خليج العقبة على الطريق بين شرم الشيخ وطابا بمنطقة تسمي وادي الرساسة، وقد أعلنت كمحمية بموجب قرار السيد رئيس مجلس الوزراء رقم 1511 لسنة 1992 والمعدل بالقرار رقم 33 لسنة 1996. تتميز بطبوغرافية خاصة تقترب فيها الجبال من الشواطئ، كما تشتهر المحمية بوجود نظام كهفي تحت الماء الذي يمتد لأعماق تصل لأكثر من 100 م إلا أنه غير مستقر.',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/f/f4/Blue_Lagoon_South_Sinai.jpg',
        location: 'Dahab, Egypt (None, None)',
        tickets: '',
        pId: 'Abu Gallum',
        isPopular: false,
        address: 'Dahab, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q12241331',
        license: 'CC BY-SA 4.0',
        imageAuthor: 'Mohamed3171979',
        verifiedAt: verifiedAt,
      ),
    ],
    'Marsa Alam': [
      PlaceModel(
        name: 'Port Ghalib',
        history:
            'بورت غالب مدينة سياحية متكاملة تتبع مرسى علم بريفييرا البحر الأحمر، وتقع بمنطقة محمية طبيعية. وتضم منتجع ومارينا ومساكن فاخرة ونحو ألف غرفة فندقية من فئة الخمس نجوم، ومركز مؤتمرات يستوعب نحو ثلاثة آلاف من الحضور، ونحو 22 مقهى، و 165 محل تجاري شرقي (خان)، وخدمات ومرافق، تمويلها كويتي ولا زالت بعض مراحلها تحت الإنشاء، وجدول التشييد ينتهي في 2024. وبالمدينة مطار مرسى علم الدولي أول مطار مصري يُبنى على أساس « نظام البناء',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/2/29/PortGhalibMarina.jpg',
        location: 'Marsa Alam, Egypt (None, None)',
        tickets: '',
        pId: 'Port Ghalib',
        isPopular: false,
        address: 'Marsa Alam, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q12199863',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Roland Unger',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Wadi el Gamal National Park',
        history:
            'Wadi El Gemal National Park is a national park in Egypt. It is 7,450 square kilometres (2,880 sq mi) in size, including 4,770 square kilometres (1,840 sq mi) of land and 2,100 square kilometres (810 sq mi) of marine space. The coastal area boasts rich coral reefs featuring 450 species of coral, plentiful cnidarians, giant clams, sponges, crustaceans and more. Additionally, there are over 1200 species of fish, includi',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/f/f3/Wadi_el_Gemal_National_Red_Sea.jpg',
        location: 'Marsa Alam, Egypt (None, None)',
        tickets: '',
        pId: 'Wadi el Gamal National Park',
        isPopular: false,
        address: 'Marsa Alam, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q2538716',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Wusel007',
        verifiedAt: verifiedAt,
      ),
    ],
    'Fayoum': [
      PlaceModel(
        name: 'Wadi Elrayan',
        history:
            'Wadi El Rayan is a unique nature protectorate in Faiyum Governorate, Egypt, under the supervision of the Ministry of Environmental Affairs (EEAA).',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/6/6b/%D9%88%D8%A7%D8%AF%D9%89_%D8%A7%D9%84%D8%B1%D9%8A%D8%A7%D9%86_%D8%A7%D9%84%D9%81%D9%8A%D9%88%D9%85.jpg',
        location: 'Fayoum, Egypt (None, None)',
        tickets: '',
        pId: 'Wadi Elrayan',
        isPopular: false,
        address: 'Fayoum, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q6562520',
        license: 'CC BY-SA 4.0',
        imageAuthor: 'Rowaydaabdelgwad',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Wadi Al-Hitan',
        history:
            'Wādī al-Ḥītān (Arabic: وادي الحيتان, lit. \'Wadi of the Whales\' Egyptian Arabic pronunciation: [ˈwa.diː elˈħit.æːn] ) is a paleontological site in the Faiyum Governorate of Egypt, some 150 kilometres (93 mi) south-west of Cairo. It was designated a UNESCO World Heritage Site in July 2005 for its hundreds of fossils of some of the earliest forms of whale, the archaeoceti (a now extinct paraphyletic clade of whales). Th',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/7/74/WadiHitanRock.jpg',
        location: 'Fayoum, Egypt (None, None)',
        tickets: '',
        pId: 'Wadi Al-Hitan',
        isPopular: false,
        address: 'Fayoum, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q501833',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Roland Unger',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Lake Qarun Protected Area',
        history:
            'محمية قارون محمية طبيعية تقع في الفيوم بمصر في الجزء الشمالي الغربي لمنخفض وادي الريان، مساحتها 1385 كم2 وتحتوي بحيرة قارون التي تعد من أقدم البحيرات الطبيعية في العالم وهي ما تبقى من بحيرة موريس القديمة. وقد أعلنت محمية طبيعية عام 1989',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/6/6f/Lake_qarun_protected_area_by_Hatem_Moushir_2.JPG',
        location: 'Fayoum, Egypt (None, None)',
        tickets: '',
        pId: 'Lake Qarun Protected Area',
        isPopular: false,
        address: 'Fayoum, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q4119367',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Hatem Moushir',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Karanis',
        history:
            'Karanis (Koine Greek: Καρανίς), located in what is now Kom Aushim, was an agricultural town in Ptolemaic and Roman Egypt located in the northeast corner of the Faiyum Oasis. It was roughly 60 hectares in size and its peak population is estimated to be 4000 people, although it could have been as much as three times greater. Karanis was one of a number of towns in the Arsinoites nome established in the third century BC',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/3/3b/KaranisLandscape.jpg',
        location: 'Fayoum, Egypt (None, None)',
        tickets: '',
        pId: 'Karanis',
        isPopular: false,
        address: 'Fayoum, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q657455',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Roland Unger',
        verifiedAt: verifiedAt,
      ),
      PlaceModel(
        name: 'Qasr Qarun',
        history:
            'Qasr Qarun is an archaeological site located near Lake Qarun in Faiyum Governorate, Egypt. The site primarily includes an ancient temple from the Ptolemaic period. It is located approximately 44 km (27 mi) from the city of Faiyum. The temple was dedicated to the worship of the god Sobek and later Dionysus. From 330 BC to AD 640, the town was known as "Dionysias". The inhabitants of the region in the Islamic era calle',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/f/f6/QasrQarunFacade.jpg',
        location: 'Fayoum, Egypt (None, None)',
        tickets: '',
        pId: 'Qasr Qarun',
        isPopular: false,
        address: 'Fayoum, Egypt',
        rate: '',
        source: 'https://www.wikidata.org/wiki/Q11944146',
        license: 'CC BY-SA 3.0',
        imageAuthor: 'Roland Unger',
        verifiedAt: verifiedAt,
      ),
    ],
    'El Gouna': [
      PlaceModel(
        name: 'Abu Tig Marina',
        history:
            'Abu Tig Marina is the marina of El Gouna on the Red Sea coast in the Red Sea Governorate, Egypt. Coordinates from OpenStreetMap (way 1551285474, ODbL); photo from Wikimedia Commons with license recorded. Ticket prices and opening hours are not verified, so they are shown as unavailable.',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/2/2d/Abu_Tig_Marina_%E2%80%93_El_Gouna_2023-07-20_a3e9a74c455e.jpg',
        location: 'El Gouna, Egypt (27.4078505, 33.6759840)',
        tickets: '',
        pId: 'Abu Tig Marina',
        isPopular: false,
        address: 'El Gouna, Egypt',
        rate: '',
        latitude: 27.4078505,
        longitude: 33.6759840,
        source: 'https://www.openstreetmap.org/way/1551285474',
        license: 'CC BY 4.0',
        imageAuthor: 'Krille von Stralau',
        verifiedAt: DateTime(2026, 12, 15),
      ),
      PlaceModel(
        name: 'Zeytouna Beach',
        history:
            'Zeytouna Beach is a beach in El Gouna on the Red Sea coast in the Red Sea Governorate, Egypt. Coordinates from OpenStreetMap (way 1551305127, ODbL); photo from Wikimedia Commons with license recorded. Ticket prices and opening hours are not verified, so they are shown as unavailable.',
        timeOfDay: const [],
        image:
            'https://upload.wikimedia.org/wikipedia/commons/5/55/Zeytouna_Beach_Bar_%26_Restaurant_2024-03-27_47aad284be48.jpg',
        location: 'El Gouna, Egypt (27.4010790, 33.6825167)',
        tickets: '',
        pId: 'Zeytouna Beach',
        isPopular: false,
        address: 'El Gouna, Egypt',
        rate: '',
        latitude: 27.4010790,
        longitude: 33.6825167,
        source: 'https://www.openstreetmap.org/way/1551305127',
        license: 'CC BY 4.0',
        imageAuthor: 'Krille von Stralau',
        verifiedAt: DateTime(2026, 12, 15),
      ),
    ],
  };
}
