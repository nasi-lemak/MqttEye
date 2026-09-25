import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/services/app_lock.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/ui/widgets/app_lock_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAuth implements Authenticator {
  bool available = true;
  bool answer = true;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return answer;
  }
}

void main() {
  late AppSettings settings;
  late FakeAuth auth;
  var now = DateTime(2026);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = AppSettings(await SharedPreferences.getInstance());
    auth = FakeAuth();
    now = DateTime(2026);
  });

  AppLock newLock() => AppLock(settings, authenticator: auth, clock: () => now);

  test('off by default, never locks', () {
    final lock = newLock();
    expect(settings.appLock, isFalse);
    expect(lock.locked, isFalse);
    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(hours: 1));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.locked, isFalse);
  });

  test('enabling needs a device lock and a successful check', () async {
    final lock = newLock();
    auth.available = false;
    expect(await lock.enable(), contains('Set up'));
    expect(settings.appLock, isFalse);

    auth.available = true;
    auth.answer = false;
    expect(await lock.enable(), contains('Not verified'));
    expect(settings.appLock, isFalse);

    auth.answer = true;
    expect(await lock.enable(), isNull);
    expect(settings.appLock, isTrue);
    expect(lock.locked, isFalse);
  });

  test('locks on launch and after the grace period', () async {
    settings.appLock = true;
    settings.appLockGraceSeconds = 60;
    final lock = newLock();
    expect(lock.locked, isTrue); // launch
    expect(await lock.unlock(), isTrue);
    expect(lock.locked, isFalse);

    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 30));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.locked, isFalse, reason: 'within grace period');

    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 2));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.locked, isTrue);

    auth.answer = false;
    expect(await lock.unlock(), isFalse);
    expect(lock.locked, isTrue);

    lock.disable();
    expect(lock.locked, isFalse);
  });

  testWidgets('gate covers the app until unlocked', (tester) async {
    settings.appLock = true;
    auth.answer = false;
    final lock = newLock();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AppLockGate(lock: lock, child: child!),
        home: const Scaffold(body: Text('secret')),
      ),
    );
    await tester.pumpAndSettle();
    expect(auth.calls, 1, reason: 'prompts automatically');
    expect(find.text('MqttEye is locked'), findsOneWidget);
    expect(find.text('secret'), findsNothing);

    auth.answer = true;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('secret'), findsOneWidget);
    expect(find.text('MqttEye is locked'), findsNothing);
  });
}
