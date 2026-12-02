import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test8_boutdenoylum2.mtg',
    classSymbols: ['\$', 'P', 'A', 'S', 'U'],
    descriptionCount: 4,
    featureCount: 18,
    nodeCount: 262,
    firstEntityCode: '/P1',
  );
}
