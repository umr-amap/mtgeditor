import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'mtg_dynamic.mtg',
    classSymbols: [
      '\$',
      'f',
      'b',
      'L',
      'M',
      'S',
      'I',
      'J',
      'U',
      'W',
      'C',
      'E',
      'F'
    ],
    descriptionCount: 20,
    featureCount: 20,
    nodeCount: 75,
    firstEntityCode: '/b105',
  );
}
