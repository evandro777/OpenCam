import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

/// A pushed screen whose Escape shortcut shares the Back button's behavior.
MaterialPageRoute<T> openCamPageRoute<T>({required WidgetBuilder builder}) =>
    MaterialPageRoute<T>(
      builder: (context) => CallbackShortcuts(
        bindings: {
          const SingleActivator(
            LogicalKeyboardKey.escape,
            includeRepeats: false,
          ): () =>
              Navigator.maybePop(context),
        },
        child: Focus(autofocus: true, child: Builder(builder: builder)),
      ),
    );
