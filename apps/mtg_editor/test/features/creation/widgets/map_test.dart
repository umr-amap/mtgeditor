import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/creation/widgets/map.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  testWidgets('affiche la carte et le marqueur à la position initiale', (
    tester,
  ) async {
    const paris = LatLng(48.8566, 2.3522);

    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MapScreen(position: paris)),
        ),
      );
      await tester.pumpAndSettle();
    });

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.location_pin), findsOneWidget);
  });

  testWidgets('met à jour le marqueur quand la position change', (
    tester,
  ) async {
    const paris = LatLng(48.8566, 2.3522);
    const montpellier = LatLng(43.6108, 3.8767);

    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MapScreen(position: paris)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MapScreen(position: montpellier)),
        ),
      );
      await tester.pumpAndSettle();
    });

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(markerLayer.markers, hasLength(1));
    expect(markerLayer.markers.first.point, montpellier);
  });
}