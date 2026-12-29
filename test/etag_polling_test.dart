import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediaflo_remote/api/remote_api.dart';
import 'package:mediaflo_remote/data/computer.dart';
import 'package:mediaflo_remote/state/connection.dart';

import 'support/sample.dart';

const computer = Computer(
  id: 'a',
  name: 'Media server',
  address: 'media-server',
  port: 47823,
  code: 'k7qm-2hxp-9rtd-4wva',
);

http.Response ok(String? etag, {String name = 'media-server'}) => http.Response(
  jsonEncode({...sampleState, 'name': name}),
  200,
  headers: {'content-type': 'application/json', 'etag': ?etag},
);

void main() {
  test(
    'sends If-None-Match from the last ETag, and a 304 returns the same state unparsed',
    () async {
      final sent = <String?>[];
      var n = 0;
      final api = RemoteApi(
        computer,
        client: MockClient((r) async {
          sent.add(r.headers['If-None-Match']);
          return n++ == 0 ? ok('"abc"') : http.Response('', 304);
        }),
      );
      final first = await api.fetchState();
      final second = await api.fetchState();
      expect(sent, [null, '"abc"']);
      expect(identical(first, second), isTrue);
    },
  );

  test('a new ETag replaces the old one', () async {
    final sent = <String?>[];
    var n = 0;
    final api = RemoteApi(
      computer,
      client: MockClient((r) async {
        sent.add(r.headers['If-None-Match']);
        return ok('"v${n++}"');
      }),
    );
    await api.fetchState();
    final second = await api.fetchState();
    await api.fetchState();
    expect(sent, [null, '"v0"', '"v1"']);
    expect(second.name, 'media-server');
  });

  test('without an ETag (older MediaFlo) no If-None-Match is sent', () async {
    final sent = <String?>[];
    final api = RemoteApi(
      computer,
      client: MockClient((r) async {
        sent.add(r.headers['If-None-Match']);
        return ok(null);
      }),
    );
    final first = await api.fetchState();
    final second = await api.fetchState();
    expect(sent, [null, null]);
    expect(identical(first, second), isFalse);
  });

  test('caches per query', () async {
    final sent = <String, String?>{};
    final api = RemoteApi(
      computer,
      client: MockClient((r) async {
        final key = r.url.query;
        final tag = r.headers['If-None-Match'];
        sent['${sent.length}:$key'] = tag;
        return tag == null
            ? ok('"tag-${key.isEmpty ? 'all' : key}"')
            : http.Response('', 304);
      }),
    );
    await api.fetchState();
    await api.fetchState({'search': 'x'});
    await api.fetchState();
    await api.fetchState({'search': 'x'});
    expect(sent.values.toList(), [null, null, '"tag-all"', '"tag-search=x"']);
  });

  test('an error clears the cache', () async {
    final sent = <String?>[];
    var n = 0;
    final api = RemoteApi(
      computer,
      client: MockClient((r) async {
        sent.add(r.headers['If-None-Match']);
        final i = n++;
        if (i == 1) return http.Response('{"error":"x"}', 500);
        if (i == 2) throw http.ClientException('down');
        return ok('"abc"');
      }),
    );
    await api.fetchState();
    await expectLater(api.fetchState(), throwsA(isA<RemoteException>()));
    await expectLater(api.fetchState(), throwsA(isA<RemoteException>()));
    await api.fetchState();
    await api.fetchState();
    expect(sent, [null, '"abc"', null, null, '"abc"']);
  });

  test('a connection does not notify or go stale on 304', () async {
    var n = 0;
    final connection = RemoteConnection(
      computer,
      interval: const Duration(milliseconds: 50),
      api: RemoteApi(
        computer,
        client: MockClient(
          (r) async => n++ == 0 ? ok('"abc"') : http.Response('', 304),
        ),
      ),
    );
    await connection.refresh();
    final state = connection.state;
    final seen = connection.lastSeen!;
    var notified = 0;
    connection.addListener(() => notified++);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await connection.refresh();
    expect(notified, 0);
    expect(identical(connection.state, state), isTrue);
    expect(connection.lastSeen!.isAfter(seen), isTrue);
    expect(connection.stale, isFalse);
    connection.dispose();
  });

  test('a 304 after an error clears it and notifies', () async {
    var n = 0;
    final connection = RemoteConnection(
      computer,
      api: RemoteApi(
        computer,
        client: MockClient((r) async {
          final i = n++;
          if (i == 1) throw http.ClientException('down');
          return ok('"abc"');
        }),
      ),
    );
    await connection.refresh();
    await connection.refresh();
    expect(connection.error, isNotNull);
    var notified = 0;
    connection.addListener(() => notified++);
    await connection.refresh();
    expect(connection.error, isNull);
    expect(notified, 1);
    connection.dispose();
  });
}
