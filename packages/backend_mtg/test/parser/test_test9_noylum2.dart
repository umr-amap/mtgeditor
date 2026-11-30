import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test9_noylum2.mtg',
    classSymbols: ['\$', 'P', 'A', 'S', 'U'],
    descriptionCount: 4,
    featureCount: 18,
    nodeCount: 8303,
    firstEntityCode: '/P1',
  );
}
