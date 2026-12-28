# Every target works with the Flutter of .fvmrc on the PATH.
.PHONY: run-dev runner-build format analyze test protocol check apk

run-dev:
	flutter run --flavor dev

# After a change to a route, a freezed state or a model: writes *.gr.dart and
# *.freezed.dart. They are committed.
runner-build:
	dart run build_runner build --delete-conflicting-outputs

format:
	dart format lib test tool

analyze:
	flutter analyze --no-fatal-infos

test:
	flutter test

# The connection against a fake PC, without Flutter.
protocol:
	dart run tool/protocol_check.dart

check: format analyze test protocol

apk:
	flutter build apk --release --flavor prod --target-platform android-arm64
