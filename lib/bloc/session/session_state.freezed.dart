// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionState {

 SessionView get view;/// The CLI's transcript, when Buddy can read it; otherwise the screen.
 List<ChatItem>? get transcript; List<ChatItem> get screenItems; ScreenInfo get info;/// Whether [info] is newer than the PC's last word on the session.
 bool get screenCurrent;/// Last model the screen named; the banner scrolls away, the model stays.
 String get model;/// Sent while the agent worked: the CLI holds them until its turn ends.
 List<QueuedMessage> get queued;/// The CLI command sent from here whose output is shown as a card.
 CliPanel? get panel;/// The terminal's used width.
 int get cols;/// Sticky modifiers for the next terminal key, and the terminal's keys.
 bool get ctrl; bool get alt; bool get moreKeys;// The message being written.
 List<PendingImage> get images; List<PendingFile> get files; bool get sending;/// Counts the messages sent, for the chat to scroll down.
 int get sent;/// A session command (stop, restart) is on its way.
 bool get commandPending;// The summary view.
 bool get loading; Object? get loadError; String get markdown; bool get summaryTruncated;
/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionStateCopyWith<SessionState> get copyWith => _$SessionStateCopyWithImpl<SessionState>(this as SessionState, _$identity);





@override
String toString() {
  return 'SessionState(view: $view, transcript: $transcript, screenItems: $screenItems, info: $info, screenCurrent: $screenCurrent, model: $model, queued: $queued, panel: $panel, cols: $cols, ctrl: $ctrl, alt: $alt, moreKeys: $moreKeys, images: $images, files: $files, sending: $sending, sent: $sent, commandPending: $commandPending, loading: $loading, loadError: $loadError, markdown: $markdown, summaryTruncated: $summaryTruncated)';
}


}

