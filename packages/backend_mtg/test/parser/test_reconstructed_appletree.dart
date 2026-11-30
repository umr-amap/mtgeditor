import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'reconstructed_appletree.mtg',
    classSymbols: ['\$', 'P', 'B', 'S'],
    descriptionCount: 6,
    featureCount: 3,
    nodeCount: 454,
    firstEntityCode: '/P1',
  );
}
