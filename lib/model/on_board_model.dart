enum BoardingMotif { compass, stamp, journal }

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
