import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test10_agraf.mtg',
    classSymbols: ['\$', 'P', 'B', 'U', 'W', 'D', 'E', 'F'],
    descriptionCount: 8,
    featureCount: 14,
    nodeCount: 1103,
    firstEntityCode: '/P1',
  );
}
