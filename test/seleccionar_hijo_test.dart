import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/hijo.dart';
import 'package:lvc_platform/models/hijo_transporte.dart';
import 'package:lvc_platform/providers/hijos_provider.dart';
import 'package:lvc_platform/providers/transporte_provider.dart';
import 'package:lvc_platform/screens/dashboard/padre/hijos_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/seleccionar_hijo_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/transporte_screen.dart';

void main() {
  final hijosDemo = [
    Hijo(
      estudianteId: 15,
      estudianteCodigo: 'EST-015',
      nombres: 'Gracia Julie',
      apellidos: 'Mamani Rodriguez',
      grado: '1ro de Primaria',
      paralelo: 'A',
      totalMensualidades: 10,
      mensualidadesPagadas: 6,
      mensualidadesPendientes: 4,
      matriculaId: 159,
      padreFamiliaId: 28,
    ),
    Hijo(
      estudianteId: 18,
      estudianteCodigo: 'EST-018',
      nombres: 'Ian Mamfer',
      apellidos: 'Mamani Rodriguez',
      grado: '1ra Sección',
      paralelo: 'A',
      totalMensualidades: 10,
      mensualidadesPagadas: 10,
      mensualidadesPendientes: 0,
      matriculaId: 166,
      padreFamiliaId: 28,
    ),
  ];

  Future<void> pumpSelector(
    WidgetTester tester, {
    required ThemeData theme,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(theme.brightness),
        overrides: [
          hijosProvider.overrideWith((ref) async => hijosDemo),
        ],
        child: MaterialApp(
          theme: theme,
          home: SeleccionarHijoScreen(
            titulo: 'Asistencia',
            destino: (hijo) => Scaffold(
              body: Center(child: Text('Destino: ${hijo.nombres}')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('SeleccionarHijoScreen uses parent-friendly copy in light mode 360x640', (tester) async {
    await pumpSelector(tester, theme: AppTheme.light);

    expect(find.text('Seleccionar hijo'), findsOneWidget);
    expect(find.text('Elige a tu hijo para consultar su asistencia.'), findsOneWidget);
    expect(find.text('Mis hijos'), findsOneWidget);
    expect(find.text('2 hijos'), findsOneWidget);
    expect(find.text('Gracia Julie Mamani Rodriguez'), findsOneWidget);
    expect(find.text('1ro de Primaria - A'), findsOneWidget);
    expect(find.text('Ian Mamfer Mamani Rodriguez'), findsOneWidget);
    expect(find.text('1ra Sección - A'), findsOneWidget);
    expect(find.text('Selecciona una tarjeta para continuar'), findsOneWidget);
  });

  testWidgets('SeleccionarHijoScreen renders cleanly in dark mode and navigates on tap', (tester) async {
    await pumpSelector(tester, theme: AppTheme.dark);

    expect(find.text('Seleccionar hijo'), findsOneWidget);
    expect(find.text('2 hijos'), findsOneWidget);

    await tester.tap(find.text('Gracia Julie Mamani Rodriguez'));
    await tester.pumpAndSettle();

    expect(find.text('Destino: Gracia Julie'), findsOneWidget);
  });

  testWidgets('HijosScreen (Mensualidades) renders unified style on 360x640', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hijosProvider.overrideWith((ref) async => hijosDemo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HijosScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mensualidades'), findsOneWidget);
    expect(find.text('Mis hijos'), findsOneWidget);
    expect(find.text('2 hijos'), findsOneWidget);
    expect(find.text('6 al día'), findsOneWidget);
    expect(find.text('4 pendientes'), findsOneWidget);
  });

  testWidgets('TransporteScreen renders unified style on 360x640 dark mode', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final hijosTransporte = [
      HijoTransporte(
        asignacionId: 1,
        estudianteId: 15,
        estudianteCodigo: 'EST-015',
        nombres: 'Gracia Julie',
        apellidos: 'Mamani Rodriguez',
        rutaNombre: 'Ruta Norte',
        paradaNombre: 'Plaza Central',
        costoMensual: 150,
        totalCuotas: 10,
        cuotasPagadas: 8,
        cuotasPendientes: 2,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hijosTransporteProvider.overrideWith((ref) async => hijosTransporte),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const TransporteScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Transporte'), findsOneWidget);
    expect(find.text('Mis hijos'), findsOneWidget);
    expect(find.text('1 hijo'), findsOneWidget);
    expect(find.text('Ruta Norte · Plaza Central'), findsOneWidget);
    expect(find.text('8 al día'), findsOneWidget);
    expect(find.text('2 pendientes'), findsOneWidget);
  });
}
