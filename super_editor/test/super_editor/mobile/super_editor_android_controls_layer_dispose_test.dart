import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_test_runners/flutter_test_runners.dart';
import 'package:super_editor/super_editor.dart';
import 'package:super_editor/super_editor_test.dart';

void main() {
  group("SuperEditor > Android > controls layer >", () {
    testWidgetsOnAndroid("stops listening to the controls controller when disposed", (tester) async {
      final document = MutableDocument(
        nodes: [
          ParagraphNode(id: "1", text: AttributedText("Lorem ipsum dolor sit amet")),
        ],
      );
      final composer = MutableDocumentComposer();
      final editor = createDefaultDocumentEditor(document: document, composer: composer);

      // Changing the key recreates the handles layer inside the same
      // SuperEditor, which keeps its controls controller.
      final layerKey = ValueNotifier(0);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: layerKey,
              builder: (context, key, _) => SuperEditor(
                editor: editor,
                gestureMode: DocumentGestureMode.android,
                documentOverlayBuilders: [
                  _KeyedAndroidHandlesLayerBuilder(ValueKey(key)),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tapInParagraph("1", 5);
      await tester.pumpAndSettle();

      layerKey.value = 1;
      await tester.pumpAndSettle();

      // Moving the caret makes it jump to opaque. A disposed layer that still
      // listens would use its disposed blink controller and throw.
      await tester.tapInParagraph("1", 15);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(SuperEditorInspector.findDocumentSelection(), isNotNull);
    });
  });
}

class _KeyedAndroidHandlesLayerBuilder implements SuperEditorLayerBuilder {
  const _KeyedAndroidHandlesLayerBuilder(this.key);

  final Key key;

  @override
  ContentLayerWidget build(BuildContext context, SuperEditorContext editContext) {
    return AndroidHandlesDocumentLayer(
      key: key,
      document: editContext.document,
      documentLayout: editContext.documentLayout,
      selection: editContext.composer.selectionNotifier,
      changeSelection: (newSelection, changeType, reason) {
        editContext.editor.execute([
          ChangeSelectionRequest(newSelection, changeType, reason),
        ]);
      },
    );
  }
}
