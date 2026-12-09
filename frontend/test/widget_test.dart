import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_tracker/core/api_client.dart';
import 'package:gym_tracker/core/models.dart';
import 'package:gym_tracker/core/providers.dart';
import 'package:gym_tracker/screens/login_screen.dart';

class TestAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  TestAuthNotifier([AuthState initial = const AuthState(isLoading: false)]) : super(initial);

  @override
  Future<void> login(String email, String password) async {
    state = AuthState(
      isAuthenticated: true,
      user: User(id: 'u1', email: email, name: 'Tester', weightUnit: 'kg', isActive: true),
    );
  }

  @override
  Future<void> logout() async {
    state = const AuthState();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeApiClient extends ApiClient {
  FakeApiClient() : super(baseUrl: 'http://localhost:8000');
  int routineCalls = 0;

  @override
  Future<List<Routine>> getRoutines() async {
    routineCalls++;
    return [Routine(id: 'r1', name: 'Push Day', routineExercises: [])];
  }
}

void main() {
  testWidgets('LoginScreen renders fields and sign in button', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => TestAuthNotifier())],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Gym Tracker'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('LoginScreen shows validation errors on empty submit', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => TestAuthNotifier())],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  test('Data providers auto-fetch on login without manual refresh', () async {
    final fakeApi = FakeApiClient();
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(fakeApi),
        authProvider.overrideWith((ref) => TestAuthNotifier()),
      ],
    );
    addTearDown(container.dispose);

    // Before login: no API call, empty list
    expect(await container.read(routinesProvider.future), isEmpty);
    expect(fakeApi.routineCalls, 0);

    // Login happens: routinesProvider automatically re-runs and fetches from API
    await container.read(authProvider.notifier).login('a@b.com', 'pass');
    final routines = await container.read(routinesProvider.future);
    expect(routines.length, 1);
    expect(routines.first.name, 'Push Day');
    expect(fakeApi.routineCalls, 1);
  });
}
