/// Exact public image URLs with definitive failures in the read-only audit.
/// Rechecked 2026-12-08: 404/410, DNS failure, or HTTP 200 non-image content.
/// No rate limits, access denials, timeouts, or TLS errors enter this catalog.
/// Keep these exclusions across inconclusive retries. A corrected source URL
/// is admitted normally; revalidate this catalog when repairing legacy photos.
const verifiedUnavailableImageUrls = <String>{
  // cities/Fujairah — HTTP 404
  r"https://www.planetware.com/wpimages/2019/04/uae-fujairah-top-attractions-al-aqah-beach-snoopy-island.jpg",
  // cities/Abu Dhabi/places/Al Maryah Island — HTTP 200 HTML response
  r"https://comingsoon.ae/wp-content/uploads/2020/05/al-maryah-island.jpg",
  // cities/Abu Dhabi/places/Emirates National Auto Museum — HTTP 404
  r"https://visitabudhabi.ae/-/media/project/vad/what-to-see/historical-and-cultural-attractions/emirates-national-auto-museum/emirates-national-auto-museum-main-image-5000x2800.jpg?cx=0.47&cy=0.61&cw=960&ch=540&hash=7F65AFA6D4B9C6B77BEE7258D63C3DCD",
  // cities/Ajman/places/AL HAMIDIYA PARK — HTTP 404
  r"https://www.trfihi-parks.com/images/parks/asNlut_1542848944_hiiiiiiiiii.jpg",
  // cities/Ajman/places/AL JURF PARK IN AJMAN — DNS lookup failed
  r"https://media.safarway.com/content/0c79bb21-7504-4a4b-b6a7-d371bfa08e09_sm.jpg",
  // cities/Ajman/places/AL RASHIDIYA PARK — HTTP 404
  r"https://www.trfihi-parks.com/images/parks/PBZ0Zh_1543181245_errrrrrrrrr.jpg",
  // cities/Alexandria/places/ALEXANDRIA AQUARIUM — HTTP 200 HTML response
  r"https://www.cairotoptours.com/uploads/pages/dca19d6a25504acd5606a4dc9eae4ca5.jpg",
  // cities/Biarritz/places/Biarritz History Museum — HTTP 404
  r"https://www.guide-du-paysbasque.com/_bibli/annonces/1555/hd/musee-historique-biarritz-09.jpg",
  // cities/Biarritz/places/Rocher de la Vierge — HTTP 404
  r"https://www.ville-imperiale.com/wp-content/uploads/2018/02/rocher-de-la-vierge_4_ldd_emmy_martens-e1524661071828.jpg",
  // cities/Biarritz/places/orthodox church — DNS lookup failed
  r"https://tourisme.biarritz.fr/sites/default/files/egliseorthodoxe_0.jpg",
  // cities/Bordeaux/places/Château Pape Clément — HTTP 404
  r"https://bernard-magrez.com/wp-content/uploads/2020/07/P1-Sejourner-CPC-min.jpg",
  // cities/Bordeaux/places/Jardin Botanique de Bordeaux — HTTP 404
  r"https://www.bordeaux.fr/images/ebx/fr/presentationStandard/63920/format5/jardin_botanique_1.JPG",
  // cities/Cairo/places/Mosque of Muhammad Ali — HTTP 404
  r"https://mosqpedia.org/img/cache/largeimage/jNggyc8wRoeaNFLCnPL3FKZVxdkWIIhjqBaGJW5f",
  // cities/Cairo/places/The Egyptian Museum — HTTP 200 HTML response
  r"https://vanillapapers.net/wp-content/uploads/2022/07/museum-featured.jpg",
  // cities/Dubai/places/Atlantis,The Palm — HTTP 404
  r"https://www.kayak.com/rimg/himg/54/03/66/ice-302708-92948999-309924.jpg?width=1366&height=768&xhint=1497&yhint=1001&crop=true",
  // cities/Giza/places/Safari Park Giza — DNS lookup failed
  r"https://media.safarway.com/content/0e6847d2-9fe2-4870-99b8-4f96f36d424a_lg.jpg",
  // cities/Hurghada/places/ Sahl Hashish — HTTP 404
  r"https://cf.bstatic.com/xdata/images/hotel/max1024x768/339406541.jpg?k=ae85cbb609ecd871c29f810e1e42fdcf55548f91566df55ecb3cc9c9cc4cd1d8&o=&hp=1",
  // cities/Luxor/places/valley of the kings — HTTP 410
  r"https://lp-cms-production.imgix.net/2019-06/f6e18c09be072890091813ba173e0fae-valley-of-the-kings.jpg",
  // cities/Lyon/places/La Croix-Rousse — HTTP 404
  r"https://t0.gstatic.com/licensed-image?q=tbn:ANd9GcSYFnSZH7NWxjrrVA7M54wYKinEHx85TgArjW8m1Yfk-ZyemBOBsbrD8DYNgmLBB4VU",
  // cities/Milan/places/ Milan Cathedral — HTTP 404
  r"https://www.unitremilano.it/wp-content/uploads/2019/04/Il-Duomo-di-Milano.jpg",
  // cities/Rome/places/Spada Gallery — HTTP 404
  r"http://www.walksinrome.com/uploads/2/5/1/0/25107996/editor/forced-perspective-gallery-by-borromini-palazzo-spada-rome.jpg?1608721394",
  // cities/Sharjah/places/Al Noor Mosque — HTTP 404
  r"https://lh3.googleusercontent.com/p/AF1QipMq-LyFhNoxZOUzvPsHNEofba5AWmxGvQI-6o2a=s1360-w1360-h1020",
  // cities/Sharjah/places/Sharjah Classic Cars Museum — HTTP 404
  r"https://sceneryadventures.com/wp-content/uploads/2018/12/Sharjah-Classic-Cars-Museum.jpg",
  // cities/Siwa/places/Fatnas Island — HTTP 404
  r"https://lh3.googleusercontent.com/p/AF1QipPijhfbA5QBrrbFVS8xH7jVGmdh7xZGLD-_9BNe=s680-w680-h510",
  // cities/Siwa/places/Lake Zeitun — HTTP 404
  r"https://www.icarusjet.com/wp-content/uploads/2022/09/Jet-Charter-to-Siwa3.jpg",
  // cities/Siwa/places/Mountain Camp Ali Khaled — HTTP 404
  r"https://b.otcdn.com/imglib/hotelfotos/8/2514/hotel-mountain-camp-ali-khaled-siwa-20220415142317.jpg",
  // cities/Venice/places/ Museo Correr — HTTP 404
  r"https://www.otlaat.com/wp-content/uploads/2019/12/%D9%85%D8%AA%D8%AD%D9%81-%D9%83%D9%88%D8%B1%D9%8A%D8%B1-%D9%81%D9%8A%D9%86%D9%8A%D8%B3%D9%8A%D8%A7-%D8%A7%D9%8A%D8%B7%D8%A7%D9%84%D9%8A%D8%A7-1.jpg",
  // cities/Venice/places/ St Mark's Campanile — HTTP 404
  r"https://theromanguy.com/wp-content/uploads/Venice-Bell-Tower.jpeg",
};
