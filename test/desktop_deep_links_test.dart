import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphie/services/backend/native_backend_transport.dart';
import 'package:morphie/services/backend/rust_ffi_backend.dart';
import 'package:morphie/services/desktop_deep_links.dart';
import 'package:morphie/services/platform_bridge.dart';
import 'package:morphie/services/shell_navigation_service.dart';
import 'package:morphie/utils/desktop_platform.dart';

class _FakeTransport implements NativeBackendTransport {
  final calls = <(String, Object?)>[];
  late NativeMessageListener listener;

  @override
  void init(Uint8List configJson, NativeMessageListener listener) =>
      this.listener = listener;

  @override
  void call(int id, String method, Uint8List argsJson, Uint8List? bytes) {
    final args = jsonDecode(utf8.decode(argsJson));
    calls.add((method, args));
    final url = args is Map ? args['url']?.toString() ?? '' : '';
    final result = method == 'queueExtensionCallbackUrl'
        ? url.contains('callback')
        : null;
    scheduleMicrotask(
      () => listener(
        id,
        NativeMessageKind.result,
        utf8.encode(jsonEncode(result)),
      ),
    );
    if (result == true) {
      // The backend raises the same inbound call the mobile hosts send.
      scheduleMicrotask(
        () => listener(
          0,
          NativeMessageKind.inboundCall,
          utf8.encode(
            jsonEncode({
              'method': 'extensionAuthCallbackReceived',
              'arguments': null,
            }),
          ),
        ),
      );
    }
  }

  @override
  void subscribe(int kind) {}

  @override
  void unsubscribe(int kind) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final transport = _FakeTransport();

  setUpAll(() {
    debugDesktopPlatformOverride = true;
    RustFfiBackend.debugShared = RustFfiBackend(
      openTransport: () => transport,
      loadConfig: () async => const DesktopBackendConfig(
        appSupportDir: '/support',
        documentsDir: '/documents',
        tempDir: '/tmp',
      ),
    );
  });

  tearDownAll(() {
    debugDesktopPlatformOverride = null;
    RustFfiBackend.debugShared = null;
  });

  setUp(transport.calls.clear);

  test('search links accept one short text query decoded once', () {
    String? parse(String path) => DesktopDeepLinks.searchQuery(Uri.parse(path));
    expect(parse('morphie://search?q=Artist%20Title'), 'Artist Title');
    expect(parse('morphie://search/?q=Bj%C3%B6rk+%26+C%2B%2B'), 'Björk & C++');
    expect(parse('morphie://search?q=100%2525'), '100%25');
    for (final link in [
      'https://search?q=Artist',
      'morphie://artist?q=Artist',
      'morphie://search/anything?q=Artist',
      'morphie://search?q=Artist#other',
      'morphie://search?q=',
      'morphie://search?q=%20',
      'morphie://search?q=a&q=b',
      'morphie://search?q=Artist&play=true',
      'morphie://search?q=https%3A%2F%2Fexample.org',
      'morphie://search?q=ab%00cd',
      'morphie://search?q=${'a' * 513}',
    ]) {
      expect(parse(link), isNull, reason: link);
    }
  });

  for (final desktop in [true, false]) {
    testWidgets('launch and warm searches run once (desktop=$desktop)', (
      tester,
    ) async {
      final links = DesktopDeepLinks(handleCallbacks: desktop);
      final owner = Object();
      final requests = <String?>[];
      void receive() =>
          requests.add(ShellNavigationService.takePendingSearchQuery());
      ShellNavigationService.searchRequests.addListener(receive);
      addTearDown(() {
        ShellNavigationService.searchRequests.removeListener(receive);
        ShellNavigationService.unregisterTabSelectionHandler(owner);
      });
      expect(await links.handle(Uri.parse('morphie://search?q=Cold')), isTrue);
      expect(requests, isEmpty);
      ShellNavigationService.registerTabSelectionHandler(
        owner: owner,
        handler: (tab) {
          expect(tab, ShellTab.search);
          ShellNavigationService.syncState(
            currentTabIndex: 1,
            tabs: const [ShellTab.home, ShellTab.search],
          );
        },
      );
      await tester.pump();
      await tester.pump();
      expect(requests, ['Cold']);
      await links.handle(Uri.parse('morphie://search?q=Warm+search'));
      await tester.pump();
      expect(await links.handle(Uri.parse('morphie://search?code=x')), isFalse);
      if (!desktop) {
        expect(
          await links.handle(Uri.parse('morphie://callback?code=x&state=y')),
          isFalse,
        );
      }
      await tester.pump();
      expect(requests, ['Cold', 'Warm search']);
      expect(transport.calls, isEmpty);
    });
  }

  test('only morphie URLs are app links, logged without the query', () {
    expect(DesktopDeepLinks.isAppLink(Uri.parse('morphie://callback')), true);
    expect(DesktopDeepLinks.isAppLink(Uri.parse('https://example.com')), false);
    expect(
      DesktopDeepLinks.describe(
        Uri.parse('morphie://callback?code=secret&state=nonce'),
      ),
      'morphie://callback?...',
    );
    expect(
      DesktopDeepLinks.describe(Uri.parse('morphie://test')),
      'morphie://test',
    );
  });

  test(
    'a callback URL reaches the backend and raises the auth event',
    () async {
      final events = <void>[];
      final subscription = PlatformBridge.extensionAuthCallbackEvents().listen(
        events.add,
      );
      addTearDown(subscription.cancel);
      final links = StreamController<Uri>();
      addTearDown(links.close);
      final deepLinks = DesktopDeepLinks(links: links.stream)..start();
      addTearDown(deepLinks.dispose);

      links.add(Uri.parse('https://example.com/ignored'));
      links.add(Uri.parse('morphie://callback?code=a&state=b'));
      await pumpEventQueue();

      expect(transport.calls, hasLength(1));
      expect(transport.calls.single.$1, 'queueExtensionCallbackUrl');
      expect(transport.calls.single.$2, {
        'url': 'morphie://callback?code=a&state=b',
      });
      expect(events, hasLength(1));
    },
  );

  test('a non-callback morphie URL is reported as not queued', () async {
    final deepLinks = DesktopDeepLinks();
    expect(await deepLinks.handle(Uri.parse('morphie://test')), false);
    expect(transport.calls.single.$1, 'queueExtensionCallbackUrl');
  });

  test('backend failures do not escape the handler', () async {
    final deepLinks = DesktopDeepLinks(
      queueCallback: (_) async => throw StateError('backend gone'),
    );
    expect(await deepLinks.handle(Uri.parse('morphie://callback?x')), false);
  });
}
