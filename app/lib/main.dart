import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'data/deck_store.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FlashcardsApp(state: AppState(DeckStore())..load()));
}

class FlashcardsApp extends StatelessWidget {
  const FlashcardsApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PDF Flashcards',
    // Browsers tint their bars with this, so it matches the header.
    color: Colors.white,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: ListenableBuilder(
      listenable: state,
      builder: (context, _) => HomeScreen(state: state),
    ),
  );
}
