import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test7.mtg',
    classSymbols: ['\$', 'P', 'B', 'U', 'W', 'D', 'E'],
    descriptionCount: 8,
    featureCount: 14,
    nodeCount: 10,
    firstEntityCode: '/P1',
  );
}