/// @nodoc
abstract mixin class $SessionStateCopyWith<$Res>  {
  factory $SessionStateCopyWith(SessionState value, $Res Function(SessionState) _then) = _$SessionStateCopyWithImpl;
@useResult
$Res call({
 SessionView view, List<ChatItem>? transcript, List<ChatItem> screenItems, ScreenInfo info, bool screenCurrent, String model, List<QueuedMessage> queued, CliPanel? panel, int cols, bool ctrl, bool alt, bool moreKeys, List<PendingImage> images, List<PendingFile> files, bool sending, int sent, bool commandPending, bool loading, Object? loadError, String markdown, bool summaryTruncated
});




}
/// @nodoc
class _$SessionStateCopyWithImpl<$Res>
    implements $SessionStateCopyWith<$Res> {
  _$SessionStateCopyWithImpl(this._self, this._then);

  final SessionState _self;
  final $Res Function(SessionState) _then;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? view = null,Object? transcript = freezed,Object? screenItems = null,Object? info = null,Object? screenCurrent = null,Object? model = null,Object? queued = null,Object? panel = freezed,Object? cols = null,Object? ctrl = null,Object? alt = null,Object? moreKeys = null,Object? images = null,Object? files = null,Object? sending = null,Object? sent = null,Object? commandPending = null,Object? loading = null,Object? loadError = freezed,Object? markdown = null,Object? summaryTruncated = null,}) {
  return _then(_self.copyWith(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as SessionView,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as List<ChatItem>?,screenItems: null == screenItems ? _self.screenItems : screenItems // ignore: cast_nullable_to_non_nullable
as List<ChatItem>,info: null == info ? _self.info : info // ignore: cast_nullable_to_non_nullable
as ScreenInfo,screenCurrent: null == screenCurrent ? _self.screenCurrent : screenCurrent // ignore: cast_nullable_to_non_nullable
as bool,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,queued: null == queued ? _self.queued : queued // ignore: cast_nullable_to_non_nullable
as List<QueuedMessage>,panel: freezed == panel ? _self.panel : panel // ignore: cast_nullable_to_non_nullable
as CliPanel?,cols: null == cols ? _self.cols : cols // ignore: cast_nullable_to_non_nullable
as int,ctrl: null == ctrl ? _self.ctrl : ctrl // ignore: cast_nullable_to_non_nullable
as bool,alt: null == alt ? _self.alt : alt // ignore: cast_nullable_to_non_nullable
as bool,moreKeys: null == moreKeys ? _self.moreKeys : moreKeys // ignore: cast_nullable_to_non_nullable
as bool,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<PendingImage>,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<PendingFile>,sending: null == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as bool,sent: null == sent ? _self.sent : sent // ignore: cast_nullable_to_non_nullable
as int,commandPending: null == commandPending ? _self.commandPending : commandPending // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,loadError: freezed == loadError ? _self.loadError : loadError ,markdown: null == markdown ? _self.markdown : markdown // ignore: cast_nullable_to_non_nullable
as String,summaryTruncated: null == summaryTruncated ? _self.summaryTruncated : summaryTruncated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionState].
extension SessionStatePatterns on SessionState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionState value)  $default,){
final _that = this;
switch (_that) {
case _SessionState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionState value)?  $default,){
final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SessionView view,  List<ChatItem>? transcript,  List<ChatItem> screenItems,  ScreenInfo info,  bool screenCurrent,  String model,  List<QueuedMessage> queued,  CliPanel? panel,  int cols,  bool ctrl,  bool alt,  bool moreKeys,  List<PendingImage> images,  List<PendingFile> files,  bool sending,  int sent,  bool commandPending,  bool loading,  Object? loadError,  String markdown,  bool summaryTruncated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that.view,_that.transcript,_that.screenItems,_that.info,_that.screenCurrent,_that.model,_that.queued,_that.panel,_that.cols,_that.ctrl,_that.alt,_that.moreKeys,_that.images,_that.files,_that.sending,_that.sent,_that.commandPending,_that.loading,_that.loadError,_that.markdown,_that.summaryTruncated);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SessionView view,  List<ChatItem>? transcript,  List<ChatItem> screenItems,  ScreenInfo info,  bool screenCurrent,  String model,  List<QueuedMessage> queued,  CliPanel? panel,  int cols,  bool ctrl,  bool alt,  bool moreKeys,  List<PendingImage> images,  List<PendingFile> files,  bool sending,  int sent,  bool commandPending,  bool loading,  Object? loadError,  String markdown,  bool summaryTruncated)  $default,) {final _that = this;
switch (_that) {
case _SessionState():
return $default(_that.view,_that.transcript,_that.screenItems,_that.info,_that.screenCurrent,_that.model,_that.queued,_that.panel,_that.cols,_that.ctrl,_that.alt,_that.moreKeys,_that.images,_that.files,_that.sending,_that.sent,_that.commandPending,_that.loading,_that.loadError,_that.markdown,_that.summaryTruncated);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SessionView view,  List<ChatItem>? transcript,  List<ChatItem> screenItems,  ScreenInfo info,  bool screenCurrent,  String model,  List<QueuedMessage> queued,  CliPanel? panel,  int cols,  bool ctrl,  bool alt,  bool moreKeys,  List<PendingImage> images,  List<PendingFile> files,  bool sending,  int sent,  bool commandPending,  bool loading,  Object? loadError,  String markdown,  bool summaryTruncated)?  $default,) {final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that.view,_that.transcript,_that.screenItems,_that.info,_that.screenCurrent,_that.model,_that.queued,_that.panel,_that.cols,_that.ctrl,_that.alt,_that.moreKeys,_that.images,_that.files,_that.sending,_that.sent,_that.commandPending,_that.loading,_that.loadError,_that.markdown,_that.summaryTruncated);case _:
  return null;

}
}

}

/// @nodoc


class _SessionState extends SessionState {
  const _SessionState({this.view = SessionView.chat, this.transcript, this.screenItems = const <ChatItem>[], this.info = const ScreenInfo(), this.screenCurrent = false, this.model = '', this.queued = const <QueuedMessage>[], this.panel, this.cols = 80, this.ctrl = false, this.alt = false, this.moreKeys = true, this.images = const <PendingImage>[], this.files = const <PendingFile>[], this.sending = false, this.sent = 0, this.commandPending = false, this.loading = false, this.loadError, this.markdown = '', this.summaryTruncated = false}): super._();
  

@override@JsonKey() final  SessionView view;
/// The CLI's transcript, when Buddy can read it; otherwise the screen.
@override final  List<ChatItem>? transcript;
@override@JsonKey() final  List<ChatItem> screenItems;
@override@JsonKey() final  ScreenInfo info;
/// Whether [info] is newer than the PC's last word on the session.
@override@JsonKey() final  bool screenCurrent;
/// Last model the screen named; the banner scrolls away, the model stays.
@override@JsonKey() final  String model;
/// Sent while the agent worked: the CLI holds them until its turn ends.
@override@JsonKey() final  List<QueuedMessage> queued;
/// The CLI command sent from here whose output is shown as a card.
@override final  CliPanel? panel;
/// The terminal's used width.
@override@JsonKey() final  int cols;
/// Sticky modifiers for the next terminal key, and the terminal's keys.
@override@JsonKey() final  bool ctrl;
@override@JsonKey() final  bool alt;
@override@JsonKey() final  bool moreKeys;
// The message being written.
@override@JsonKey() final  List<PendingImage> images;
@override@JsonKey() final  List<PendingFile> files;
@override@JsonKey() final  bool sending;
/// Counts the messages sent, for the chat to scroll down.
@override@JsonKey() final  int sent;
/// A session command (stop, restart) is on its way.
@override@JsonKey() final  bool commandPending;
// The summary view.
@override@JsonKey() final  bool loading;
@override final  Object? loadError;
@override@JsonKey() final  String markdown;
@override@JsonKey() final  bool summaryTruncated;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionStateCopyWith<_SessionState> get copyWith => __$SessionStateCopyWithImpl<_SessionState>(this, _$identity);





@override
String toString() {
  return 'SessionState(view: $view, transcript: $transcript, screenItems: $screenItems, info: $info, screenCurrent: $screenCurrent, model: $model, queued: $queued, panel: $panel, cols: $cols, ctrl: $ctrl, alt: $alt, moreKeys: $moreKeys, images: $images, files: $files, sending: $sending, sent: $sent, commandPending: $commandPending, loading: $loading, loadError: $loadError, markdown: $markdown, summaryTruncated: $summaryTruncated)';
}


}

