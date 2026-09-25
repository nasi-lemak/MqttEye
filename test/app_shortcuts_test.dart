import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/app_shortcuts.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackend implements ShortcutBackend {
  void Function(String)? onTap;
  final List<List<ShortcutEntry>> sets = [];

  @override
  Future<void> initialize(void Function(String type) onTap) async =>
      this.onTap = onTap;

  @override
  Future<void> setItems(List<ShortcutEntry> items) async => sets.add(items);
}

void main() {
  ConnectionProfile p(String name, {DateTime? last, bool dash = false}) =>
      ConnectionProfile(
        name: name,
        host: '$name.local',
        lastConnected: last,
        dashboard: dash ? [DashboardTile.value('a')] : null,
      );

  test('picks the most recently used connections first', () {
    final t = DateTime(2026);
    final list = [
      p('never1'),
      p('old', last: t),
      p('never2'),
      p('new', last: t.add(const Duration(days: 1))),
      p('never3'),
      p('never4'),
    ];
    expect(AppShortcuts.pick(list).map((e) => e.name), [
      'new',
      'old',
      'never1',
      'never2',
    ]);
  });

  test('syncs with the store and opens tapped connections', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProfileStore(
      await SharedPreferences.getInstance(),
      MemorySecretStore(),
    );
    final home = p('Home', dash: true);
    await store.save(home);
    final backend = FakeBackend();
    final opened = <String>[];
    final shortcuts = AppShortcuts(store, onOpen: opened.add, backend: backend);
    await shortcuts.start();
    expect(backend.sets.single.single.title, 'Home');
    expect(backend.sets.single.single.subtitle, 'Dashboard · Home.local');

    await store.save(p('Work'));
    await Future<void>.delayed(Duration.zero);
    expect(backend.sets.last.map((e) => e.title), ['Home', 'Work']);

    // Unchanged list: no redundant platform call.
    final calls = backend.sets.length;
    await store.save(home);
    await Future<void>.delayed(Duration.zero);
    expect(backend.sets.length, calls);

    backend.onTap!('connection:${home.id}');
    backend.onTap!('connection:unknown');
    backend.onTap!('something-else');
    expect(opened, [home.id]);
    shortcuts.dispose();
  });
}
