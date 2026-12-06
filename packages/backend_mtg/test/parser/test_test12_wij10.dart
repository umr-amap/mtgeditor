import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'test12_wij10.mtg',
    classSymbols: ['\$', 'P', 'A', 'U', 'I', 'E', 'C', 'B'],
    descriptionCount: 9,
    featureCount: 5,
    nodeCount: 179,
    firstEntityCode: '/P1',
  );
}
