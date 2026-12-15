import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/search_match.dart';

/// Поиск по складу и меню (Расул, 16 дек 2026): «как минимум чтобы он находил
/// товары на русском, даже если я пишу на латинице».
void main() {
  bool hit(String query, String name) => searchHit(query, [name]);

  group('латиница находит русское', () {
    test('транслит так, как его пишут в жизни', () {
      expect(hit('chaykovskaya', 'Чайковская'), isTrue);
      expect(hit('caykovskaya', 'Чайковская'), isTrue);
      expect(hit('shaurma', 'Шаурма'), isTrue);
      expect(hit('saurma', 'Шаурма'), isTrue);
      expect(hit('kartoshka', 'Картошка'), isTrue);
      expect(hit('kartoska', 'Картошка'), isTrue);
      expect(hit('pivo', 'Пиво'), isTrue);
      expect(hit('tvorog', 'Творог'), isTrue);
      expect(hit('yaytso', 'Яйцо'), isTrue);
      expect(hit('yaso', 'Яйцо'), isFalse);
    });

    test('«к» пишут и через c, и через k', () {
      expect(hit('cola', 'Кока-кола'), isTrue);
      expect(hit('kola', 'Кока-кола'), isTrue);
      expect(hit('coca', 'Кока-кола'), isTrue);
      expect(hit('kuritsa', 'Курица'), isTrue);
      expect(hit('kurica', 'Курица'), isTrue);
    });

    test('ж, х, ц и щ в любом написании', () {
      expect(hit('jarkoye', 'Жаркое'), isTrue);
      expect(hit('zharkoe', 'Жаркое'), isTrue);
      expect(hit('hleb', 'Хлеб'), isTrue);
      expect(hit('khleb', 'Хлеб'), isTrue);
      expect(hit('sahar', 'Сахар'), isTrue);
      expect(hit('borsch', 'Борщ'), isTrue);
      expect(hit('borsh', 'Борщ'), isTrue);
      expect(hit('pizza', 'Пицца'), isTrue);
      expect(hit('pitsa', 'Пицца'), isTrue);
    });

    test('кириллицей тоже ищут', () {
      expect(hit('кола', 'Кока-кола 0,5'), isTrue);
      expect(hit('ЧАЙ', 'Чай в чайнике'), isTrue);
      expect(hit('milk', 'Milk'), isTrue);
    });
  });

  group('разумные мелочи', () {
    test('дефис, пробел и запятая в числе не мешают', () {
      expect(hit('кока кола', 'Кока-кола'), isTrue);
      expect(hit('0.5', 'Кока-кола 0,5'), isTrue);
      expect(hit('05', 'Кока-кола 0,5'), isTrue);
    });

    test('слова ищутся в любом порядке', () {
      expect(hit('кола кока', 'Кока-кола 0,5'), isTrue);
      expect(hit('05 kola', 'Кока-кола 0,5'), isTrue);
      expect(hit('kola 0,7', 'Кока-кола 0,5'), isFalse);
    });

    test('пустой запрос ничего не отсекает', () {
      expect(hit('', 'Что угодно'), isTrue);
      expect(hit('   ', 'Что угодно'), isTrue);
    });

    test('ищет по всем языкам позиции сразу', () {
      expect(searchHit('moloko', ['Milk', 'Молоко', 'Süýt']), isTrue);
      expect(searchHit('milk', ['Milk', 'Молоко', 'Süýt']), isTrue);
      expect(searchHit('suyt', ['Milk', 'Молоко', 'Süýt']), isTrue);
      expect(searchHit('smetana', ['Milk', 'Молоко', 'Süýt']), isFalse);
    });

    test('пустые имена не ломают и не находят', () {
      expect(searchHit('milk', [null, '']), isFalse);
      expect(searchHit('milk', [null, 'Milk']), isTrue);
    });

    test('чужое слово не находится', () {
      expect(hit('vodka', 'Коньяк'), isFalse);
      expect(hit('кетчуп', 'Майонез'), isFalse);
    });

    test('опечатку не прощает — это не исправление ошибок', () {
      expect(hit('ketchub', 'Кетчуп'), isFalse);
    });
  });
}
