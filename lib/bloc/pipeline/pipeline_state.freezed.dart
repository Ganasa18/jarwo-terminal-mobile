// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pipeline_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PipelineState {

/// The workspace on the PC (its path), as `workspaces` lists it.
 String get root; List<BlueprintSummary> get blueprints;/// Interview questions waiting in this workspace.
 List<InterviewQuestion> get questions;/// How this workspace's agents are set up on the PC; null when unknown.
 AgentSetup? get setup;/// The other workspaces' lists by path, for Activity.
 Map<String, PipelineList> get elsewhere; bool get listLoading; String? get listError; int get listSyncedMs;/// The blueprint on screen; its data stays as a cache while offline.
 String get openName; PipelineSnapshot? get snapshot; BlueprintSpec? get spec; bool get openLoading; String? get openError; int get openSyncedMs;/// Buttons whose action is on its way to the PC.
 Set<String> get busy; List<UncertainAction> get uncertain; bool get online; Set<String> get capabilities; bool get demo;
/// Create a copy of PipelineState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PipelineStateCopyWith<PipelineState> get copyWith => _$PipelineStateCopyWithImpl<PipelineState>(this as PipelineState, _$identity);





@override
String toString() {
  return 'PipelineState(root: $root, blueprints: $blueprints, questions: $questions, setup: $setup, elsewhere: $elsewhere, listLoading: $listLoading, listError: $listError, listSyncedMs: $listSyncedMs, openName: $openName, snapshot: $snapshot, spec: $spec, openLoading: $openLoading, openError: $openError, openSyncedMs: $openSyncedMs, busy: $busy, uncertain: $uncertain, online: $online, capabilities: $capabilities, demo: $demo)';
}


}

