/// Onboarding pages carry the appmark route motif (DESIGN.md §13):
/// page 1 starts the route, page 2 plans along it. The old
/// compass/stamp motifs are retired from onboarding.
enum BoardingMotif { routeStart, routePlan }

class BoardingModel {
  final BoardingMotif motif;
  final String title;
  final String body;

  const BoardingModel({
    required this.motif,
    required this.title,
    required this.body,
  });
}
