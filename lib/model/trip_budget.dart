/// Trip budget helpers for TRIPSO (Sunset Explorer revamp, Group C).
///
/// Pure Dart — no Flutter imports, so this file is unit-testable without
/// Firebase or a running app.
///
/// Ticket prices come from Firestore as free-form strings, e.g. "20",
/// "\$20", "20 EGP", "20.5", "Free". [TripBudget.parseTicketPrice] turns
/// those into numbers; [TripBudgetSummary.summarize] turns a whole trip
/// (ticket strings grouped by day) into totals.
///
/// Currency note: the app never converts currencies. The numbers are added
/// up as-is and the UI shows them with a single currency symbol (default
/// "\$") — mixing currencies in one trip will give a misleading total, and
/// that is a known limitation, not a bug in this file.
class TripBudget {
  TripBudget._();

  /// First run of digits in [tickets], optionally with a decimal part.
  /// Matches "20" in "\$20", "20" in "20 EGP", "20.5" in "20.5",
  /// and "1,200" in "1,200 EGP".
  static final RegExp _numberPattern = RegExp(r'\d[\d,]*(\.\d+)?');

  /// Extracts the first number from a ticket-price string.
  ///
  /// Returns 0.0 for null, empty, "Free" (any case, e.g. "free entry"),
  /// and anything without a number (e.g. "no price").
  ///
  /// A comma is treated as a thousands separator when the digits after it
  /// are 3 ("1,200" -> 1200) and as a decimal separator otherwise
  /// ("20,5" -> 20.5).
  static double parseTicketPrice(String? tickets) {
    if (tickets == null) return 0;
    final String text = tickets.trim();
    if (text.isEmpty) return 0;
    if (text.toLowerCase().contains('free')) return 0;

    final RegExpMatch? match = _numberPattern.firstMatch(text);
    if (match == null) return 0;

    String token = match.group(0)!;
    if (token.contains(',') && !token.contains('.')) {
      final List<String> parts = token.split(',');
      if (parts.length > 2 || parts.last.length == 3) {
        // Thousands separators: "1,200" or "1,200,000".
        token = parts.join();
      } else {
        // Decimal comma: "20,5" -> "20.5".
        token = parts.join('.');
      }
    } else {
      token = token.replaceAll(',', '');
    }

    return double.tryParse(token) ?? 0;
  }

  /// Sums a list of prices. Negative or NaN values are treated as 0.
  static double total(List<double> prices) {
    double sum = 0;
    for (final double price in prices) {
      if (!price.isNaN && price > 0) sum += price;
    }
    return sum;
  }

  /// Per-day totals for prices grouped by day index.
  ///
  /// Keys are display labels ("Day 1", "Day 2", ...), values are the
  /// summed prices for that day. Days are ordered by day index.
  static Map<String, double> byDay(Map<int, List<double>> dayPrices) {
    final List<int> days = dayPrices.keys.toList()..sort();
    final Map<String, double> result = <String, double>{};
    for (final int day in days) {
      result['Day $day'] = total(dayPrices[day] ?? const <double>[]);
    }
    return result;
  }
}

/// A ready-to-display summary of a whole trip's ticket costs.
class TripBudgetSummary {
  /// Total ticket cost across all days.
  final double total;

  /// Day index (1-based, as stored in `PlanModel.indexOfDays`) -> day total.
  final Map<int, double> perDay;

  /// Number of ticket strings that were summarised (one per plan stop).
  final int itemCount;

  /// Day index with the highest total, or null when there are no items
  /// or every day totals 0.
  final int? mostExpensiveDay;

  const TripBudgetSummary({
    required this.total,
    required this.perDay,
    required this.itemCount,
    required this.mostExpensiveDay,
  });

  /// The empty summary: no stops, no cost.
  factory TripBudgetSummary.empty() => const TripBudgetSummary(
    total: 0,
    perDay: <int, double>{},
    itemCount: 0,
    mostExpensiveDay: null,
  );

  /// Builds a summary from raw ticket strings grouped by day index.
  ///
  /// Example: `{1: ['\$20', 'Free'], 2: ['15.5']}` -> total 35.5,
  /// perDay `{1: 20.0, 2: 15.5}`, itemCount 3, mostExpensiveDay 1.
  static TripBudgetSummary summarize(Map<int, List<String>> ticketsByDay) {
    final Map<int, double> perDay = <int, double>{};
    double total = 0;
    int count = 0;

    for (final MapEntry<int, List<String>> entry in ticketsByDay.entries) {
      double dayTotal = 0;
      for (final String ticket in entry.value) {
        dayTotal += TripBudget.parseTicketPrice(ticket);
        count++;
      }
      perDay[entry.key] = dayTotal;
      total += dayTotal;
    }

    // Keep days in ascending order so the UI lists Day 1 first.
    final Map<int, double> sortedPerDay = Map<int, double>.fromEntries(
      perDay.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );

    int? mostExpensiveDay;
    double best = 0;
    for (final MapEntry<int, double> entry in sortedPerDay.entries) {
      if (entry.value > best) {
        best = entry.value;
        mostExpensiveDay = entry.key;
      }
    }

    return TripBudgetSummary(
      total: total,
      perDay: sortedPerDay,
      itemCount: count,
      mostExpensiveDay: mostExpensiveDay,
    );
  }
}
