import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Saisie des caractères faits avec AltGr dans le navigateur (Windows, AZERTY…).
///
/// Sur un clavier AZERTY, « @ » se tape avec AltGr + à, « # » avec AltGr + 3,
/// « | » avec AltGr + 6, « € » avec AltGr + E, etc. Le navigateur annonce AltGr
/// comme Ctrl + Alt : Flutter web le prend pour un raccourci clavier et le
/// caractère n'arrive jamais dans le champ. Ici, on l'insère nous-mêmes dans le
/// champ qui a le focus (en respectant ses filtres de saisie).
void enableAltGrInput() {
  if (!kIsWeb) return;
  HardwareKeyboard.instance.addHandler(_onKey);
}

bool _onKey(KeyEvent event) {
  if (event is KeyUpEvent) return false;
  final keyboard = HardwareKeyboard.instance;
  final altGr = keyboard.logicalKeysPressed.contains(
    LogicalKeyboardKey.altGraph,
  );
  if (!altGr && !(keyboard.isControlPressed && keyboard.isAltPressed)) {
    return false;
  }
  final char = event.character;
  if (char == null ||
      char.isEmpty ||
      char.runes.any((r) => r < 0x20 || r == 0x7f)) {
    return false;
  }
  final context = FocusManager.instance.primaryFocus?.context;
  final editable = context?.findAncestorStateOfType<EditableTextState>();
  if (editable == null || editable.widget.readOnly) return false;
  final value = editable.textEditingValue;
  final selection = value.selection.isValid
      ? value.selection
      : TextSelection.collapsed(offset: value.text.length);
  final text = value.text.replaceRange(selection.start, selection.end, char);
  editable.userUpdateTextEditingValue(
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: selection.start + char.length),
    ),
    SelectionChangedCause.keyboard,
  );
  return true;
}
