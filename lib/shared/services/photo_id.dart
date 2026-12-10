/// Honest limited photo identification. On-device generic labels are
/// matched against a small verified catalog; below threshold the app
/// says it is not sure instead of guessing a specific artifact.
class CatalogEntry {
  const CatalogEntry(
    this.id,
    this.nameEn,
    this.nameAr,
    this.keywords,
    this.historyEn,
    this.historyAr,
  );
  final String id, nameEn, nameAr, historyEn, historyAr;
  final List<String> keywords;
}

const List<CatalogEntry> photoCatalog = [
  CatalogEntry(
    'pyramid',
    'A Giza pyramid',
    'هرم من أهرامات الجيزة',
    ['pyramid'],
    'One of the Giza pyramids, built in the Old Kingdom c. 2580–2504 BC. A photo alone cannot reliably tell which of the three — use the guided tour location to know exactly.',
    'أحد أهرامات الجيزة، بُني في عصر الدولة القديمة حوالي 2580–2504 ق.م. الصورة لوحدها ما تقدرش تحدد أنهي هرم بثقة — استخدم موقع الجولة الإرشادية عشان تعرف بالظبط.',
  ),
  CatalogEntry(
    'sphinx',
    'Great Sphinx of Giza',
    'أبو الهول',
    ['sphinx'],
    'The Great Sphinx, carved c. 2500 BC, guardian of the Giza plateau.',
    'أبو الهول، نُحت حوالي 2500 ق.م، حارس هضبة الجيزة.',
  ),
  CatalogEntry(
    'temple',
    'Ancient Egyptian temple',
    'معبد مصري قديم',
    ['temple', 'column', 'pillar'],
    'An ancient Egyptian temple structure. Exact identification needs location or a clearer view.',
    'بناء معبد مصري قديم. التحديد الدقيق محتاج الموقع أو صورة أوضح.',
  ),
  CatalogEntry(
    'statue',
    'Ancient statue',
    'تمثال أثري',
    ['statue', 'sculpture'],
    'An ancient statue. Exact identification needs more context.',
    'تمثال أثري. التحديد الدقيق محتاج سياق أكتر.',
  ),
];

class PhotoMatch {
  const PhotoMatch(this.entry, this.confidence);
  final CatalogEntry? entry;
  final double confidence;
  bool get isSure => entry != null && confidence >= 0.6;
}

/// [labels] maps lower-case label text to confidence 0..1.
PhotoMatch matchPhoto(Map<String, double> labels) {
  CatalogEntry? best;
  var bestScore = 0.0;
  for (final entry in photoCatalog) {
    for (final keyword in entry.keywords) {
      final score = labels[keyword] ?? 0;
      if (score > bestScore) {
        bestScore = score;
        best = entry;
      }
    }
  }
  if (best == null || bestScore < 0.6) return PhotoMatch(null, bestScore);
  return PhotoMatch(best, bestScore);
}
