import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'mtg5.mtg',
    classSymbols: ['\$', 'P', 'A', 'E'],
    descriptionCount: 4,
    featureCount: 2,
    nodeCount: 18,
    firstEntityCode: '/P1',
  );
}
