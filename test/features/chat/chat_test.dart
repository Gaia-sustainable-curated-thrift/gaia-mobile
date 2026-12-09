import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/user/domain/entities/user_profile.dart';
import 'package:gaia_mobile/features/chat/presentation/pages/chat_page.dart';
import 'package:gaia_mobile/features/chat/presentation/pages/chat_room_page.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_page.dart';
import 'package:gaia_mobile/features/chat/data/chat_api.dart';
import 'package:gaia_mobile/features/user/data/user_api.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';
import 'package:gaia_mobile/core/theme/gaia_theme.dart';

import '../../support/routed_app.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Backend chat palsu di memori, meniru `/api/chat/`.
class FakeChatServer {
  FakeChatServer({this.role = 'buyer'});

  final String role;
  final requests = <http.Request>[];
  final messages = <Map<String, dynamic>>[
    {
      'id': 1,
      'kind': 'text',
      'body': 'Halo, masih ada kok',
      'mine': false,
      'read': true,
      'created_at': '2026-12-08T10:00:00Z',
      'sender': 'Studio Terra',
    },
  ];

  Map<String, dynamic> get conversation => {
    'id': 5,
    'kind': 'product',
    'title': role == 'buyer' ? 'Studio Terra' : 'buyer',
    'initials': 'ST',
    'preview': messages.last['body'],
    'last_at': '2026-12-08T10:00:00Z',
    'unread': 1,
    'role': role,
    'can_offer': role == 'buyer',
    'order_number': null,
    'product': {
      'id': 3,
      'title': 'The Everyday Tote',
      'price': 289000,
      'image': null,
    },
  };

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (request.headers['Authorization'] != 'Token buyer-token') {
      return json({'detail': 'Invalid token.'}, 401);
    }
    final path = request.url.path;
    if (path.endsWith('/conversations/') && request.method == 'GET') {
      return json([conversation]);
    }
    if (path.endsWith('/conversations/start/')) {
      return json(conversation, 201);
    }
    if (path.endsWith('/conversations/5/')) return json(conversation);
    if (path.endsWith('/conversations/5/messages/')) {
      if (request.method == 'GET') return json(messages);
      final data = jsonDecode(request.body) as Map<String, dynamic>;
      final message = {
        'id': messages.length + 1,
        'kind': data['kind'],
        'body': data['body'] ?? '',
        'offer_price': data['offer_price'],
        'offer_status': data['kind'] == 'offer' ? 'pending' : null,
        'mine': true,
        'read': false,
        'created_at': '2026-12-08T10:05:00Z',
      };
      messages.add(message);
      return json(message, 201);
    }
    final offer = RegExp(r'/offers/(\d+)/$').firstMatch(path);
    if (offer != null) {
      final id = int.parse(offer.group(1)!);
      final accept = (jsonDecode(request.body) as Map)['action'] == 'accept';
      final message = messages.firstWhere((m) => m['id'] == id);
      message['offer_status'] = accept ? 'accepted' : 'declined';
      return json(message);
    }
    return json({'detail': 'Not found.'}, 404);
  }
}

Future<UserSession> pumpChat(
  WidgetTester tester, {
  bool signedIn = true,
  String token = 'buyer-token',
  FakeChatServer? server,
  Widget? home,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final session = UserSession(
    api: UserApi(client: MockClient((_) async => json({}))),
  );
  if (signedIn) {
    session.user = const UserProfile({'id': 1, 'username': 'buyer'});
    session.api.token = token;
  }
  final fake = server ?? FakeChatServer();
  final api = ChatApi(client: MockClient(fake.handle));
  addTearDown(session.dispose);
  await tester.pumpWidget(
    UserScope(
      session: session,
      child: routedApp(
        theme: GaiaTheme.light,
        home:
            home ??
            Scaffold(
              body: ChatPage(api: api, pollInterval: const Duration(hours: 1)),
            ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

void main() {
  testWidgets('guest sees login prompt and no request is sent', (tester) async {
    final server = FakeChatServer();
    await pumpChat(tester, signedIn: false, server: server);
    expect(find.text('Masuk untuk membuka chat'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('inbox opens a conversation and sends a message with token', (
    tester,
  ) async {
    final server = FakeChatServer();
    await pumpChat(tester, server: server);

    expect(find.text('Studio Terra'), findsOneWidget);
    expect(find.text('The Everyday Tote'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // badge belum dibaca

    await tester.tap(find.text('Studio Terra'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, masih ada kok'), findsWidgets);
    expect(find.text('Rp289.000'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Bisa COD?');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(find.text('Bisa COD?'), findsOneWidget);
    final sent = server.requests.last;
    expect(sent.method, 'POST');
    expect(jsonDecode(sent.body), {'kind': 'text', 'body': 'Bisa COD?'});
    expect(
      server.requests.every(
        (r) => r.headers['Authorization'] == 'Token buyer-token',
      ),
      isTrue,
    );
    // Pop to dispose the room's polling timer.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('buyer makes an offer', (tester) async {
    final server = FakeChatServer();
    await pumpChat(tester, server: server);
    await tester.tap(find.text('Studio Terra'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ajukan penawaran'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Harga tawaran'),
      '250000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kirim'));
    await tester.pumpAndSettle();

    expect(jsonDecode(server.requests.last.body), {
      'kind': 'offer',
      'offer_price': 250000,
    });
    expect(find.text('Rp250.000'), findsOneWidget);
    expect(find.text('Menunggu jawaban'), findsOneWidget);
    expect(find.text('Terima'), findsNothing); // buyer tidak bisa menjawab
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('seller accepts a pending offer', (tester) async {
    final server = FakeChatServer(role: 'seller');
    server.messages.add({
      'id': 2,
      'kind': 'offer',
      'body': '',
      'offer_price': 250000,
      'offer_status': 'pending',
      'mine': false,
      'read': true,
      'created_at': '2026-12-08T10:01:00Z',
    });
    await pumpChat(tester, server: server);
    await tester.tap(find.text('buyer'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ajukan penawaran'), findsNothing);
    await tester.tap(find.text('Terima'));
    await tester.pumpAndSettle();

    expect(
      server.requests.any((r) => r.url.path.endsWith('/offers/2/')),
      isTrue,
    );
    expect(find.text('Diterima'), findsOneWidget);
    expect(find.text('Terima'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('expired token clears the shared session', (tester) async {
    final session = await pumpChat(tester, token: 'stale-token');
    expect(session.api.token, isNull);
    expect(find.text('Masuk untuk membuka chat'), findsOneWidget);
  });

  testWidgets('product detail shows Chat Seller and asks guests to log in', (
    tester,
  ) async {
    await pumpChat(
      tester,
      signedIn: false,
      home: const ProductDetailPage(
        product: Product(
          id: 3,
          title: 'The Everyday Tote',
          description: '',
          price: 289000,
          condition: 'good',
          categoryName: 'Bags',
          sellerName: 'Studio Terra',
          imageUrl: null,
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Chat Seller'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Chat Seller'));
    await tester.pump();
    expect(
      find.text('Masuk melalui tab Akun untuk memulai chat.'),
      findsOneWidget,
    );
    expect(find.byType(ChatStartButton), findsOneWidget);
  });
}
