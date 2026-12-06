import 'package:liquid_prism_example/data/models.dart';

/// The simulated assistant.
const prism = Contact(id: 'prism', name: 'Prism', hue: 250, assistant: true);

/// Everyone in the address book, the assistant first.
const List<Contact> contacts = [
  prism,
  Contact(
    id: 'maya',
    name: 'Maya Okafor',
    hue: 28,
    avatar: 'assets/avatars/cat.jpg',
  ),
  Contact(
    id: 'leo',
    name: 'Leo Brandt',
    hue: 18,
    avatar: 'assets/avatars/tiger.jpg',
  ),
  Contact(
    id: 'ines',
    name: 'Inês Duarte',
    hue: 340,
    avatar: 'assets/avatars/flamingo.jpg',
  ),
  Contact(
    id: 'sam',
    name: 'Sam Whitaker',
    hue: 32,
    avatar: 'assets/avatars/dog.jpg',
  ),
  Contact(
    id: 'noor',
    name: 'Noor Haddad',
    hue: 40,
    avatar: 'assets/avatars/owl.jpg',
  ),
  Contact(id: 'hikes', name: 'Weekend Hikes', hue: 140),
  Contact(
    id: 'theo',
    name: 'Theo Laurent',
    hue: 24,
    avatar: 'assets/avatars/horse.jpg',
  ),
  Contact(
    id: 'aiko',
    name: 'Aiko Tanaka',
    hue: 110,
    avatar: 'assets/avatars/parrot.jpg',
  ),
  Contact(
    id: 'ravi',
    name: 'Ravi Menon',
    hue: 36,
    avatar: 'assets/avatars/lioness.jpg',
  ),
  Contact(
    id: 'hazel',
    name: 'Hazel Park',
    hue: 0,
    avatar: 'assets/avatars/zebra.jpg',
  ),
  Contact(
    id: 'oscar',
    name: 'Oscar Lindqvist',
    hue: 20,
    avatar: 'assets/avatars/orangutan.jpg',
  ),
  Contact(
    id: 'june',
    name: 'June Alvarez',
    hue: 200,
    avatar: 'assets/avatars/grey-cat.jpg',
  ),
];
