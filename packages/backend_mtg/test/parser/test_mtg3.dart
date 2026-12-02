import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'mtg3.mtg',
    classSymbols: ['\$', 'A', 'B', 'C'],
    descriptionCount: 5,
    featureCount: 2,
    nodeCount: 12,
    firstEntityCode: '/A1',
  );
}
