import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../form_builder_tester.dart';

void main() {
  group('FormBuilderTextField -', () {
    testWidgets('Hello Planet', (WidgetTester tester) async {
      const newTextValue = 'Hello 🪐';
      const textFieldName = 'text1';
      final testWidget = FormBuilderTextField(name: textFieldName);
      final widgetFinder = find.byWidget(testWidget);

      await tester.pumpWidget(buildTestableFieldWidget(testWidget));
      expect(formSave(), isTrue);
      expect(formValue(textFieldName), isNull);
      await tester.enterText(widgetFinder, newTextValue);
      expect(formSave(), isTrue);
      expect(formValue(textFieldName), equals(newTextValue));
      await tester.enterText(widgetFinder, '');
      expect(formSave(), isTrue);
      expect(formValue(textFieldName), isEmpty);
    });
    testWidgets(
      'without initialValue',
      (tester) => _testFormBuilderTextFieldWithInitialValue(tester),
    );
    testWidgets(
      'has initialValue on Field',
      (tester) => _testFormBuilderTextFieldWithInitialValue(
        tester,
        initialValueOnField: 'ok',
      ),
    );
    testWidgets(
      'has initialValue on Form',
      (tester) => _testFormBuilderTextFieldWithInitialValue(
        tester,
        initialValueOnForm: 'ok',
      ),
    );

    testWidgets(
      'triggers onTapOutside',
      (tester) => _testFormBuilderTextFieldOnTapOutsideCallback(tester),
    );
    testWidgets('When press tab, field will be focused', (
      WidgetTester tester,
    ) async {
      const widgetName = 'cb1';
      var testWidget = FormBuilderTextField(name: widgetName);
      final widgetFinder = find.byWidget(testWidget);

      await tester.pumpWidget(buildTestableFieldWidget(testWidget));
      final focusNode =
          formKey.currentState?.fields[widgetName]?.effectiveFocusNode;

      expect(formSave(), isTrue);
      expect(formValue(widgetName), isNull);
      expect(Focus.of(tester.element(widgetFinder)).hasFocus, false);
      expect(focusNode?.hasFocus, false);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(widgetFinder)).hasFocus, true);
      expect(focusNode?.hasFocus, true);
    });
    testWidgets('reset restores the controller text the field started with', (
      tester,
    ) async {
      const textFieldName = 'text1';
      final controller = TextEditingController(text: 'initial');
      addTearDown(controller.dispose);
      Widget build() => buildTestableFieldWidget(
        FormBuilderTextField(name: textFieldName, controller: controller),
      );

      await tester.pumpWidget(build());
      await tester.enterText(find.byType(TextField), 'typed');
      await tester.pumpWidget(build());
      expect(formKey.currentState!.fields[textFieldName]!.isDirty, isTrue);

      formKey.currentState!.reset();
      await tester.pump();

      expect(controller.text, 'initial');
      expect(formInstantValue(textFieldName), 'initial');
      expect(formKey.currentState!.fields[textFieldName]!.isDirty, isFalse);
    });
    testWidgets('text set on the controller later is not the reset target', (
      tester,
    ) async {
      const textFieldName = 'text1';
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      Widget build() => buildTestableFieldWidget(
        FormBuilderTextField(name: textFieldName, controller: controller),
      );

      await tester.pumpWidget(build());
      controller.text = 'loaded';
      await tester.pumpWidget(build());
      expect(formInstantValue(textFieldName), 'loaded');
      expect(formKey.currentState!.fields[textFieldName]!.isDirty, isTrue);

      formKey.currentState!.reset();
      await tester.pump();

      expect(controller.text, isEmpty);
      expect(formInstantValue(textFieldName), isEmpty);
    });
    testWidgets('a swapped controller is the new value and reset target', (
      tester,
    ) async {
      const textFieldName = 'text1';
      final controllerA = TextEditingController(text: 'A');
      final controllerB = TextEditingController(text: 'B');
      addTearDown(controllerA.dispose);
      addTearDown(controllerB.dispose);
      Widget build(TextEditingController controller) =>
          buildTestableFieldWidget(
            FormBuilderTextField(name: textFieldName, controller: controller),
          );
      FormBuilderFieldState field() =>
          formKey.currentState!.fields[textFieldName]!;

      await tester.pumpWidget(build(controllerA));
      await tester.enterText(find.byType(TextField), 'typed');
      formKey.currentState!.reset();
      await tester.pump();
      await tester.pumpWidget(build(controllerB));
      expect(formInstantValue(textFieldName), 'B');
      expect(field().isDirty, isFalse);

      controllerB.text = 'new';
      await tester.pump();
      expect(formInstantValue(textFieldName), 'new');
      expect(field().isDirty, isTrue);
      controllerA.text = 'stale';
      await tester.pump();
      expect(formInstantValue(textFieldName), 'new');

      formKey.currentState!.reset();
      await tester.pump();
      expect(controllerB.text, 'B');
      expect(controllerA.text, 'stale');
      expect(formInstantValue(textFieldName), 'B');
    });
    testWidgets('a field can gain and drop a controller', (tester) async {
      const textFieldName = 'text1';
      final controller = TextEditingController(text: 'given');
      addTearDown(controller.dispose);
      Widget build(TextEditingController? controller) =>
          buildTestableFieldWidget(
            FormBuilderTextField(name: textFieldName, controller: controller),
          );

      await tester.pumpWidget(build(null));
      await tester.enterText(find.byType(TextField), 'typed');
      await tester.pumpWidget(build(controller));
      expect(formInstantValue(textFieldName), 'given');

      await tester.pumpWidget(build(null));
      expect(formKey.currentState!.fields[textFieldName]!.isDirty, isTrue);
      await tester.enterText(find.byType(TextField), 'own');
      expect(formInstantValue(textFieldName), 'own');
      expect(controller.text, 'given');
      expect(tester.takeException(), isNull);
    });
    testWidgets('a controller swap may rebuild the form from onChanged', (
      tester,
    ) async {
      const textFieldName = 'text1';
      final controllerA = TextEditingController(text: 'A');
      final controllerB = TextEditingController(text: 'B');
      addTearDown(controllerA.dispose);
      addTearDown(controllerB.dispose);
      var controller = controllerA;
      var changes = 0;
      late StateSetter setHost;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHost = setState;
                return FormBuilder(
                  key: formKey,
                  onChanged: () => setState(() => changes++),
                  child: FormBuilderTextField(
                    name: textFieldName,
                    controller: controller,
                  ),
                );
              },
            ),
          ),
        ),
      );

      setHost(() => controller = controllerB);
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(formInstantValue(textFieldName), 'B');
      expect(changes, greaterThan(0));
    });
    testWidgets('a controller made in build does not rebuild in a loop', (
      tester,
    ) async {
      var builds = 0;
      late StateSetter setHost;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHost = setState;
                builds++;
                return FormBuilder(
                  key: formKey,
                  onChanged: () => setState(() {}),
                  child: FormBuilderTextField(
                    name: 'text1',
                    controller: TextEditingController(),
                  ),
                );
              },
            ),
          ),
        ),
      );

      builds = 0;
      setHost(() {});
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(builds, 1);
    });
    testWidgets('a swapped controller text is validated and reported', (
      tester,
    ) async {
      const textFieldName = 'text1';
      final controllerA = TextEditingController(text: 'valid');
      final controllerB = TextEditingController();
      addTearDown(controllerA.dispose);
      addTearDown(controllerB.dispose);
      final reported = <String?>[];
      Widget build(TextEditingController controller) =>
          buildTestableFieldWidget(
            FormBuilderTextField(
              name: textFieldName,
              controller: controller,
              autovalidateMode: AutovalidateMode.always,
              validator: (value) =>
                  value == null || value.isEmpty ? 'required' : null,
              onChanged: reported.add,
            ),
          );

      await tester.pumpWidget(build(controllerA));
      expect(find.text('required'), findsNothing);
      await tester.pumpWidget(build(controllerB));
      await tester.pump();

      expect(find.text('required'), findsOneWidget);
      expect(reported, ['']);
    });
    testWidgets('forceErrorText should show error', (
      WidgetTester tester,
    ) async {
      const errorText = 'Force error message';
      const textFieldName = 'text1';
      final testWidget = FormBuilderTextField(
        name: textFieldName,
        forceErrorText: errorText,
      );
      await tester.pumpWidget(buildTestableFieldWidget(testWidget));
      await tester.pumpAndSettle();

      expect(find.text(errorText), findsOneWidget);
    });
  });
}

