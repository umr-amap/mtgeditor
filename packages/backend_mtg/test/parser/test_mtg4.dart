import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'mtg4.mtg',
    classSymbols: ['\$', 'P', 'A', 'E'],
    descriptionCount: 4,
    featureCount: 2,
    nodeCount: 45,
    firstEntityCode: '/P1/A1',
  );
}
