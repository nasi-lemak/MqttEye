import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/network_watch.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/widgets.dart';

import 'fake_transport.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SessionManager sessions;
  late BrokerSession s;
  var addresses = {'wlan0 192.168.1.5'};
  var asked = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
    addresses = {'wlan0 192.168.1.5'};
    asked = 0;
    sessions = SessionManager(
      ProfileStore(prefs, MemorySecretStore()),
      AppSettings(prefs),
      transportFactory: FakeTransport.factory,
    );
    s = sessions.sessionFor(ConnectionProfile(id: 'p', host: 'h'));
  });

  NetworkWatch watch(FakeAsync async) {
    final w = NetworkWatch(
      sessions,
      addresses: () async {
        asked++;
        return addresses;
      },
    );
    async.flushMicrotasks();
    return w;
  }

  /// Seconds until each of the next attempts, all of which fail.
  List<int> waits(FakeAsync async, int n) => [
    for (var i = 0; i < n; i++)
      () {
        final before = FakeTransport.created.length;
        var secs = 0;
        while (FakeTransport.created.length == before && secs < 1000) {
          async.elapse(const Duration(seconds: 1));
          secs++;
        }
        return secs;
      }(),
  ];

  test('in front, attempts are never more than ten seconds apart', () {
    fakeAsync((async) {
      s.connect();
      async.flushMicrotasks();
      FakeTransport.nextFailure = 'down';
      FakeTransport.created.last.drop();
      final all = waits(async, 80);
      expect(all.take(5), [1, 2, 4, 8, 10]);
      expect(all.last, 10);
      s.disconnect();
    });
  });

  test('in the background they become rarer, up to two minutes', () {
    fakeAsync((async) {
      sessions.attended = false;
      s.connect();
      async.flushMicrotasks();
      FakeTransport.nextFailure = 'down';
      FakeTransport.created.last.drop();
      final all = waits(async, 70);
      expect(all[10], 30);
      expect(all[40], 60);
      expect(all.last, 120);
      s.disconnect();
    });
  });

  test('a new network is tried at once', () {
    fakeAsync((async) {
      final w = watch(async);
      s.connect();
      async.elapse(const Duration(seconds: 4));
      FakeTransport.nextFailure = 'down';
      addresses = {};
      FakeTransport.created.last.drop();
      async.elapse(const Duration(seconds: 31));
      FakeTransport.nextFailure = null;
      final before = FakeTransport.created.length;
      // Between two attempts, which are ten seconds apart by now.
      final next = s.nextReconnectAt!.difference(DateTime.now());
      expect(next, greaterThan(const Duration(seconds: 3)));
      addresses = {'rmnet0 10.0.0.7'};
      async.elapse(const Duration(seconds: 3));
      expect(FakeTransport.created.length, before + 1);
      expect(s.state, SessionState.connected);
      w.dispose();
      s.disconnect();
      async.elapse(const Duration(seconds: 1));
    });
  });

  test('nothing is watched without a connection', () {
    fakeAsync((async) {
      final w = watch(async);
      async.elapse(const Duration(minutes: 5));
      expect(asked, 0);
      s.connect();
      async.elapse(const Duration(seconds: 30));
      expect(asked, greaterThan(5));
      s.disconnect();
      async.elapse(const Duration(seconds: 1));
      final then = asked;
      async.elapse(const Duration(minutes: 5));
      expect(asked, then);
      w.dispose();
    });
  });

  test('looks less often while the app is not on the screen', () {
    fakeAsync((async) {
      final w = watch(async);
      s.connect();
      async.elapse(const Duration(seconds: 1));
      w.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(s.attended, isFalse);
      asked = 0;
      async.elapse(const Duration(minutes: 1));
      expect(asked, 3);
      w.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(s.attended, isTrue);
      s.disconnect();
      async.elapse(const Duration(seconds: 1));
      w.dispose();
    });
  });
}
