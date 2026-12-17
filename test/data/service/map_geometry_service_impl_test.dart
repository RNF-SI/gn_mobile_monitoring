import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/service/map_geometry_service_impl.dart';
import 'package:gn_mobile_monitoring/domain/service/map_geometry_service.dart';
import 'package:latlong2/latlong.dart';

void main() {
  late MapGeometryService service;

  setUp(() {
    service = const MapGeometryServiceImpl();
  });

  group('MapGeometryService', () {
    group('calculateCentroid', () {
      test('should return (0, 0) for empty list', () {
        final result = service.calculateCentroid([]);
        expect(result.latitude, 0);
        expect(result.longitude, 0);
      });

      test('should return the point itself for single point', () {
        final point = const LatLng(48.85, 2.35);
        final result = service.calculateCentroid([point]);
        expect(result.latitude, 48.85);
        expect(result.longitude, 2.35);
      });

      test('should calculate centroid for multiple points', () {
        final points = [
          const LatLng(0, 0),
          const LatLng(0, 10),
          const LatLng(10, 10),
          const LatLng(10, 0),
        ];
        final result = service.calculateCentroid(points);
        expect(result.latitude, 5.0);
        expect(result.longitude, 5.0);
      });

      test('should calculate centroid for triangle', () {
        final points = [
          const LatLng(0, 0),
          const LatLng(3, 0),
          const LatLng(0, 3),
        ];
        final result = service.calculateCentroid(points);
        expect(result.latitude, 1.0);
        expect(result.longitude, 1.0);
      });
    });

    group('computeBounds', () {
      test('should return null for empty list', () {
        final result = service.computeBounds([]);
        expect(result, isNull);
      });

      test('should return correct bounds for multiple points', () {
        final points = [
          const LatLng(10, 20),
          const LatLng(30, 40),
          const LatLng(15, 25),
        ];
        final result = service.computeBounds(points);
        expect(result, isNotNull);
        expect(result!.southWest.latitude, 10);
        expect(result.southWest.longitude, 20);
        expect(result.northEast.latitude, 30);
        expect(result.northEast.longitude, 40);
      });

      test('should return same point as bounds for single point', () {
        final points = [const LatLng(48.85, 2.35)];
        final result = service.computeBounds(points);
        expect(result, isNotNull);
        expect(result!.southWest.latitude, 48.85);
        expect(result.southWest.longitude, 2.35);
        expect(result.northEast.latitude, 48.85);
        expect(result.northEast.longitude, 2.35);
      });
    });

    group('isPointInPolygon', () {
      final squarePolygon = [
        const LatLng(0, 0),
        const LatLng(0, 10),
        const LatLng(10, 10),
        const LatLng(10, 0),
      ];

      test('should return true for point inside polygon', () {
        final point = const LatLng(5, 5);
        final result = service.isPointInPolygon(point, squarePolygon);
        expect(result, isTrue);
      });

      test('should return false for point outside polygon', () {
        final point = const LatLng(15, 15);
        final result = service.isPointInPolygon(point, squarePolygon);
        expect(result, isFalse);
      });

      test('should return false for point clearly outside', () {
        final point = const LatLng(-5, -5);
        final result = service.isPointInPolygon(point, squarePolygon);
        expect(result, isFalse);
      });

      test('should return false for polygon with less than 3 points', () {
        final point = const LatLng(5, 5);
        final invalidPolygon = [
          const LatLng(0, 0),
          const LatLng(10, 10),
        ];
        final result = service.isPointInPolygon(point, invalidPolygon);
        expect(result, isFalse);
      });

      test('should handle concave polygon', () {
        // L-shaped polygon
        final concavePolygon = [
          const LatLng(0, 0),
          const LatLng(0, 10),
          const LatLng(5, 10),
          const LatLng(5, 5),
          const LatLng(10, 5),
          const LatLng(10, 0),
        ];

        // Point inside the L
        expect(service.isPointInPolygon(const LatLng(2, 2), concavePolygon), isTrue);
        // Point in the "cut-out" area
        expect(service.isPointInPolygon(const LatLng(7, 7), concavePolygon), isFalse);
      });
    });

    group('isPolygonSimple', () {
      test('returns true for triangle (3 vertices)', () {
        final triangle = [
          const LatLng(0, 0),
          const LatLng(0, 10),
          const LatLng(10, 0),
        ];
        expect(service.isPolygonSimple(triangle), isTrue);
      });

      test('returns true for convex square', () {
        final square = [
          const LatLng(0, 0),
          const LatLng(0, 10),
          const LatLng(10, 10),
          const LatLng(10, 0),
        ];
        expect(service.isPolygonSimple(square), isTrue);
      });

      test('returns true for concave L-shape', () {
        final lShape = [
          const LatLng(0, 0),
          const LatLng(0, 10),
          const LatLng(5, 10),
          const LatLng(5, 5),
          const LatLng(10, 5),
          const LatLng(10, 0),
        ];
        expect(service.isPolygonSimple(lShape), isTrue);
      });

      test('returns false for bowtie / butterfly polygon', () {
        // Polygone en nœud : segments (A,B) et (C,D) se croisent.
        final bowtie = [
          const LatLng(0, 0),
          const LatLng(10, 10),
          const LatLng(10, 0),
          const LatLng(0, 10),
        ];
        expect(service.isPolygonSimple(bowtie), isFalse);
      });

      test('returns false for the real-world case reported (issue #154)', () {
        // Coordonnées exactes du polygone rejeté par PostGIS avec
        // "TopologyException: side location conflict".
        final realCase = [
          const LatLng(47.3335752910809, 5.047738959381976),
          const LatLng(47.33414313741844, 5.04715858044083),
          const LatLng(47.33380797031858, 5.046753950052315),
          const LatLng(47.33469435802259, 5.049606798650231),
        ];
        expect(service.isPolygonSimple(realCase), isFalse);
      });

      test('returns true for trivially short vertex lists', () {
        expect(service.isPolygonSimple([]), isTrue);
        expect(service.isPolygonSimple([const LatLng(0, 0)]), isTrue);
        expect(
          service.isPolygonSimple([const LatLng(0, 0), const LatLng(1, 1)]),
          isTrue,
        );
      });
    });

    group('distanceBetween', () {
      test('should return 0 for same point', () {
        final point = const LatLng(48.85, 2.35);
        final result = service.distanceBetween(point, point);
        expect(result, 0);
      });

      test('should return positive distance for different points', () {
        final point1 = const LatLng(48.85, 2.35);
        final point2 = const LatLng(48.86, 2.36);
        final result = service.distanceBetween(point1, point2);
        expect(result, greaterThan(0));
      });

      test('should be approximately correct for known distance', () {
        // Paris to Lyon is approximately 392 km
        final paris = const LatLng(48.8566, 2.3522);
        final lyon = const LatLng(45.7640, 4.8357);
        final result = service.distanceBetween(paris, lyon);
        // Check it's roughly correct (between 380 and 420 km)
        expect(result, greaterThan(380000));
        expect(result, lessThan(420000));
      });
    });

    group('distanceToLine', () {
      test('should return infinity for empty line', () {
        final point = const LatLng(5, 5);
        final result = service.distanceToLine(point, []);
        expect(result, double.infinity);
      });

      test('should return distance to single point', () {
        final point = const LatLng(5, 5);
        final linePoints = [const LatLng(0, 0)];
        final result = service.distanceToLine(point, linePoints);
        expect(result, greaterThan(0));
      });

      test('should return 0 for point on line', () {
        final point = const LatLng(5, 5);
        final linePoints = [
          const LatLng(0, 0),
          const LatLng(10, 10),
        ];
        final result = service.distanceToLine(point, linePoints);
        // Should be very close to 0 (allowing for floating point errors)
        expect(result, lessThan(1)); // Less than 1 meter
      });

      test('should calculate perpendicular distance', () {
        final point = const LatLng(5, 0);
        final linePoints = [
          const LatLng(0, 5),
          const LatLng(10, 5),
        ];
        final result = service.distanceToLine(point, linePoints);
        // Should be approximately 5 degrees in latitude (~555 km)
        expect(result, greaterThan(500000));
        expect(result, lessThan(600000));
      });
    });

    group('distanceToGeoJson', () {
      // Référence Paris (~48.8566, 2.3522).
      final userInParis = const LatLng(48.8566, 2.3522);

      test('returns null for invalid JSON', () {
        expect(service.distanceToGeoJson('not json', userInParis), isNull);
      });

      test('returns null for unsupported geometry type', () {
        const geom = '{"type":"GeometryCollection","coordinates":[]}';
        expect(service.distanceToGeoJson(geom, userInParis), isNull);
      });

      test('Point: returns distance between user and the site point', () {
        // Lyon ~45.7640, 4.8357 → ~392 km depuis Paris.
        const geom = '{"type":"Point","coordinates":[4.8357,45.7640]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, greaterThan(380000));
        expect(result, lessThan(420000));
      });

      test('LineString: returns 0 when user is on the line', () {
        // Ligne horizontale passant par Paris.
        const geom =
            '{"type":"LineString","coordinates":[[2.30,48.8566],[2.40,48.8566]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, lessThan(50)); // ~sur la ligne, <50 m
      });

      test('LineString: returns positive distance when user is off the line',
          () {
        // Ligne à ~0.1° au sud de Paris (~11 km).
        const geom =
            '{"type":"LineString","coordinates":[[2.30,48.75],[2.40,48.75]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, greaterThan(10000));
        expect(result, lessThan(15000));
      });

      test('Polygon: returns 0 when user is inside', () {
        // Polygone carré autour de Paris.
        const geom =
            '{"type":"Polygon","coordinates":[[[2.30,48.80],[2.40,48.80],[2.40,48.90],[2.30,48.90],[2.30,48.80]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, 0);
      });

      test('Polygon: returns distance to border when user is outside', () {
        // Polygone bien au sud de Paris.
        const geom =
            '{"type":"Polygon","coordinates":[[[2.30,48.50],[2.40,48.50],[2.40,48.60],[2.30,48.60],[2.30,48.50]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, greaterThan(20000));
      });

      test('MultiPolygon: returns 0 when user is inside one of the polygons',
          () {
        // Premier polygone loin, second autour de Paris.
        const geom =
            '{"type":"MultiPolygon","coordinates":[[[[0,0],[1,0],[1,1],[0,1],[0,0]]],[[[2.30,48.80],[2.40,48.80],[2.40,48.90],[2.30,48.90],[2.30,48.80]]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, 0);
      });

      test('MultiPolygon: returns min distance when user is outside all', () {
        // Deux polygones au sud et très loin. On attend la distance au plus
        // proche (celui au sud).
        const geom =
            '{"type":"MultiPolygon","coordinates":[[[[0,0],[1,0],[1,1],[0,1],[0,0]]],[[[2.30,48.50],[2.40,48.50],[2.40,48.60],[2.30,48.60],[2.30,48.50]]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        // La distance au polygone au sud est ~28 km, au polygone équatorial
        // ~5500+ km.
        expect(result!, greaterThan(20000));
        expect(result, lessThan(50000));
      });

      test('MultiPoint: returns distance to closest point', () {
        // 3 points ; le plus proche est ~10 km au sud de Paris.
        const geom =
            '{"type":"MultiPoint","coordinates":[[0,0],[4.8357,45.7640],[2.35,48.76]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, greaterThan(8000));
        expect(result, lessThan(15000));
      });

      test('MultiPoint: returns null for empty coordinates', () {
        const geom = '{"type":"MultiPoint","coordinates":[]}';
        expect(service.distanceToGeoJson(geom, userInParis), isNull);
      });

      test('MultiLineString: returns 0 when user is on one of the lines', () {
        // 2 lignes : une très loin, une passant par Paris.
        const geom =
            '{"type":"MultiLineString","coordinates":[[[0,0],[1,0]],[[2.30,48.8566],[2.40,48.8566]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, lessThan(50));
      });

      test('MultiLineString: returns min distance across segments', () {
        // 2 lignes à ~11 km et ~50 km au sud ; on attend ~11 km.
        const geom =
            '{"type":"MultiLineString","coordinates":[[[2.30,48.75],[2.40,48.75]],[[2.30,48.40],[2.40,48.40]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, isNotNull);
        expect(result!, greaterThan(10000));
        expect(result, lessThan(15000));
      });

      test('Polygon: accepts non-closed ring', () {
        // Même polygone que précédemment mais sans la répétition du premier
        // point à la fin.
        const geom =
            '{"type":"Polygon","coordinates":[[[2.30,48.80],[2.40,48.80],[2.40,48.90],[2.30,48.90]]]}';
        final result = service.distanceToGeoJson(geom, userInParis);
        expect(result, 0);
      });
    });

    group('geoJsonVertices', () {
      test('Point, LineString, Polygon (anneau extérieur)', () {
        expect(service.geoJsonVertices('{"type":"Point","coordinates":[2,45]}'),
            [const LatLng(45, 2)]);
        expect(
            service.geoJsonVertices(
                '{"type":"LineString","coordinates":[[2,45],[3,46]]}'),
            [const LatLng(45, 2), const LatLng(46, 3)]);
        expect(
            service.geoJsonVertices('{"type":"Polygon","coordinates":'
                '[[[0,0],[1,0],[1,1],[0,0]],[[0.2,0.2],[0.3,0.2],[0.2,0.3],[0.2,0.2]]]}'),
            hasLength(4));
      });

      test('Multi* : sommets de toutes les parties', () {
        expect(
            service.geoJsonVertices(
                '{"type":"MultiPoint","coordinates":[[2,45],[3,46]]}'),
            hasLength(2));
        expect(
            service.geoJsonVertices('{"type":"MultiLineString","coordinates":'
                '[[[2,45],[3,46]],[[4,47],[5,48],[6,49]]]}'),
            hasLength(5));
        expect(
            service.geoJsonVertices('{"type":"MultiPolygon","coordinates":'
                '[[[[0,0],[1,0],[1,1],[0,0]]],[[[5,5],[6,5],[6,6],[5,5]]]]}'),
            hasLength(8));
      });

      test('chaîne invalide ou type inconnu : liste vide', () {
        expect(service.geoJsonVertices('pas du json'), isEmpty);
        expect(
            service.geoJsonVertices(
                '{"type":"GeometryCollection","geometries":[]}'),
            isEmpty);
      });
    });

    group('enclosingGeoJson (position d\'une aire sans contour, #259)', () {
      const user = LatLng(45.60, 2.80);
      // Transect POPReptile de la vallée de Chaudefour, ~5 km au sud.
      const transect = '{"type":"LineString","coordinates":'
          '[[2.795,45.553],[2.800,45.555],[2.805,45.556]]}';

      test('aire sans site lisible : null', () {
        expect(service.enclosingGeoJson([]), isNull);
        expect(service.enclosingGeoJson(['pas du json']), isNull);
      });

      test('un seul site ponctuel : Point', () {
        final geom = service
            .enclosingGeoJson(['{"type":"Point","coordinates":[2.8,45.55]}']);
        expect(jsonDecode(geom!)['type'], 'Point');
        expect(service.distanceToGeoJson(geom, user), closeTo(5560, 100));
      });

      test('sites ponctuels : enveloppe convexe fermée', () {
        final geom = service.enclosingGeoJson([
          '{"type":"Point","coordinates":[2.7,45.5]}',
          '{"type":"Point","coordinates":[2.9,45.5]}',
          '{"type":"Point","coordinates":[2.8,45.7]}',
          '{"type":"Point","coordinates":[2.8,45.55]}',
        ]);
        final decoded = jsonDecode(geom!);
        expect(decoded['type'], 'Polygon');
        final ring = decoded['coordinates'][0] as List;
        expect(ring, hasLength(4)); // 3 sommets + fermeture
        expect(ring.first, ring.last);
        expect(service.distanceToGeoJson(geom, user), 0); // dedans
      });

      test('aire POPReptile dont le seul site est un transect : située', () {
        final geom = service.enclosingGeoJson([transect]);
        expect(geom, isNotNull);
        final d = service.distanceToGeoJson(geom!, user);
        expect(d, isNotNull);
        expect(d!, greaterThan(4500));
        expect(d, lessThan(5500));
      });

      test('transect à deux sommets ou points alignés : LineString', () {
        final two = service.enclosingGeoJson(
            ['{"type":"LineString","coordinates":[[2.79,45.55],[2.81,45.55]]}']);
        expect(jsonDecode(two!)['type'], 'LineString');
        final aligned = service.enclosingGeoJson([
          '{"type":"Point","coordinates":[2.0,45.0]}',
          '{"type":"Point","coordinates":[2.5,45.5]}',
          '{"type":"Point","coordinates":[3.0,46.0]}',
        ]);
        final decoded = jsonDecode(aligned!);
        expect(decoded['type'], 'LineString');
        expect(decoded['coordinates'], [
          [2.0, 45.0],
          [3.0, 46.0],
        ]);
      });

      test('sites Multi* : situés', () {
        for (final g in [
          '{"type":"MultiPoint","coordinates":[[2.795,45.553],[2.805,45.556]]}',
          '{"type":"MultiLineString","coordinates":[[[2.795,45.553],[2.805,45.556]]]}',
          '{"type":"MultiPolygon","coordinates":[[[[2.79,45.55],[2.81,45.55],[2.80,45.56],[2.79,45.55]]]]}',
        ]) {
          final geom = service.enclosingGeoJson([g]);
          expect(geom, isNotNull, reason: g);
          expect(service.distanceToGeoJson(geom!, user), greaterThan(4000),
              reason: g);
        }
      });

      test('site illisible ignoré parmi des sites lisibles', () {
        final geom = service.enclosingGeoJson([
          'pas du json',
          transect,
        ]);
        expect(geom, isNotNull);
      });
    });

    group('isPointNearTarget', () {
      test('should return true for same point', () {
        final point = const LatLng(48.85, 2.35);
        final result = service.isPointNearTarget(point, point, 0.001);
        expect(result, isTrue);
      });

      test('should return true for point within threshold', () {
        final point = const LatLng(48.85, 2.35);
        final target = const LatLng(48.8501, 2.3501);
        final result = service.isPointNearTarget(point, target, 0.01);
        expect(result, isTrue);
      });

      test('should return false for point outside threshold', () {
        final point = const LatLng(48.85, 2.35);
        final target = const LatLng(48.90, 2.40);
        final result = service.isPointNearTarget(point, target, 0.01);
        expect(result, isFalse);
      });
    });
  });

  group('LatLngBounds', () {
    test('should create bounds from points', () {
      final points = [
        const LatLng(10, 20),
        const LatLng(30, 40),
        const LatLng(15, 25),
      ];
      final bounds = LatLngBounds.fromPoints(points);
      expect(bounds.southWest.latitude, 10);
      expect(bounds.southWest.longitude, 20);
      expect(bounds.northEast.latitude, 30);
      expect(bounds.northEast.longitude, 40);
    });

    test('should calculate center correctly', () {
      final bounds = LatLngBounds(
        southWest: const LatLng(0, 0),
        northEast: const LatLng(10, 20),
      );
      expect(bounds.center.latitude, 5);
      expect(bounds.center.longitude, 10);
    });

    test('should throw for empty points list', () {
      expect(
        () => LatLngBounds.fromPoints([]),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
