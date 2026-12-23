abstract interface class ReportsMouseInput {
  Stream<double> get clicksAcrossPage;

  Stream<void> get wheelScrolls;
}
