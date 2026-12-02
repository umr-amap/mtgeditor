import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'monopodial_plant.mtg',
    classSymbols: ['\$', 'P', 'A', 'U', 'E'],
    descriptionCount: 4,
    featureCount: 1,
    nodeCount: 23,
    firstEntityCode: '/P1/A1/U1',
  );
}
