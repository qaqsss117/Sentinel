import 'dart:convert';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keep group membership when a subscription exposes the same node in several
/// selectors. Changing a policy for one group must not change another group.
class Server {
  const Server(this.group, this.proxy, this.selected, this.delay);
  final Group group;
  final Proxy proxy;
  final bool selected;
  final int? delay;
  String get name => proxy.name;
  String get id => jsonEncode([group.name, name]);
  String get latency => switch (delay) {
    null => '—',
    0 => '…',
    < 0 => '×',
    _ => '$delay ms',
  };
  int get rank => (delay ?? 0) > 0 ? delay! : 1 << 30;
}

class ServerCatalog {
  const ServerCatalog(this.servers, this.current);
  final List<Server> servers;
  final Server? current;

  List<Server> recommendations(Set<String> favorites) {
    final sorted = [...servers]
      ..sort((a, b) {
        final priority =
            (favorites.contains(b.id) ? 1 : 0) -
            (favorites.contains(a.id) ? 1 : 0);
        return priority != 0 ? priority : a.rank.compareTo(b.rank);
      });
    final names = <String>{};
    return sorted.where((s) => names.add(s.name)).take(3).toList();
  }
}

final serverCatalogProvider = Provider.autoDispose<ServerCatalog>((ref) {
  final mode = ref.watch(patchClashConfigProvider.select((c) => c.mode));
  final groups = ref.watch(groupsProvider);
  final selected = ref.watch(selectedMapProvider);
  final testUrl = ref.watch(appSettingProvider.select((s) => s.testUrl));
  if (mode == Mode.direct || groups.isEmpty) {
    return const ServerCatalog([], null);
  }
  final visible = groups.where(
    (g) => g.hidden != true && g.name != GroupName.GLOBAL.name,
  );
  final root = mode == Mode.global
      ? groups.getGroup(GroupName.GLOBAL.name) ?? groups.first
      : visible
                .where((g) => selected[g.name]?.isNotEmpty == true)
                .firstOrNull ??
            visible.firstOrNull;
  if (root == null) return const ServerCatalog([], null);
  final groupsByName = {for (final group in groups) group.name: group};
  String selection(Group g) {
    final value = g.getCurrentSelectedName(selected[g.name] ?? '');
    return value.isEmpty ? g.all.firstOrNull?.name ?? '' : value;
  }

  var active = root;
  final visited = <String>{};
  while (visited.add(active.name)) {
    final next = groupsByName[selection(active)];
    if (next == null) break;
    active = next;
  }
  final servers = <Server>[];
  Server? current;
  for (final group in {root, active, ...visible}) {
    if (group.type != GroupType.Selector && !group.type.isComputedSelected) {
      continue;
    }
    final chosen = selection(group);
    for (final proxy in group.all) {
      if (const {
        'direct',
        'reject',
        'rejectdrop',
        'pass',
        'compatible',
      }.contains(proxy.type.toLowerCase())) {
        continue;
      }
      final nested = groupsByName.containsKey(proxy.name);
      // Nested policies are still selectable. Only test real endpoints.
      final ping = nested
          ? null
          : ref.watch(
              getDelayProvider(proxyName: proxy.name, testUrl: testUrl),
            );
      final node = Server(
        group,
        proxy,
        proxy.name == chosen &&
            (active == group ||
                selected[group.name]?.isNotEmpty == true ||
                group.realNow.isNotEmpty),
        ping,
      );
      servers.add(node);
      if (group == active && node.selected) current = node;
    }
  }
  return ServerCatalog(servers, current);
});

typedef ServerHistory = ({Set<String> favorites, List<String> recent});

final serverHistoryProvider =
    NotifierProvider<ServerHistoryController, ServerHistory>(
      ServerHistoryController.new,
    );

class ServerHistoryController extends Notifier<ServerHistory> {
  late String _key;
  late Future<SharedPreferences> _storage;

  @override
  ServerHistory build() {
    final profile = ref.watch(currentProfileProvider.select((p) => p?.id));
    final key = _key = 'server-list.v1.$profile';
    _storage = SharedPreferences.getInstance().then((prefs) {
      if (ref.mounted && key == _key) {
        state = (
          favorites: {...?prefs.getStringList('$key.favorites')},
          recent: prefs.getStringList('$key.recent') ?? const [],
        );
      }
      return prefs;
    });
    return (favorites: <String>{}, recent: const []);
  }

  Future<void> toggle(Server server) async {
    final key = _key;
    final prefs = await _storage;
    if (!ref.mounted || key != _key) return;
    final ids = {...state.favorites};
    if (!ids.remove(server.id)) ids.add(server.id);
    state = (favorites: ids, recent: state.recent);
    await prefs.setStringList('$key.favorites', ids.toList());
  }

  Future<void> record(Server? server) async {
    final key = _key;
    final prefs = await _storage;
    if (!ref.mounted || key != _key) return;
    final ids = server == null
        ? <String>[]
        : {server.id, ...state.recent}.take(10).toList();
    state = (favorites: state.favorites, recent: ids);
    await prefs.setStringList('$key.recent', ids);
  }
}

final switchingProvider = NotifierProvider<ServerSwitcher, bool>(
  ServerSwitcher.new,
);

class ServerSwitcher extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> select(Server node) async {
    if (state) return;
    final controller = globalState.appController;
    final group = node.group;
    final profile = ref.read(currentProfileProvider)?.id;
    final pinned = ref.read(selectedMapProvider)[group.name] == node.name;
    final target = group.type.isComputedSelected && pinned ? '' : node.name;
    state = true;
    try {
      await controller.changeProxy(groupName: group.name, proxyName: target);
      if (!ref.mounted || ref.read(currentProfileProvider)?.id != profile) {
        return;
      }
      controller.updateCurrentSelectedMap(group.name, target);
      if (target.isNotEmpty) {
        await ref.read(serverHistoryProvider.notifier).record(node);
      }
      await controller.updateGroups();
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
