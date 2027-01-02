class BenefitsProgress {
  const BenefitsProgress({
    required this.streak,
    required this.checkIns,
    required this.points,
    required this.simulating,
  });

  final int streak, points;
  final int? checkIns;
  final bool simulating;
  int get earned => points ~/ 3;
  int get left => 3 - points % 3;
  int get towardNext => points % 3;
  int threshold(int number) => number * 3;
  bool reached(int number) => number <= earned;
  bool upNext(int number) => number == earned + 1;
}
