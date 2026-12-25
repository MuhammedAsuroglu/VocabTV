// VocabTV mobile/www/js/core/compounds.js'in BIREBIR Dart karsiligi (SAF).
// Seviye listesinde olmayan ama dizilerde / gunluk dilde gecen TIRELI kelimeler ve TAHMINI seviyeleri. Listede olanlar (well-known,
// part-time, mother-in-law...) zaten lexicon.json'da. Sayilar (twenty-one) ve unlemler (uh-huh, bye-bye) bilerek yok: parcalari yeter.
// Liste VocabTV'de degisirse buraya da kopyalanir (test/core/lexicon_test.dart altin ornekleri farki yakalar).

const _byLevel = {
  'A2': 'ex-husband ex-wife ex-boyfriend ex-girlfriend half-hour high-speed e-book multiple-choice one-way warm-up time-out black-and-white step-by-step yo-yo',
  'B1': 'air-conditioned best-selling blue-eyed check-up copy-paste follow-up get-together go-to hands-on high-level high-school ice-cold ice-skate left-handed long-range '
      'never-ending one-time present-day push-up pull-up right-handed sci-fi self-care side-by-side six-pack so-so sugar-free three-dimensional two-dimensional '
      'well-behaved well-being alcohol-free fat-free mid-air c-section man-made real-time third-party win-win',
  'B2': 'absent-minded anti-war back-to-back band-aid cease-fire cold-blooded commander-in-chief cover-up custom-made deep-rooted double-check double-click double-cross double-decker '
      'drop-off ex-con eye-catching full-blown good-natured hair-raising high-pitched high-ranking in-law jaw-dropping know-it-all laid-back like-minded made-up mind-blowing '
      'mind-boggling must-have off-putting open-minded open-ended passer-by pitch-black red-handed red-hot self-control self-defense self-discipline self-esteem '
      'self-help self-interest self-made self-portrait self-respect self-sacrifice self-taught short-sighted so-and-so split-second stand-in stuck-up thought-provoking '
      'tip-off two-faced unheard-of walkie-talkie well-informed year-round brother-in-arms good-for-nothing tear-jerking smart-ass fifty-fifty chain-link habit-forming',
  'C1': 'avant-garde bare-bones by-product close-knit counter-attack far-fetched far-sighted go-between half-witted ill-mannered ill-tempered jam-packed jet-black '
      'mock-up nitty-gritty over-the-counter passive-aggressive post-apocalyptic run-of-the-mill self-assured self-centered self-determination self-righteous thin-skinned '
      'top-notch topsy-turvy whistle-blower willy-nilly witch-hunt hunky-dory life-form half-baked',
};

/// Tireli kelime -> tahmini seviye ('self-esteem' -> 'B2').
final Map<String, String> compounds = {
  for (final e in _byLevel.entries)
    for (final w in e.value.split(RegExp(r'\s+')))
      if (w.isNotEmpty) w: e.key,
};
