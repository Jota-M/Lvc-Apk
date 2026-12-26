import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/libreta_escolar.dart';
import 'package:lvc_platform/widgets/vista_libreta_escolar.dart';

void main() {
  final sampleSecundariaJson = <String, dynamic>{
    'nivelTipo': 'secundaria',
    'gestion': '2026',
    'turno': 'Mañana',
    'codigoRude': '814802562026001',
    'nombreCompleto': 'MAMANI RODRIGUEZ GRACIA JULIE',
    'anioEscolaridad': '3ro Secundaria "A"',
    'informePromocion': 'Promovido al año inmediato superior',
    'resumen': {
      'trimestresPublicados': 3,
      'totalMaterias': 2,
      'promedioActual': '84.5',
      'aprobadas': 2,
      'reprobadas': 0,
      'sinNota': 0,
    },
    'camposAgrupados': [
      {
        'key': 'comunidad',
        'titulo': 'COMUNIDAD Y SOCIEDAD',
        'orden': 1,
        'materias': [
          {
            'nombre': 'Lengua Castellana y Originaria',
            'codigo': 'LCO',
            'ordenOficial': 1,
            't1': '80',
            't2': 85,
            't3': 90,
            'tiene1': true,
            'tiene2': true,
            'tiene3': true,
            'tieneTodos': true,
            'notaMinima': 51,
            'aprobadoAnual': true,
            'promedioNumeral': 85,
            'promedioLiteral': 'Ochenta y cinco',
            'fusion': {
              'componentes': [
                {
                  'codigo': 'LENG',
                  'nombre': 'Lenguaje y Comunicación',
                  'porcentaje': 60,
                  't1': 78,
                  't2': 84,
                  't3': 90,
                },
                {
                  'codigo': 'ORIG',
                  'nombre': 'Lengua Originaria',
                  'porcentaje': 40,
                  't1': 83,
                  't2': null,
                  't3': 90,
                },
              ],
              'incompleta': {'2': true},
              'faltantes': {
                '2': ['Lengua Originaria'],
              },
            },
          },
        ],
      },
    ],
    'materiasApoyo': [
      {
        'nombre': 'Robótica Educativa',
        'codigo': 'ROB',
        'campo': 'CIENCIA TECNOLOGÍA Y PRODUCCIÓN',
        't1': 90,
        't2': 88,
        't3': 92,
        'tiene1': true,
        'tiene2': true,
        'tiene3': true,
        'tieneTodos': true,
        'promedioNumeral': 90,
        'promedioLiteral': 'Noventa',
      },
    ],
  };

  final sampleInicialJson = <String, dynamic>{
    'nivelTipo': 'inicial',
    'gestion': '2026',
    'turno': 'Mañana',
    'codigoRude': '814802562026002',
    'nombreCompleto': 'MAMANI RODRIGUEZ IAN MAMFER',
    'anioEscolaridad': '2do Inicial "A"',
    'informes': {
      '1': 'Participa activamente en actividades de grupo y demuestra gran curiosidad.',
      '2': '',
    },
    'informeAnual': null,
    'camposAgrupados': [],
    'materiasApoyo': [],
    'resumen': {'trimestresConNota': 1},
  };

  test('LibretaEscolarData.fromJson parsea Secundaria con fusión y apoyo', () {
    final data = LibretaEscolarData.fromJson(sampleSecundariaJson);

    expect(data.esInicial, isFalse);
    expect(data.nivelTipo, 'secundaria');
    expect(data.resumen.promedioActual, 84.5);
    expect(data.camposAgrupados.length, 1);

    final mat = data.camposAgrupados.first.materias.first;
    expect(mat.t1, 80);
    expect(mat.promedioNumeral, 85);
    expect(mat.fusion?.componentes.length, 2);
    expect(
      mat.fusion?.avisoIncompleto,
      'T2 pendiente: falta nota de Lengua Originaria',
    );
    expect(data.materiasApoyo.first.nombre, 'Robótica Educativa');
  });

  test('LibretaEscolarData.fromJson parsea Inicial con informes por trimestre', () {
    final data = LibretaEscolarData.fromJson(sampleInicialJson);

    expect(data.esInicial, isTrue);
    expect(data.informes[1], contains('Participa activamente'));
    expect(data.informes[2], isEmpty);
    expect(data.informeAnual, isNull);
  });

  testWidgets(
    'VistaLibretaEscolar Secundaria renderiza sin overflow en 360x640 (claro y oscuro)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final libreta = LibretaEscolarData.fromJson(sampleSecundariaJson);

      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  VistaLibretaEscolar(
                    libreta: libreta,
                    onVerDetalle: () {},
                    onDescargarPdf: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Libreta Escolar Electrónica'), findsOneWidget);
        expect(find.text('Combinada'), findsOneWidget);
        expect(
          find.text('T2 pendiente: falta nota de Lengua Originaria'),
          findsOneWidget,
        );
        expect(find.text('Áreas de Apoyo Complementarias'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'VistaLibretaEscolar Inicial despliega acordeón de Campos sin overflow en 360x640',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final libreta = LibretaEscolarData.fromJson(sampleInicialJson);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                VistaLibretaEscolar(
                  libreta: libreta,
                  onVerDetalle: () {},
                  onDescargarPdf: () {},
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('1er. Trimestre'), findsOneWidget);
      expect(find.text('Publicado'), findsOneWidget);
      expect(find.text('Ver indicadores en detalle'), findsOneWidget);

      await tester.tap(find.text('Campos de Saberes y Conocimientos (4)'));
      await tester.pumpAndSettle();
      expect(find.text('COMUNIDAD Y SOCIEDAD'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
