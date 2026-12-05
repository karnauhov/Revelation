import 'package:flutter/foundation.dart';

import 'page_word.dart';
import 'verse.dart';

class Page {
  final String name;
  final String content;
  final String image;
  final List<PageWord> words;
  final List<Verse> verses;

  Page({
    required this.name,
    required this.content,
    required this.image,
    this.words = const [],
    this.verses = const [],
  });

  /// Order for word navigation. Word indexes stay stable for links and overlays.
  late final List<int> wordReadingOrder = _buildWordReadingOrder();

  List<int> _buildWordReadingOrder() {
    final order = List.generate(words.length, (index) => index);
    for (final verse in verses) {
      final indexes = verse.wordIndexes
          .where((index) => index >= 0 && index < words.length)
          .toSet();
      final numericOrder = indexes.toList()..sort();
      if (listEquals(numericOrder, indexes.toList())) continue;

      // Bring appended manuscript additions into the verse at its first word.
      final start = order.indexWhere(indexes.contains);
      order.removeWhere(indexes.contains);
      order.insertAll(start, indexes);
    }
    return List.unmodifiable(order);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Page &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          content == other.content &&
          image == other.image;

  @override
  int get hashCode => name.hashCode ^ content.hashCode ^ image.hashCode;
}
