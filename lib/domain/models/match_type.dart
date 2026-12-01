enum MatchType {
  singles(2),
  doubles(4);

  const MatchType(this.players);

  /// Players on court: 1 or 2 a side.
  final int players;
}
