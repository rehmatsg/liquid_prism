/// A canned assistant answer for prompts that mention any of [keywords].
///
/// Replies use a small markup: `# ` and `## ` start headings, `- ` and
/// `1. ` start list items, and `**text**` is bold.
class CannedReply {
  /// Creates a reply with its alternative wordings.
  const new(this.keywords, this.versions);

  /// Lower-case words that select this reply.
  final List<String> keywords;

  /// The wordings, used in turn when a reply is regenerated.
  final List<String> versions;
}

/// Prompts offered on an empty assistant chat.
const suggestions = [
  'Plan a weekend in Lisbon',
  'How does glass bend light?',
  'A quick dinner for two',
  'Help me say no, kindly',
];

/// Everything the assistant knows how to say.
const cannedReplies = [
  CannedReply(
    ['lisbon', 'weekend', 'trip', 'travel', 'plan'],
    [
      '# Two easy days in Lisbon\n'
          'Lisbon rewards a slow pace. Stay in Baixa or Príncipe Real so most '
          'of the city is a walk or a short tram ride away.\n'
          '## Saturday\n'
          '- **Morning:** Coffee and a pastel de nata, then wander the Alfama '
          'before the tour groups arrive.\n'
          '- **Afternoon:** Ride tram 28 up to Graça and watch the city from '
          'the Miradouro da Senhora do Monte.\n'
          '- **Evening:** Dinner in Bairro Alto, then follow the music.\n'
          '## Sunday\n'
          '- **Morning:** Take the train to Belém for the monastery and the '
          'riverside walk.\n'
          '- **Afternoon:** Browse LX Factory for books, prints and lunch.\n'
          '- **Sunset:** End at the Miradouro de Santa Catarina.\n'
          'Pack shoes with grip. The hills are steep and the stone '
          'pavements are polished smooth.',
      '# Lisbon at a gentle pace\n'
          'Pick one neighbourhood each half day and let the rest happen.\n'
          '1. **Alfama:** Narrow lanes, laundry lines and fado drifting out '
          'of doorways.\n'
          '2. **Belém:** Riverside gardens, the monastery and the tower.\n'
          '3. **Príncipe Real:** Shady squares, design shops and a good long '
          'lunch.\n'
          '4. **Cais do Sodré:** The market hall for dinner, then the '
          'waterfront.\n'
          'A 24-hour transit card covers trams, funiculars and the train to '
          'Belém.',
    ],
  ),
  CannedReply(
    ['glass', 'light', 'refraction', 'refract', 'bend', 'lens'],
    [
      '# Why glass bends light\n'
          'Light slows down when it enters glass, to about two thirds of its '
          'speed in air. When it meets the surface at an angle, one side of '
          'the beam slows first, so the whole beam turns.\n'
          '## What you see\n'
          '- **Refraction:** Edges that curve bend the light most, which is '
          'why the rim of a glass button warps what is behind it.\n'
          '- **Dispersion:** Blue slows a little more than red, so a strong '
          'bend splits white light into a faint rainbow.\n'
          '- **Reflection:** A small share of light bounces off instead, '
          'giving glass its bright highlights.\n'
          'Liquid glass interfaces fake all three with a shader that reads '
          'the screen behind each surface.',
      '# Light, slowed down\n'
          'Think of a line of people walking from pavement onto sand. Whoever '
          'reaches the sand first slows down, and the line swings around.\n'
          '- **Thicker edges** turn the line more, so curved rims distort '
          'the most.\n'
          '- **Colours** slow by slightly different amounts, so the edge '
          'shows a thin spectrum.\n'
          '- **Flat centres** barely bend at all, which keeps the middle of '
          'a lens clear.',
    ],
  ),
  CannedReply(
    ['dinner', 'recipe', 'cook', 'eat', 'food', 'lunch'],
    [
      '# Lemon and herb orzo for two\n'
          'Ready in about 20 minutes, with one pan to wash.\n'
          '## You will need\n'
          '- 1 cup orzo and 2 cups stock\n'
          '- 1 lemon, zest and juice\n'
          '- A handful of peas, spinach or both\n'
          '- Parmesan, butter and plenty of black pepper\n'
          '## Method\n'
          '1. **Toast** the orzo in butter for two minutes.\n'
          '2. **Simmer** it in the stock, stirring now and then, until '
          'creamy.\n'
          '3. **Finish** with the greens, lemon and cheese off the heat.\n'
          'Taste before serving. A little more lemon usually helps.',
    ],
  ),
  CannedReply(
    ['no', 'decline', 'kindly', 'say', 'write', 'email', 'reply'],
    [
      '# A kind way to say no\n'
          'Keep it short, warm and clear. You do not need to over-explain.\n'
          '## A message you could send\n'
          'Thank you so much for thinking of me. I can’t take this on right '
          'now, and I would rather say so than do it half-heartedly. I hope '
          'it goes brilliantly, and I would love to hear how it turns out.\n'
          '## Why it works\n'
          '- **Gratitude first** shows you value the ask.\n'
          '- **A clear no** saves both of you from guessing.\n'
          '- **A warm close** keeps the door open.',
    ],
  ),
  CannedReply(
    ['focus', 'routine', 'morning', 'productive', 'habit', 'sleep'],
    [
      '# A calmer morning\n'
          'Small, repeatable steps beat an ambitious plan you abandon by '
          'Wednesday.\n'
          '- **Light first:** Open the curtains or step outside for five '
          'minutes.\n'
          '- **One glass of water** before coffee.\n'
          '- **Pick a single task** that would make the day feel worthwhile, '
          'and start it before opening messages.\n'
          '- **Leave the phone** in another room until you have done it.\n'
          'Try it for a week, then keep whatever actually stuck.',
    ],
  ),
];

/// The answer for prompts that match nothing in [cannedReplies].
const fallbackReply = CannedReply([], [
  '# Here is how I would approach it\n'
      'Start by deciding what a good outcome looks like, then work '
      'backwards.\n'
      '- **Define the goal** in one sentence.\n'
      '- **List what you already have**, so you only solve what is '
      'missing.\n'
      '- **Take the smallest next step** today and see what you learn.\n'
      'Tell me a little more and I can make this specific.',
  'Happy to help. The quickest way forward is usually to write the '
      'question down in one plain sentence, note what you have tried, and '
      'pick one small step to take next. Tell me more and I will fill in '
      'the details.',
]);

/// Short replies people send back in a demo conversation.
const personReplies = [
  'Sounds perfect, see you then!',
  'Ha, yes. Exactly what I was thinking.',
  'Give me ten minutes and I’ll call you.',
  'Love that. Send me the details?',
  'On my way 🚲',
  'Thank you, that really helps.',
];

/// Picks the canned reply for [prompt].
CannedReply replyFor(String prompt) {
  final words = prompt
      .toLowerCase()
      .split(RegExp(r'[^a-zà-ÿ]+'))
      .where((word) => word.isNotEmpty)
      .toSet();
  for (final reply in cannedReplies) {
    if (reply.keywords.any(words.contains)) return reply;
  }
  return fallbackReply;
}
