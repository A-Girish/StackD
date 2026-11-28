import 'package:material_ui/material_ui.dart';
import 'home_page.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.init();
  runApp(StackdApp(store));
}

class StackdApp extends StatelessWidget {
  final AppStore s;
  const StackdApp(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => MaterialApp(
        title: 'Stackd',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: s.theme == 'light' ? ThemeMode.light : s.theme == 'dark' ? ThemeMode.dark : ThemeMode.system,
        home: s.locked ? LockScreen(s) : HomePage(s),
      ),
    );
  }
}

class LockScreen extends StatefulWidget {
  final AppStore s;
  const LockScreen(this.s, {super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final c = TextEditingController();
  String err = '';

  void _try() {
    if (!widget.s.unlock(c.text)) setState(() => err = 'Wrong PIN.');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Enter PIN.', style: heavy(p.ink, 30)),
              const SizedBox(height: 14),
              TextField(
                controller: c, obscureText: true, keyboardType: TextInputType.number, maxLength: 4,
                decoration: inputDeco(p, 'PIN'), onSubmitted: (_) => _try(),
              ),
              Text(err, style: const TextStyle(color: Color(0xFFD6453D))),
              const SizedBox(height: 10),
              BigBtn('Unlock', _try, go: true),
            ]),
          ),
        ),
      ),
    );
  }
}
