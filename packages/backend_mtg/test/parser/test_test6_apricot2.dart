import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test6_apricot2.mtg',
    classSymbols: ['\$', 'P', 'T', 'B', 'U', 'L'],
    descriptionCount: 5,
    featureCount: 18,
    nodeCount: 87,
    firstEntityCode: '/P1',
  );
}