Future<void> _testFormBuilderTextFieldWithInitialValue(
  WidgetTester tester, {
  String? initialValueOnField,
  String? initialValueOnForm,
}) async {
  int changedCount = 0;
  const newTextValue = 'Hello 🪐';
  const textFieldName = 'text1';

  var testWidget = FormBuilderTextField(
    name: textFieldName,
    initialValue: initialValueOnField,
    onChanged: (String? value) => changedCount++,
  );
  await tester.pumpWidget(
    buildTestableFieldWidget(
      testWidget,
      initialValue: {textFieldName: initialValueOnForm},
    ),
  );
  expect(formSave(), isTrue);
  expect(formValue(textFieldName), initialValueOnField ?? initialValueOnForm);
  expect(changedCount, 0);

  await tester.enterText(find.byWidget(testWidget), newTextValue);
  expect(formSave(), isTrue);
  expect(formValue(textFieldName), newTextValue);

  expect(changedCount, 1);
}

Future<void> _testFormBuilderTextFieldOnTapOutsideCallback(
  WidgetTester tester,
) async {
  const textFieldName = 'Hello 🪐';
  bool triggered = false;

  var testWidget = FormBuilderTextField(
    name: textFieldName,
    onTapOutside: (event) => triggered = true,
  );
  await tester.pumpWidget(buildTestableFieldWidget(testWidget));
  final textField = tester.firstWidget(find.byType(TextField)) as TextField;
  textField.onTapOutside?.call(const PointerDownEvent());
  expect(triggered, true);
}
