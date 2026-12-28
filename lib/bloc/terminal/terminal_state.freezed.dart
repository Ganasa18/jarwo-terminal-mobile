// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'terminal_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TerminalState {

 ConnectionPhase get phase; String get pc; String get device; String get url; String? get error; List<TerminalSession> get sessions; Set<String> get answeredSessions; List<AgentProfile> get agents; List<Workspace> get workspaces; Set<String> get capabilities; List<Json> get usage; List<AgentPermission> get permissions; Set<String> get answeringPermissions;/// When the PC last sent its session list (0: not since the app started).
/// While offline, everything shown is as of this time.
 int get syncedMs;
/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TerminalStateCopyWith<TerminalState> get copyWith => _$TerminalStateCopyWithImpl<TerminalState>(this as TerminalState, _$identity);





@override
String toString() {
  return 'TerminalState(phase: $phase, pc: $pc, device: $device, url: $url, error: $error, sessions: $sessions, answeredSessions: $answeredSessions, agents: $agents, workspaces: $workspaces, capabilities: $capabilities, usage: $usage, permissions: $permissions, answeringPermissions: $answeringPermissions, syncedMs: $syncedMs)';
}


}

/// @nodoc
abstract mixin class $TerminalStateCopyWith<$Res>  {
  factory $TerminalStateCopyWith(TerminalState value, $Res Function(TerminalState) _then) = _$TerminalStateCopyWithImpl;
@useResult
$Res call({
 ConnectionPhase phase, String pc, String device, String url, String? error, List<TerminalSession> sessions, Set<String> answeredSessions, List<AgentProfile> agents, List<Workspace> workspaces, Set<String> capabilities, List<Json> usage, List<AgentPermission> permissions, Set<String> answeringPermissions, int syncedMs
});




}
/// @nodoc
class _$TerminalStateCopyWithImpl<$Res>
    implements $TerminalStateCopyWith<$Res> {
  _$TerminalStateCopyWithImpl(this._self, this._then);

  final TerminalState _self;
  final $Res Function(TerminalState) _then;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phase = null,Object? pc = null,Object? device = null,Object? url = null,Object? error = freezed,Object? sessions = null,Object? answeredSessions = null,Object? agents = null,Object? workspaces = null,Object? capabilities = null,Object? usage = null,Object? permissions = null,Object? answeringPermissions = null,Object? syncedMs = null,}) {
  return _then(_self.copyWith(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as ConnectionPhase,pc: null == pc ? _self.pc : pc // ignore: cast_nullable_to_non_nullable
as String,device: null == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TerminalSession>,answeredSessions: null == answeredSessions ? _self.answeredSessions : answeredSessions // ignore: cast_nullable_to_non_nullable
as Set<String>,agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<AgentProfile>,workspaces: null == workspaces ? _self.workspaces : workspaces // ignore: cast_nullable_to_non_nullable
as List<Workspace>,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as Set<String>,usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as List<Json>,permissions: null == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<AgentPermission>,answeringPermissions: null == answeringPermissions ? _self.answeringPermissions : answeringPermissions // ignore: cast_nullable_to_non_nullable
as Set<String>,syncedMs: null == syncedMs ? _self.syncedMs : syncedMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TerminalState].
extension TerminalStatePatterns on TerminalState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TerminalState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TerminalState value)  $default,){
final _that = this;
switch (_that) {
case _TerminalState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TerminalState value)?  $default,){
final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionPhase phase,  String pc,  String device,  String url,  String? error,  List<TerminalSession> sessions,  Set<String> answeredSessions,  List<AgentProfile> agents,  List<Workspace> workspaces,  Set<String> capabilities,  List<Json> usage,  List<AgentPermission> permissions,  Set<String> answeringPermissions,  int syncedMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.phase,_that.pc,_that.device,_that.url,_that.error,_that.sessions,_that.answeredSessions,_that.agents,_that.workspaces,_that.capabilities,_that.usage,_that.permissions,_that.answeringPermissions,_that.syncedMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionPhase phase,  String pc,  String device,  String url,  String? error,  List<TerminalSession> sessions,  Set<String> answeredSessions,  List<AgentProfile> agents,  List<Workspace> workspaces,  Set<String> capabilities,  List<Json> usage,  List<AgentPermission> permissions,  Set<String> answeringPermissions,  int syncedMs)  $default,) {final _that = this;
switch (_that) {
case _TerminalState():
return $default(_that.phase,_that.pc,_that.device,_that.url,_that.error,_that.sessions,_that.answeredSessions,_that.agents,_that.workspaces,_that.capabilities,_that.usage,_that.permissions,_that.answeringPermissions,_that.syncedMs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionPhase phase,  String pc,  String device,  String url,  String? error,  List<TerminalSession> sessions,  Set<String> answeredSessions,  List<AgentProfile> agents,  List<Workspace> workspaces,  Set<String> capabilities,  List<Json> usage,  List<AgentPermission> permissions,  Set<String> answeringPermissions,  int syncedMs)?  $default,) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.phase,_that.pc,_that.device,_that.url,_that.error,_that.sessions,_that.answeredSessions,_that.agents,_that.workspaces,_that.capabilities,_that.usage,_that.permissions,_that.answeringPermissions,_that.syncedMs);case _:
  return null;

}
}

}

