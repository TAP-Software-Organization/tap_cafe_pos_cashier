import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/data_changes.dart';

/// Касса — один экран на много разделов, и разделы не пересоздаются: пока
/// запись не объявляла, что тронула, соседний список показывал вчерашнее
/// (Расул, 21 дек 2026).
void main() {
  final bus = DataChanges.instance;

  tearDown(bus.reset);

  test('кто слушает тему, тот слышит её изменение', () {
    var heard = 0;
    final fresh = bus.on(const [DataTopic.suppliers]);
    fresh.addListener(() => heard++);

    bus.changed(DataTopic.suppliers);
    expect(heard, 1);

    bus.changed(DataTopic.suppliers);
    expect(heard, 2);
  });

  test('чужая тема не будит', () {
    var heard = 0;
    bus.on(const [DataTopic.suppliers]).addListener(() => heard++);

    bus.changed(DataTopic.recipes);
    bus.changed(DataTopic.stock);

    expect(heard, 0);
  });

  test('подписка на несколько тем будит от любой из них', () {
    var heard = 0;
    bus
        .on(const [DataTopic.recipes, DataTopic.stock, DataTopic.products])
        .addListener(() => heard++);

    bus.changed(DataTopic.recipes);
    bus.changed(DataTopic.stock);
    bus.changed(DataTopic.products);

    expect(heard, 3);
  });

  test('приход объявляет и остатки, и цены — одним вызовом', () {
    var heard = 0;
    bus.on(const [DataTopic.stock]).addListener(() => heard++);

    bus.allChanged(const [DataTopic.products, DataTopic.stock]);

    expect(heard, 1);
  });

  test('снятый слушатель молчит', () {
    var heard = 0;
    void listener() => heard++;
    final fresh = bus.on(const [DataTopic.places]);
    fresh.addListener(listener);
    fresh.removeListener(listener);

    bus.changed(DataTopic.places);

    expect(heard, 0);
  });
}
