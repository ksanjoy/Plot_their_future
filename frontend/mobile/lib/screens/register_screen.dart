import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../widgets/register_marriage_flow.dart';

class RegisterScreen extends ConsumerWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider).value?.user.phone ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Register a marriage')),
      body: RegisterMarriageFlow(
        initialPhone: phone,
        onCompleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}
