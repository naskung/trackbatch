import 'dart:math' as math;

class ResultPage<T> {
  const ResultPage._({
    required this.items,
    required this.index,
    required this.count,
    required this.total,
  });

  factory ResultPage.of(List<T> all, int wanted, {int size = defaultSize}) {
    final count = math.max(1, (all.length / size).ceil());
    final index = wanted.clamp(0, count - 1);
    return ResultPage._(
      items: all.skip(index * size).take(size).toList(),
      index: index,
      count: count,
      total: all.length,
    );
  }

  static const defaultSize = 25;

  final List<T> items;
  final int index;
  final int count;
  final int total;

  bool get isSplit => count > 1;

  int get to => index == count - 1 ? total : (index + 1) * items.length;

  int get from => total == 0 ? 0 : to - items.length + 1;
}