/// @nodoc


class _TerminalState extends TerminalState {
  const _TerminalState({this.phase = ConnectionPhase.unpaired, this.pc = '', this.device = '', this.url = '', this.error, this.sessions = const <TerminalSession>[], this.answeredSessions = const <String>{}, this.agents = const <AgentProfile>[], this.workspaces = const <Workspace>[], this.capabilities = const <String>{}, this.usage = const <Json>[], this.permissions = const <AgentPermission>[], this.answeringPermissions = const <String>{}, this.syncedMs = 0}): super._();
  

@override@JsonKey() final  ConnectionPhase phase;
@override@JsonKey() final  String pc;
@override@JsonKey() final  String device;
@override@JsonKey() final  String url;
@override final  String? error;
@override@JsonKey() final  List<TerminalSession> sessions;
@override@JsonKey() final  Set<String> answeredSessions;
@override@JsonKey() final  List<AgentProfile> agents;
@override@JsonKey() final  List<Workspace> workspaces;
@override@JsonKey() final  Set<String> capabilities;
@override@JsonKey() final  List<Json> usage;
@override@JsonKey() final  List<AgentPermission> permissions;
@override@JsonKey() final  Set<String> answeringPermissions;
/// When the PC last sent its session list (0: not since the app started).
/// While offline, everything shown is as of this time.
@override@JsonKey() final  int syncedMs;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TerminalStateCopyWith<_TerminalState> get copyWith => __$TerminalStateCopyWithImpl<_TerminalState>(this, _$identity);





@override
String toString() {
  return 'TerminalState(phase: $phase, pc: $pc, device: $device, url: $url, error: $error, sessions: $sessions, answeredSessions: $answeredSessions, agents: $agents, workspaces: $workspaces, capabilities: $capabilities, usage: $usage, permissions: $permissions, answeringPermissions: $answeringPermissions, syncedMs: $syncedMs)';
}


}

/// @nodoc
abstract mixin class _$TerminalStateCopyWith<$Res> implements $TerminalStateCopyWith<$Res> {
  factory _$TerminalStateCopyWith(_TerminalState value, $Res Function(_TerminalState) _then) = __$TerminalStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionPhase phase, String pc, String device, String url, String? error, List<TerminalSession> sessions, Set<String> answeredSessions, List<AgentProfile> agents, List<Workspace> workspaces, Set<String> capabilities, List<Json> usage, List<AgentPermission> permissions, Set<String> answeringPermissions, int syncedMs
});




}
/// @nodoc
class __$TerminalStateCopyWithImpl<$Res>
    implements _$TerminalStateCopyWith<$Res> {
  __$TerminalStateCopyWithImpl(this._self, this._then);

  final _TerminalState _self;
  final $Res Function(_TerminalState) _then;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phase = null,Object? pc = null,Object? device = null,Object? url = null,Object? error = freezed,Object? sessions = null,Object? answeredSessions = null,Object? agents = null,Object? workspaces = null,Object? capabilities = null,Object? usage = null,Object? permissions = null,Object? answeringPermissions = null,Object? syncedMs = null,}) {
  return _then(_TerminalState(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as ConnectionPhase,pc: null == pc ? _self.pc : pc // ignore: cast_nullable_to_non_nullable
as String,device: null == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<TerminalSession>,answeredSessions: null == answeredSessions ? _self.answeredSessions : answeredSessions // ignore: cast_nullable_to_non_nullable
as Set<String>,agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<AgentProfile>,workspaces: null == workspaces ? _self.workspaces : workspaces // ignore: cast_nullable_to_non_nullable
as List<Workspace>,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as Set<String>,usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as List<Json>,permissions: null == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<AgentPermission>,answeringPermissions: null == answeringPermissions ? _self.answeringPermissions : answeringPermissions // ignore: cast_nullable_to_non_nullable
as Set<String>,syncedMs: null == syncedMs ? _self.syncedMs : syncedMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
