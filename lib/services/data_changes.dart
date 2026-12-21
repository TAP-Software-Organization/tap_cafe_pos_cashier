import 'package:flutter/foundation.dart';

/// Что в кассе только что изменилось.
///
/// Касса — один экран на много разделов, и разделы эти не пересоздаются при
/// переключении: открытый однажды список живёт, пока жива касса. Оттого и
/// выходило, что справочник правят в одном месте, а в другом месте всё ещё
/// вчерашние цифры: новый поставщик не виден в приходе, фудкост не слышал об
/// изменённой техкарте (Расул, 21 дек 2026). Лечили это, обновляя экран
/// руками, — а на Windows и потянуть-то было нечем.
///
/// Поэтому запись объявляет, что она тронула, а тот, кто это показывает,
/// слушает и перечитывает сам. Объявляет всегда пишущая сторона —
/// [StockApiService] и такие же сервисы, — а не экран: экранов у одних и тех
/// же данных много, и помнить про всех них никто не обязан.
enum DataTopic {
  /// Справочник поставщиков.
  suppliers,

  /// Места хранения.
  places,

  /// Категории складских позиций.
  categories,

  /// Сам справочник позиций: имя, единицы, что выведено из обращения.
  products,

  /// Техкарты. От них считается фудкост.
  recipes,

  /// Остатки и движения. Приход меняет среднюю цену, а с ней и фудкост.
  stock,
}

/// Громкоговоритель кассы: «тронули то-то».
class DataChanges {
  DataChanges._();

  static final DataChanges instance = DataChanges._();

  final _topics = <DataTopic, ValueNotifier<int>>{};

  ValueNotifier<int> _of(DataTopic topic) =>
      _topics.putIfAbsent(topic, () => ValueNotifier<int>(0));

  /// Объявить, что [topic] изменилась. Зовут после удачной записи, не до неё:
  /// отказ бокса ничего не менял, и перечитывать нечего.
  void changed(DataTopic topic) => _of(topic).value++;

  /// Несколько тем разом — приход трогает и остатки, и цены.
  void allChanged(Iterable<DataTopic> topics) => topics.forEach(changed);

  /// На что подписаться, чтобы перечитать своё. Слушателя снимают в dispose.
  Listenable on(List<DataTopic> topics) =>
      Listenable.merge([for (final topic in topics) _of(topic)]);

  /// Для тестов: забыть всё, что объявляли.
  @visibleForTesting
  void reset() {
    for (final notifier in _topics.values) {
      notifier.dispose();
    }
    _topics.clear();
  }
}
