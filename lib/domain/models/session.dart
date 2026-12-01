/// One night at the court.
class Session {
  const Session({
    required this.id,
    required this.startedBy,
    required this.startedAt,
    this.endedAt,
    required this.open,
    required this.checkedIn,
    required this.onBreak,
  });

  final String id;
  final String startedBy;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool open;
  final List<String> checkedIn;
  final List<String> onBreak;

  Session copyWith({
    DateTime? endedAt,
    bool? open,
    List<String>? checkedIn,
    List<String>? onBreak,
  }) => Session(
    id: id,
    startedBy: startedBy,
    startedAt: startedAt,
    endedAt: endedAt ?? this.endedAt,
    open: open ?? this.open,
    checkedIn: checkedIn ?? this.checkedIn,
    onBreak: onBreak ?? this.onBreak,
  );
}
