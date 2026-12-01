enum Rank {
  shuttleLegend('Shuttle Legend', 1400),
  courtCommander('Court Commander', 1300),
  smashArtist('Smash Artist', 1200),
  netHunter('Net Hunter', 1100),
  dropShot('Drop Shot', 1000),
  clearHitter('Clear Hitter', 900),
  rallyStarter('Rally Starter', 800),
  shuttleRookie('Shuttle Rookie', 0);

  const Rank(this.label, this.minRating);

  final String label;
  final int minRating;
}
