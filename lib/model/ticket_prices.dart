/// Ticket prices by visitor category, with provenance.
///
/// A category is null when no official source was verified for it —
/// the UI shows it as unavailable, never as a guessed number.
class TicketPriceCategories {
  const TicketPriceCategories({
    this.egyptian,
    this.egyptianStudent,
    this.foreigner,
    this.foreignerStudent,
    this.currency = 'EGP',
    required this.sourceName,
    this.sourceUrl,
    this.verifiedAt,
    this.note,
  });

  final num? egyptian;
  final num? egyptianStudent;
  final num? foreigner;
  final num? foreignerStudent;
  final String currency;

  /// Where the prices come from (e.g. the Ministry price list).
  final String sourceName;
  final String? sourceUrl;
  final DateTime? verifiedAt;
  final String? note;

  bool get hasAny =>
      egyptian != null ||
      egyptianStudent != null ||
      foreigner != null ||
      foreignerStudent != null;

  static num? _price(Object? value) {
    final parsed = value is num
        ? value
        : value is String
        ? num.tryParse(value.trim())
        : null;
    if (parsed == null || parsed < 0) return null;
    return parsed;
  }

  /// Parses a Firestore `ticketPrices` map. Returns null when the map
  /// carries no usable price or no source — unsourced prices are not
  /// displayed as official.
  static TicketPriceCategories? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final source = raw['sourceName'] is String
        ? (raw['sourceName'] as String).trim()
        : '';
    if (source.isEmpty) return null;
    final prices = TicketPriceCategories(
      egyptian: _price(raw['egyptian']),
      egyptianStudent: _price(raw['egyptianStudent']),
      foreigner: _price(raw['foreigner']),
      foreignerStudent: _price(raw['foreignerStudent']),
      currency:
          raw['currency'] is String &&
              (raw['currency'] as String).trim().isNotEmpty
          ? (raw['currency'] as String).trim()
          : 'EGP',
      sourceName: source,
      sourceUrl: raw['sourceUrl'] is String ? raw['sourceUrl'] as String : null,
      verifiedAt: raw['verifiedAt'] is String
          ? DateTime.tryParse(raw['verifiedAt'] as String)
          : null,
      note: raw['note'] is String ? raw['note'] as String : null,
    );
    return prices.hasAny ? prices : null;
  }

  Map<String, dynamic> toMap() => {
    if (egyptian != null) 'egyptian': egyptian,
    if (egyptianStudent != null) 'egyptianStudent': egyptianStudent,
    if (foreigner != null) 'foreigner': foreigner,
    if (foreignerStudent != null) 'foreignerStudent': foreignerStudent,
    'currency': currency,
    'sourceName': sourceName,
    if (sourceUrl != null) 'sourceUrl': sourceUrl,
    if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
    if (note != null) 'note': note,
  };
}
