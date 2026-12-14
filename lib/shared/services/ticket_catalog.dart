import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/ticket_prices.dart';

/// Official ticket-price categories for well-known Egyptian sites.
///
/// Source: Egypt's Ministry of Tourism and Antiquities ticket price
/// list dated 8 Nov 2026 (published via egymonuments.gov.eg /
/// egymonuments.com), cross-checked 2026-12-14 against multiple
/// compilations of that list. Only sites whose Egyptian / foreigner /
/// student prices agree across those checks are included.
///
/// Deliberately excluded where sources conflict or no official price
/// was verified: Grand Egyptian Museum (not on the Ministry list),
/// inside the Great Pyramid (list 1,000 EGP vs booking portal 1,500),
/// Saqqara (entry vs all-inclusive tickets), Abu Simbel (gate vs
/// online service-fee prices). Those places show "unavailable" until
/// an official figure is verified — never a guessed price.
class TicketCatalog {
  TicketCatalog._();

  static final DateTime verifiedAt = DateTime(2026, 12, 14);
  static const String _source =
      'Ministry of Tourism and Antiquities ticket price list (8 Nov 2026), egymonuments.gov.eg';

  static TicketPriceCategories _prices(
    num? egyptian,
    num? egyptianStudent,
    num? foreigner,
    num? foreignerStudent, {
    String? sourceUrl,
    String? note,
  }) => TicketPriceCategories(
    egyptian: egyptian,
    egyptianStudent: egyptianStudent,
    foreigner: foreigner,
    foreignerStudent: foreignerStudent,
    sourceName: _source,
    sourceUrl: sourceUrl,
    verifiedAt: verifiedAt,
    note: note,
  );

  /// Matchers are checked in order; specific names before generic ones
  /// (e.g. "Grand Egyptian Museum" must not match "Egyptian Museum").
  static final List<(List<String>, TicketPriceCategories)> _entries = [
    // Excluded on purpose — see class doc. Listed first so the generic
    // Egyptian Museum matcher below can never claim it.
    (['grand egyptian museum'], _prices(null, null, null, null)),
    (
      ['giza', 'pyramids of giza', 'giza plateau', 'giza necropolis'],
      _prices(
        60,
        30,
        700,
        350,
        sourceUrl:
            'https://egymonuments.gov.eg/archaeological-sites/giza-plateau',
        note: 'Plateau entry; entering a pyramid is a separate ticket.',
      ),
    ),
    (['egyptian museum'], _prices(30, 10, 550, 275)),
    (
      [
        'citadel of salah',
        'salah al-din citadel',
        'saladin citadel',
        'cairo citadel',
      ],
      _prices(60, 30, 550, 275),
    ),
    (['karnak'], _prices(40, 20, 600, 300)),
    (['luxor temple'], _prices(40, 20, 500, 250)),
    (
      ['valley of the kings'],
      _prices(60, 30, 750, 375, note: 'Covers three tombs.'),
    ),
    (['alexandria national museum'], _prices(20, 5, 220, 110)),
    (
      ['royal jewelry museum', 'royal jewellery museum'],
      _prices(30, 10, 220, 110),
    ),
    // Egyptian price not verified from the official list — foreigner
    // categories only, Egyptian rows show as unavailable.
    (['qaitbay'], _prices(null, null, 200, 100)),
  ];

  static String _normalize(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();

  /// Curated official categories for [placeName], or null when no
  /// official price is verified for it.
  static TicketPriceCategories? forPlaceName(String placeName) {
    final name = _normalize(placeName);
    if (name.isEmpty) return null;
    for (final (matchers, prices) in _entries) {
      if (matchers.any(name.contains)) {
        return prices.hasAny ? prices : null;
      }
    }
    return null;
  }

  /// Firestore-provided categories win (they carry their own
  /// provenance); otherwise the curated official catalog; otherwise
  /// null = unavailable.
  static TicketPriceCategories? forPlace(PlaceModel place) =>
      place.ticketPrices ?? forPlaceName(place.name);
}
