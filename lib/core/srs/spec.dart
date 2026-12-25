// OTOMATIK URETILDI - elle degistirme. Kaynak: VocabTV shared/scheduler.json, elle degil oradan.
// Yeniden uret: python tool/build_spec.py C:/Dev/NLP  (VocabTV'de bilgisayar ve telefon da ayni dosyayi okur).

const int rolloverHour = 4;
const double minEase = 1.3;
const int learnAheadMinutes = 20;
const Map<String, double> easeChange = {'again': -0.2, 'hard': -0.15, 'easy': 0.15};
const Map<String, Object> defaultConfig = {'learning_steps': [1, 10], 'relearn_steps': [10], 'graduating_interval': 1, 'easy_interval': 4, 'starting_ease': 2.5, 'easy_bonus': 1.3, 'hard_interval': 1.2, 'interval_modifier': 1.0, 'new_interval': 0.0, 'min_interval': 1, 'max_interval': 36500};
const List<int> legacyBoxDays = [1, 1, 3, 7, 14, 30, 60];
const Map<String, int> studyDefaults = {'new_per_day': 20, 'reviews_per_day': 200, 'daily_goal': 10};
const Map<String, int> hardWord = {'min_lapses': 2, 'max_interval': 21};
