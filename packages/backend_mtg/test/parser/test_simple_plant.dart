import 'mtg_fixture_test_helper.dart';

void main() {
  expectMtgFixture(
    filename: 'simple_plant.mtg',
    classSymbols: ['\$', 'Individual', 'Axis', 'Internode', 'Leaf'],
    descriptionCount: 2,
    featureCount: 5,
    nodeCount: 7,
    firstEntityCode: '/Scene0',
  );
}
