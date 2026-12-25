/// `user_settings/{uid}` dokumani (docs/04 #19). Alan listesi firestore.rules validSettings ile BIREBIR:
/// dailyGoal (5-200), theme (system|light|dark), reminderHour (istege bagli). Fazla alan yazilirsa kural reddeder.
class UserSettings {
  const UserSettings({this.dailyGoal = defaultDailyGoal, this.theme = 'system', this.reminderHour});

  final int dailyGoal;
  final String theme;
  final int? reminderHour;

  static const fDailyGoal = 'dailyGoal';
  static const fTheme = 'theme';
  static const fReminderHour = 'reminderHour';

  static const defaultDailyGoal = 20;
  static const minDailyGoal = 5;
  static const maxDailyGoal = 200;
  static const themes = ['system', 'light', 'dark'];

  /// Kayitta yazilan varsayilan (FirebaseAuthRepository.register).
  static const defaults = UserSettings();

  /// Bozuk/eksik dokuman varsayilana duser: ayarlar ekrani acilabilsin, kaydedince duzelir.
  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return defaults;
    final goal = map[fDailyGoal];
    final theme = map[fTheme];
    final hour = map[fReminderHour];
    return UserSettings(
      dailyGoal: goal is int && goal >= minDailyGoal && goal <= maxDailyGoal ? goal : defaultDailyGoal,
      theme: themes.contains(theme) ? theme as String : 'system',
      reminderHour: hour is int && hour >= 0 && hour <= 23 ? hour : null,
    );
  }

  /// Kuralin kabul edecegi deger mi? Kaydetmeden once ekran bunu sorar (ag gidis-donusu beklemeden hata).
  bool get isValid => dailyGoal >= minDailyGoal && dailyGoal <= maxDailyGoal && themes.contains(theme);

  /// Tam dokuman: set() ile yazilir, kural gelen dokumanin tamamini denetler.
  Map<String, dynamic> toMap() => {
        fDailyGoal: dailyGoal,
        fTheme: theme,
        if (reminderHour != null) fReminderHour: reminderHour,
      };

  UserSettings copyWith({int? dailyGoal, String? theme, int? reminderHour, bool clearReminder = false}) => UserSettings(
        dailyGoal: dailyGoal ?? this.dailyGoal,
        theme: theme ?? this.theme,
        reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      );

  @override
  bool operator ==(Object other) =>
      other is UserSettings && other.dailyGoal == dailyGoal && other.theme == theme && other.reminderHour == reminderHour;

  @override
  int get hashCode => Object.hash(dailyGoal, theme, reminderHour);
}
