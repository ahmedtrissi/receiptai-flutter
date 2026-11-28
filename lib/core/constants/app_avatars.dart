class AppAvatars {
  // Avatar keys — stored in DB, mapped to emoji locally
  static const List<Map<String, String>> avatars = [
    // Animals
    {'key': 'cat',        'emoji': '🐱', 'label': 'Chat'},
    {'key': 'dog',        'emoji': '🐶', 'label': 'Chien'},
    {'key': 'fox',        'emoji': '🦊', 'label': 'Renard'},
    {'key': 'bear',       'emoji': '🐻', 'label': 'Ours'},
    {'key': 'panda',      'emoji': '🐼', 'label': 'Panda'},
    {'key': 'lion',       'emoji': '🦁', 'label': 'Lion'},
    {'key': 'tiger',      'emoji': '🐯', 'label': 'Tigre'},
    {'key': 'wolf',       'emoji': '🐺', 'label': 'Loup'},
    {'key': 'rabbit',     'emoji': '🐰', 'label': 'Lapin'},
    {'key': 'frog',       'emoji': '🐸', 'label': 'Grenouille'},
    {'key': 'penguin',    'emoji': '🐧', 'label': 'Pingouin'},
    {'key': 'koala',      'emoji': '🐨', 'label': 'Koala'},
    // Space & cool
    {'key': 'astronaut',  'emoji': '👨‍🚀', 'label': 'Astronaute'},
    {'key': 'robot',      'emoji': '🤖', 'label': 'Robot'},
    {'key': 'alien',      'emoji': '👽', 'label': 'Alien'},
    {'key': 'ninja',      'emoji': '🥷', 'label': 'Ninja'},
    // Fun
    {'key': 'wizard',     'emoji': '🧙', 'label': 'Magicien'},
    {'key': 'pirate',     'emoji': '🏴‍☠️', 'label': 'Pirate'},
    {'key': 'ghost',      'emoji': '👻', 'label': 'Fantôme'},
    {'key': 'clown',      'emoji': '🤡', 'label': 'Clown'},
  ];

  static String getEmoji(String? key) {
    if (key == null || key.isEmpty) return '😊';
    final found = avatars.firstWhere(
      (a) => a['key'] == key,
      orElse: () => {'emoji': '😊'},
    );
    return found['emoji'] ?? '😊';
  }

  static String defaultKey = 'cat';
}