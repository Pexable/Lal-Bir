/// ===== EDIT ME =====
/// Paste your own storyline here. No game code needs to change.
/// Each beat = one dialogue box. Level indexes start at 0 (Level 1 = 0).
class StoryBeat {
  final String speaker;
  final String text;
  const StoryBeat(this.speaker, this.text);
}

class StoryData {
  /// Shown once before Level 1 when pressing "খেলা শুরু".
  static const intro = <StoryBeat>[
    StoryBeat('কথক', 'এখানে আপনার গল্পের ভূমিকা লিখুন। (Placeholder intro)'),
    StoryBeat('লাল বীর', 'আমি লাল বীর! সবুজ কাপড়ের ফিতা আমার সাহসের চিহ্ন।'),
  ];

  /// Shown before each level.
  static const _pre = <int, List<StoryBeat>>{
    0: [StoryBeat('কথক', 'লেভেল ১ এর আগের গল্প এখানে লিখুন।')],
    1: [StoryBeat('কথক', 'লেভেল ২ এর আগের গল্প এখানে লিখুন।')],
    2: [StoryBeat('কথক', 'লেভেল ৩ এর আগের গল্প এখানে লিখুন।')],
    3: [StoryBeat('কথক', 'লেভেল ৪ এর আগের গল্প এখানে লিখুন।')],
    4: [StoryBeat('কালো মহাগোলক', 'এখানে বসের সংলাপ লিখুন!')],
  };

  /// Shown after each level is completed.
  static const _post = <int, List<StoryBeat>>{
    0: [StoryBeat('লাল বীর', 'লেভেল ১ শেষ! (post-level placeholder)')],
    4: [StoryBeat('কথক', 'বিজয়! এখানে গল্পের সমাপ্তি লিখুন।')],
  };

  static List<StoryBeat> pre(int i) => _pre[i] ?? const [];
  static List<StoryBeat> post(int i) => _post[i] ?? const [];
  static const ending = <StoryBeat>[
    StoryBeat('কথক', 'ধন্যবাদ খেলার জন্য! (final ending placeholder)'),
  ];
}