/// @nodoc
abstract mixin class $PipelineStateCopyWith<$Res>  {
  factory $PipelineStateCopyWith(PipelineState value, $Res Function(PipelineState) _then) = _$PipelineStateCopyWithImpl;
@useResult
$Res call({
 String root, List<BlueprintSummary> blueprints, List<InterviewQuestion> questions, AgentSetup? setup, Map<String, PipelineList> elsewhere, bool listLoading, String? listError, int listSyncedMs, String openName, PipelineSnapshot? snapshot, BlueprintSpec? spec, bool openLoading, String? openError, int openSyncedMs, Set<String> busy, List<UncertainAction> uncertain, bool online, Set<String> capabilities, bool demo
});




}
/// @nodoc
class _$PipelineStateCopyWithImpl<$Res>
    implements $PipelineStateCopyWith<$Res> {
  _$PipelineStateCopyWithImpl(this._self, this._then);

  final PipelineState _self;
  final $Res Function(PipelineState) _then;

/// Create a copy of PipelineState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? root = null,Object? blueprints = null,Object? questions = null,Object? setup = freezed,Object? elsewhere = null,Object? listLoading = null,Object? listError = freezed,Object? listSyncedMs = null,Object? openName = null,Object? snapshot = freezed,Object? spec = freezed,Object? openLoading = null,Object? openError = freezed,Object? openSyncedMs = null,Object? busy = null,Object? uncertain = null,Object? online = null,Object? capabilities = null,Object? demo = null,}) {
  return _then(_self.copyWith(
root: null == root ? _self.root : root // ignore: cast_nullable_to_non_nullable
as String,blueprints: null == blueprints ? _self.blueprints : blueprints // ignore: cast_nullable_to_non_nullable
as List<BlueprintSummary>,questions: null == questions ? _self.questions : questions // ignore: cast_nullable_to_non_nullable
as List<InterviewQuestion>,setup: freezed == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as AgentSetup?,elsewhere: null == elsewhere ? _self.elsewhere : elsewhere // ignore: cast_nullable_to_non_nullable
as Map<String, PipelineList>,listLoading: null == listLoading ? _self.listLoading : listLoading // ignore: cast_nullable_to_non_nullable
as bool,listError: freezed == listError ? _self.listError : listError // ignore: cast_nullable_to_non_nullable
as String?,listSyncedMs: null == listSyncedMs ? _self.listSyncedMs : listSyncedMs // ignore: cast_nullable_to_non_nullable
as int,openName: null == openName ? _self.openName : openName // ignore: cast_nullable_to_non_nullable
as String,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as PipelineSnapshot?,spec: freezed == spec ? _self.spec : spec // ignore: cast_nullable_to_non_nullable
as BlueprintSpec?,openLoading: null == openLoading ? _self.openLoading : openLoading // ignore: cast_nullable_to_non_nullable
as bool,openError: freezed == openError ? _self.openError : openError // ignore: cast_nullable_to_non_nullable
as String?,openSyncedMs: null == openSyncedMs ? _self.openSyncedMs : openSyncedMs // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as Set<String>,uncertain: null == uncertain ? _self.uncertain : uncertain // ignore: cast_nullable_to_non_nullable
as List<UncertainAction>,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as Set<String>,demo: null == demo ? _self.demo : demo // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PipelineState].
extension PipelineStatePatterns on PipelineState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PipelineState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PipelineState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PipelineState value)  $default,){
final _that = this;
switch (_that) {
case _PipelineState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PipelineState value)?  $default,){
final _that = this;
switch (_that) {
case _PipelineState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String root,  List<BlueprintSummary> blueprints,  List<InterviewQuestion> questions,  AgentSetup? setup,  Map<String, PipelineList> elsewhere,  bool listLoading,  String? listError,  int listSyncedMs,  String openName,  PipelineSnapshot? snapshot,  BlueprintSpec? spec,  bool openLoading,  String? openError,  int openSyncedMs,  Set<String> busy,  List<UncertainAction> uncertain,  bool online,  Set<String> capabilities,  bool demo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PipelineState() when $default != null:
return $default(_that.root,_that.blueprints,_that.questions,_that.setup,_that.elsewhere,_that.listLoading,_that.listError,_that.listSyncedMs,_that.openName,_that.snapshot,_that.spec,_that.openLoading,_that.openError,_that.openSyncedMs,_that.busy,_that.uncertain,_that.online,_that.capabilities,_that.demo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String root,  List<BlueprintSummary> blueprints,  List<InterviewQuestion> questions,  AgentSetup? setup,  Map<String, PipelineList> elsewhere,  bool listLoading,  String? listError,  int listSyncedMs,  String openName,  PipelineSnapshot? snapshot,  BlueprintSpec? spec,  bool openLoading,  String? openError,  int openSyncedMs,  Set<String> busy,  List<UncertainAction> uncertain,  bool online,  Set<String> capabilities,  bool demo)  $default,) {final _that = this;
switch (_that) {
case _PipelineState():
return $default(_that.root,_that.blueprints,_that.questions,_that.setup,_that.elsewhere,_that.listLoading,_that.listError,_that.listSyncedMs,_that.openName,_that.snapshot,_that.spec,_that.openLoading,_that.openError,_that.openSyncedMs,_that.busy,_that.uncertain,_that.online,_that.capabilities,_that.demo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String root,  List<BlueprintSummary> blueprints,  List<InterviewQuestion> questions,  AgentSetup? setup,  Map<String, PipelineList> elsewhere,  bool listLoading,  String? listError,  int listSyncedMs,  String openName,  PipelineSnapshot? snapshot,  BlueprintSpec? spec,  bool openLoading,  String? openError,  int openSyncedMs,  Set<String> busy,  List<UncertainAction> uncertain,  bool online,  Set<String> capabilities,  bool demo)?  $default,) {final _that = this;
switch (_that) {
case _PipelineState() when $default != null:
return $default(_that.root,_that.blueprints,_that.questions,_that.setup,_that.elsewhere,_that.listLoading,_that.listError,_that.listSyncedMs,_that.openName,_that.snapshot,_that.spec,_that.openLoading,_that.openError,_that.openSyncedMs,_that.busy,_that.uncertain,_that.online,_that.capabilities,_that.demo);case _:
  return null;

}
}

}

/// @nodoc


class _PipelineState extends PipelineState {
  const _PipelineState({this.root = '', this.blueprints = const <BlueprintSummary>[], this.questions = const <InterviewQuestion>[], this.setup, this.elsewhere = const <String, PipelineList>{}, this.listLoading = false, this.listError, this.listSyncedMs = 0, this.openName = '', this.snapshot, this.spec, this.openLoading = false, this.openError, this.openSyncedMs = 0, this.busy = const <String>{}, this.uncertain = const <UncertainAction>[], this.online = false, this.capabilities = const <String>{}, this.demo = false}): super._();
  

/// The workspace on the PC (its path), as `workspaces` lists it.
@override@JsonKey() final  String root;
@override@JsonKey() final  List<BlueprintSummary> blueprints;
/// Interview questions waiting in this workspace.
@override@JsonKey() final  List<InterviewQuestion> questions;
/// How this workspace's agents are set up on the PC; null when unknown.
@override final  AgentSetup? setup;
/// The other workspaces' lists by path, for Activity.
@override@JsonKey() final  Map<String, PipelineList> elsewhere;
@override@JsonKey() final  bool listLoading;
@override final  String? listError;
@override@JsonKey() final  int listSyncedMs;
/// The blueprint on screen; its data stays as a cache while offline.
@override@JsonKey() final  String openName;
@override final  PipelineSnapshot? snapshot;
@override final  BlueprintSpec? spec;
@override@JsonKey() final  bool openLoading;
@override final  String? openError;
@override@JsonKey() final  int openSyncedMs;
/// Buttons whose action is on its way to the PC.
@override@JsonKey() final  Set<String> busy;
@override@JsonKey() final  List<UncertainAction> uncertain;
@override@JsonKey() final  bool online;
@override@JsonKey() final  Set<String> capabilities;
@override@JsonKey() final  bool demo;

/// Create a copy of PipelineState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PipelineStateCopyWith<_PipelineState> get copyWith => __$PipelineStateCopyWithImpl<_PipelineState>(this, _$identity);





@override
String toString() {
  return 'PipelineState(root: $root, blueprints: $blueprints, questions: $questions, setup: $setup, elsewhere: $elsewhere, listLoading: $listLoading, listError: $listError, listSyncedMs: $listSyncedMs, openName: $openName, snapshot: $snapshot, spec: $spec, openLoading: $openLoading, openError: $openError, openSyncedMs: $openSyncedMs, busy: $busy, uncertain: $uncertain, online: $online, capabilities: $capabilities, demo: $demo)';
}


}

/// @nodoc
abstract mixin class _$PipelineStateCopyWith<$Res> implements $PipelineStateCopyWith<$Res> {
  factory _$PipelineStateCopyWith(_PipelineState value, $Res Function(_PipelineState) _then) = __$PipelineStateCopyWithImpl;
@override @useResult
$Res call({
 String root, List<BlueprintSummary> blueprints, List<InterviewQuestion> questions, AgentSetup? setup, Map<String, PipelineList> elsewhere, bool listLoading, String? listError, int listSyncedMs, String openName, PipelineSnapshot? snapshot, BlueprintSpec? spec, bool openLoading, String? openError, int openSyncedMs, Set<String> busy, List<UncertainAction> uncertain, bool online, Set<String> capabilities, bool demo
});




}
/// @nodoc
class __$PipelineStateCopyWithImpl<$Res>
    implements _$PipelineStateCopyWith<$Res> {
  __$PipelineStateCopyWithImpl(this._self, this._then);

  final _PipelineState _self;
  final $Res Function(_PipelineState) _then;

/// Create a copy of PipelineState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? root = null,Object? blueprints = null,Object? questions = null,Object? setup = freezed,Object? elsewhere = null,Object? listLoading = null,Object? listError = freezed,Object? listSyncedMs = null,Object? openName = null,Object? snapshot = freezed,Object? spec = freezed,Object? openLoading = null,Object? openError = freezed,Object? openSyncedMs = null,Object? busy = null,Object? uncertain = null,Object? online = null,Object? capabilities = null,Object? demo = null,}) {
  return _then(_PipelineState(
root: null == root ? _self.root : root // ignore: cast_nullable_to_non_nullable
as String,blueprints: null == blueprints ? _self.blueprints : blueprints // ignore: cast_nullable_to_non_nullable
as List<BlueprintSummary>,questions: null == questions ? _self.questions : questions // ignore: cast_nullable_to_non_nullable
as List<InterviewQuestion>,setup: freezed == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as AgentSetup?,elsewhere: null == elsewhere ? _self.elsewhere : elsewhere // ignore: cast_nullable_to_non_nullable
as Map<String, PipelineList>,listLoading: null == listLoading ? _self.listLoading : listLoading // ignore: cast_nullable_to_non_nullable
as bool,listError: freezed == listError ? _self.listError : listError // ignore: cast_nullable_to_non_nullable
as String?,listSyncedMs: null == listSyncedMs ? _self.listSyncedMs : listSyncedMs // ignore: cast_nullable_to_non_nullable
as int,openName: null == openName ? _self.openName : openName // ignore: cast_nullable_to_non_nullable
as String,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as PipelineSnapshot?,spec: freezed == spec ? _self.spec : spec // ignore: cast_nullable_to_non_nullable
as BlueprintSpec?,openLoading: null == openLoading ? _self.openLoading : openLoading // ignore: cast_nullable_to_non_nullable
as bool,openError: freezed == openError ? _self.openError : openError // ignore: cast_nullable_to_non_nullable
as String?,openSyncedMs: null == openSyncedMs ? _self.openSyncedMs : openSyncedMs // ignore: cast_nullable_to_non_nullable
as int,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as Set<String>,uncertain: null == uncertain ? _self.uncertain : uncertain // ignore: cast_nullable_to_non_nullable
as List<UncertainAction>,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as Set<String>,demo: null == demo ? _self.demo : demo // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
