import 'package:liquid_prism_example/data/contacts.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/data/replies.dart';

/// The conversations the app opens with, relative to [now].
List<Conversation> seedConversations(DateTime now) {
  var serial = 0;
  Contact contact(String id) => contacts.firstWhere((c) => c.id == id);
  Conversation thread(
    String id,
    Duration ago,
    List<(Sender, String)> lines, {
    bool pinned = false,
    bool muted = false,
    bool unread = false,
  }) {
    final start = now.subtract(ago);
    return Conversation(
      id: id,
      contact: contact(id),
      pinned: pinned,
      muted: muted,
      unread: unread,
      messages: [
        for (final (index, (sender, text)) in lines.indexed)
          Message(
            id: 'seed-${serial++}',
            sender: sender,
            text: text,
            time: start.subtract(Duration(minutes: (lines.length - index) * 3)),
          ),
      ],
    );
  }

  return [
    thread('prism', const Duration(minutes: 4), [
      (Sender.me, 'How does glass bend light?'),
      (Sender.assistant, cannedReplies[1].versions.first),
    ], pinned: true),
    thread(
      'maya',
      const Duration(minutes: 12),
      [
        (
          Sender.them,
          'The ferry was a good call. Best view of the bridge yet.',
        ),
        (Sender.me, 'Told you! Did you get the fog rolling in?'),
        (
          Sender.them,
          'Whole roll of it. I’m dropping the film off tomorrow morning.',
        ),
        (Sender.me, 'Save me the one with the gulls.'),
        (Sender.them, 'Already set aside. It’s going on your fridge.'),
        (Sender.me, 'Dinner this week? I owe you for the tickets.'),
        (
          Sender.them,
          'Thursday works. That noodle place by the pier, if we can get in.',
        ),
        (Sender.me, 'I’ll book it for seven.'),
        (Sender.them, 'Are we still on for the market on Saturday?'),
        (Sender.me, 'Yes! Nine at the north gate?'),
        (
          Sender.them,
          'Perfect. I’ll bring the tote bags and you bring the coffee ☕️',
        ),
      ],
      pinned: true,
      unread: true,
    ),
    thread('leo', const Duration(hours: 1, minutes: 5), [
      (Sender.me, 'Did the prints come back from the lab?'),
      (
        Sender.them,
        'They did, and the ones from the coast are unreal. The blues '
            'came out exactly like we hoped.',
      ),
    ], pinned: true),
    thread('hikes', const Duration(hours: 2, minutes: 40), [
      (Sender.them, 'Forecast says clear skies on Sunday.'),
      (Sender.them, 'Ridge loop or the lake trail? Vote by tonight 🥾'),
    ], unread: true),
    thread('ines', const Duration(hours: 5), [
      (Sender.them, 'Sending you the floor plan now.'),
      (Sender.me, 'Got it. The light in that corner room is lovely.'),
    ]),
    thread('sam', const Duration(hours: 9), [
      (
        Sender.them,
        'Rescheduled the dentist to Thursday. Can you take the dog out at '
            'lunch?',
      ),
    ], unread: true),
    thread('noor', const Duration(days: 1, hours: 2), [
      (Sender.me, 'Thank you for dinner, it was wonderful.'),
      (Sender.them, 'Anytime! Next time we’re making the dumplings together.'),
    ]),
    thread('theo', const Duration(days: 1, hours: 7), [
      (
        Sender.them,
        'The workshop slides are in the shared folder. Let me know if '
            'anything needs another pass.',
      ),
    ], muted: true),
    thread('aiko', const Duration(days: 2, hours: 3), [
      (Sender.them, 'I finally finished the scarf!'),
      (Sender.me, 'Photos or it didn’t happen 😄'),
    ]),
    thread('ravi', const Duration(days: 3), [
      (Sender.them, 'Booked the court for 7. Bring the good racquet.'),
    ]),
    thread('hazel', const Duration(days: 5), [
      (
        Sender.them,
        'Here’s the playlist from the drive. Track six is the one I could '
            'not stop humming.',
      ),
    ]),
    thread('oscar', const Duration(days: 9), [
      (Sender.me, 'Congratulations on the new job!'),
      (Sender.them, 'Thank you! Still pinching myself.'),
    ], muted: true),
    thread('june', const Duration(days: 16), [
      (Sender.them, 'Found your umbrella in my car. Coffee this week?'),
    ]),
  ];
}