/// @nodoc
abstract mixin class _$SessionStateCopyWith<$Res> implements $SessionStateCopyWith<$Res> {
  factory _$SessionStateCopyWith(_SessionState value, $Res Function(_SessionState) _then) = __$SessionStateCopyWithImpl;
@override @useResult
$Res call({
 SessionView view, List<ChatItem>? transcript, List<ChatItem> screenItems, ScreenInfo info, bool screenCurrent, String model, List<QueuedMessage> queued, CliPanel? panel, int cols, bool ctrl, bool alt, bool moreKeys, List<PendingImage> images, List<PendingFile> files, bool sending, int sent, bool commandPending, bool loading, Object? loadError, String markdown, bool summaryTruncated
});




}
/// @nodoc
class __$SessionStateCopyWithImpl<$Res>
    implements _$SessionStateCopyWith<$Res> {
  __$SessionStateCopyWithImpl(this._self, this._then);

  final _SessionState _self;
  final $Res Function(_SessionState) _then;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? view = null,Object? transcript = freezed,Object? screenItems = null,Object? info = null,Object? screenCurrent = null,Object? model = null,Object? queued = null,Object? panel = freezed,Object? cols = null,Object? ctrl = null,Object? alt = null,Object? moreKeys = null,Object? images = null,Object? files = null,Object? sending = null,Object? sent = null,Object? commandPending = null,Object? loading = null,Object? loadError = freezed,Object? markdown = null,Object? summaryTruncated = null,}) {
  return _then(_SessionState(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as SessionView,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as List<ChatItem>?,screenItems: null == screenItems ? _self.screenItems : screenItems // ignore: cast_nullable_to_non_nullable
as List<ChatItem>,info: null == info ? _self.info : info // ignore: cast_nullable_to_non_nullable
as ScreenInfo,screenCurrent: null == screenCurrent ? _self.screenCurrent : screenCurrent // ignore: cast_nullable_to_non_nullable
as bool,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,queued: null == queued ? _self.queued : queued // ignore: cast_nullable_to_non_nullable
as List<QueuedMessage>,panel: freezed == panel ? _self.panel : panel // ignore: cast_nullable_to_non_nullable
as CliPanel?,cols: null == cols ? _self.cols : cols // ignore: cast_nullable_to_non_nullable
as int,ctrl: null == ctrl ? _self.ctrl : ctrl // ignore: cast_nullable_to_non_nullable
as bool,alt: null == alt ? _self.alt : alt // ignore: cast_nullable_to_non_nullable
as bool,moreKeys: null == moreKeys ? _self.moreKeys : moreKeys // ignore: cast_nullable_to_non_nullable
as bool,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<PendingImage>,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<PendingFile>,sending: null == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as bool,sent: null == sent ? _self.sent : sent // ignore: cast_nullable_to_non_nullable
as int,commandPending: null == commandPending ? _self.commandPending : commandPending // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,loadError: freezed == loadError ? _self.loadError : loadError ,markdown: null == markdown ? _self.markdown : markdown // ignore: cast_nullable_to_non_nullable
as String,summaryTruncated: null == summaryTruncated ? _self.summaryTruncated : summaryTruncated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
