class Stats {
  final int submitted, gov, priv, other, paid, withNotes, interviews, selected, rejected, withDates;
  final bool bounce, profileDone;
  Stats({
    required this.submitted,
    required this.gov,
    required this.priv,
    required this.other,
    required this.paid,
    required this.withNotes,
    required this.interviews,
    required this.selected,
    required this.rejected,
    required this.withDates,
    required this.bounce,
    required this.profileDone,
  });
}

class BadgeDef {
  final String id, name, desc, cheer, sprite;
  final bool Function(Stats) test;
  BadgeDef(this.id, this.name, this.desc, this.cheer, this.sprite, this.test);
}

// Badges reward progress and organisation, never volume: the top application badge is at 10.
final List<BadgeDef> kBadges = [
  BadgeDef('first', 'First Step', 'Submit your first application',
      'Every legend starts with one form.', 'star', (s) => s.submitted >= 1),
  BadgeDef('hello', 'Identity Unlocked', 'Add your career interests to your profile',
      'Player profile complete. Boss fights ahead.', 'smile', (s) => s.profileDone),
  BadgeDef('triple', 'Triple Threat', 'Track a government, a private and an other record',
      'Diversified like a good portfolio.', 'briefcase', (s) => s.gov > 0 && s.priv > 0 && s.other > 0),
  BadgeDef('payer', 'Fee Slayer', 'Complete a payment',
      'Fee paid. Bureaucracy bows.', 'coin', (s) => s.paid >= 1),
  BadgeDef('dates', 'Date Keeper', 'Record an exam, interview or key date',
      'Calendar goblin: tamed.', 'cal', (s) => s.withDates >= 1),
  BadgeDef('ninja', 'Note Ninja', 'Add notes to 5 records',
      'Future-you says thanks.', 'shield', (s) => s.withNotes >= 5),
  BadgeDef('spotlight', 'Spotlight', 'Reach an interview',
      'They want to meet you. Obviously.', 'smile', (s) => s.interviews >= 1 || s.selected >= 1),
  BadgeDef('bounce', 'Bounce Back', 'Add a new record after a rejection',
      'Rejection is redirection. Onward!', 'heart', (s) => s.bounce),
  BadgeDef('ten', 'Focused Ten', 'Submit 10 applications',
      'Quality over quantity. You picked your battles.', 'house', (s) => s.submitted >= 10),
  BadgeDef('hired', 'Plot Twist', 'Get selected',
      'Selected! Go celebrate. Seriously.', 'trophy', (s) => s.selected >= 1),
];

int get kBadgeCount => kBadges.length;
