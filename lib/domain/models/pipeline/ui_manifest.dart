
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

class UiScreen {
  UiScreen.fromJson(Json j)
    : name = text(j, 'name'),
      path = text(j, 'path'),
      width = number(j, 'width'),
      height = number(j, 'height'),
      flows = strings(j['flows']);
  final String name, path;
  final int width, height;
  final List<String> flows;
}

class UiManifest {
  UiManifest.fromJson(Json j)
    : design = text(j, 'design'),
      version = text(j, 'version'),
      drawing = j['drawing'] == true,
      screens = objects(j['screens']).map(UiScreen.fromJson).toList();
  final String design, version;

  /// The PC is still drawing: screens without a picture get one later.
  final bool drawing;
  final List<UiScreen> screens;
}
