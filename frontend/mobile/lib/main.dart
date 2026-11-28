import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'data/api_client.dart';
import 'data/repository.dart';
import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'screens/login_screen.dart';
import 'screens/permissions_screen.dart';
import 'screens/wedding_screen.dart';
import 'state/providers.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tokens = TokenStore();
  await tokens.load();
  final repository = Repository(ApiClient(tokens));
  runApp(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(repository)],
      // Client errors (4xx) are final; only retry transient failures.
      retry: (count, error) => error is ApiException && error.status >= 400 && error.status < 500 ? null : (count < 2 ? const Duration(seconds: 1) : null),
      child: const PlotTheirFutureApp(),
    ),
  );
}

class PlotTheirFutureApp extends StatelessWidget {
  const PlotTheirFutureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plot Their Future',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.festiveLightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  bool? _introSeen;
  bool? _permissionsSeen;
  String? _pendingSlug;
  StreamSubscription<Uri>? _linkSub;
  final _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    final tokens = ref.read(repositoryProvider).api.tokens;
    Future.wait([tokens.introSeen(), tokens.permissionsSeen()]).then((res) {
      if (mounted) {
        setState(() {
          _introSeen = res[0];
          _permissionsSeen = res[1];
        });
      }
    });
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handleUri(initial);
    } catch (_) {}
    _linkSub = _appLinks.uriLinkStream.listen(_handleUri);
  }

  void _handleUri(Uri uri) {
    String? slug;
    if (uri.scheme == 'plottheirfuture' && uri.host == 'w' && uri.pathSegments.isNotEmpty) {
      slug = uri.pathSegments.first;
    } else if (uri.pathSegments.length >= 2 && uri.pathSegments.first == 'w') {
      slug = uri.pathSegments[1];
    }
    if (slug == null || slug.isEmpty) return;
    if (mounted) setState(() => _pendingSlug = slug);
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (prev, next) {
      if (prev?.value != null && next is AsyncData<dynamic> && next.value == null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
    if (_introSeen == null || _permissionsSeen == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.royalGold)));
    }
    if (_introSeen == false) {
      return IntroScreen(onDone: () => setState(() => _introSeen = true));
    }
    final auth = ref.watch(authProvider);
    return switch (auth) {
      AsyncData(value: final session?) when !session.user.profileComplete => const CompleteProfileScreen(),
      AsyncData(value: final session?) when _permissionsSeen == false => PermissionsScreen(
          onDone: () => setState(() => _permissionsSeen = true),
        ),
      AsyncData(value: final session?) when _pendingSlug != null => WeddingScreen(slug: _pendingSlug!),
      AsyncData(value: final session?) => HomeScreen(session: session),
      AsyncData() => const LoginScreen(),
      AsyncError(:final error) => Scaffold(body: ErrorPanel(message: errorText(error), onRetry: () => ref.invalidate(authProvider))),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.royalGold))),
    };
  }
}
