import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvc_platform/models/notas_docente.dart';
import 'package:lvc_platform/models/tarea.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/tarea_detalle_sheet.dart';

void main() {
  group('codificar/extraer preguntas de autoevaluación', () {
    test('round-trip de preguntas personalizadas', () {
      const custom = [
        '¿Asististe puntual a clases?',
        '¿Participaste con respeto?',
        '¿Qué mejorarás el siguiente trimestre?',
        '¿Ayudaste a tus compañeros?',
      ];
      final encoded = codificarPreguntasAutoevaluacion(custom);
      expect(esInstruccionPreguntasAutoevaluacion(encoded), isTrue);
      expect(extraerPreguntasAutoevaluacion(encoded), custom);
    });

    test('usa preguntas por defecto cuando instrucciones son nulas o texto plano',
        () {
      expect(esInstruccionPreguntasAutoevaluacion(null), isFalse);
      expect(esInstruccionPreguntasAutoevaluacion('Instrucción libre'), isFalse);
      expect(
        extraerPreguntasAutoevaluacion(null),
        preguntasAutoevaluacionEstudianteDefault,
      );
      expect(
        extraerPreguntasAutoevaluacion('Instrucción libre'),
        preguntasAutoevaluacionEstudianteDefault,
      );
    });
  });

  testWidgets('estudiante ve las preguntas personalizadas sin duplicarlas',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const custom = [
      '¿Asististe puntual a clases?',
      '¿Participaste con respeto?',
      '¿Cumpliste con tus materiales?',
      '¿Qué meta te propones?',
    ];

    final tarea = TareaEstudiante(
      evaluacionId: 50,
      evaluacionNombre: 'Autoevaluación · 1er Trimestre',
      tipo: 'tarea',
      instrucciones: codificarPreguntasAutoevaluacion(custom),
      puntajeMaximo: 5,
      dimensionNombre: 'Autoevaluación',
      dimensionCodigo: 'AUT',
      materiaNombre: 'Matemáticas',
      materiaCodigo: 'MAT',
      periodoNombre: '1er Trimestre',
      periodoEvaluacionId: 1,
      estaAusente: false,
      estadoCalculado: EstadoTarea.pendiente,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(useMaterial3: true),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => mostrarDetalleTarea(context, tarea),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    // No debe duplicar el encabezado raw como tarjeta de Instrucciones
    expect(find.text('Instrucciones'), findsNothing);
    expect(find.textContaining('Preguntas de autoevaluación:'), findsNothing);

    // Todas las preguntas personalizadas deben aparecer en el formulario
    for (var i = 0; i < custom.length; i++) {
      final field = find.byKey(ValueKey('est_aut_pregunta_$i'));
      await tester.ensureVisible(field);
      expect(field, findsOneWidget);
      expect(find.text(custom[i]), findsOneWidget);
    }
  });
}
