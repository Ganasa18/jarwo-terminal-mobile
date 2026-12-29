// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'shell_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ShellState {

/// The session shown in Chat, or empty.
 String get active; Set<String> get pinned;/// A workspace path, or empty for every workspace.
 String get workspace;/// Work shows only this session of the workspace; empty for all of them.
 String get workSession; WorkView get work;/// Whether the chat page is on the stack: no bottom bar, no drawer swipe.
 bool get chatOpen;/// A session to open as soon as the PC lists it.
 String? get restoreId;
/// Create a copy of ShellState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ShellStateCopyWith<ShellState> get copyWith => _$ShellStateCopyWithImpl<ShellState>(this as ShellState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ShellState&&(identical(other.active, active) || other.active == active)&&const DeepCollectionEquality().equals(other.pinned, pinned)&&(identical(other.workspace, workspace) || other.workspace == workspace)&&(identical(other.workSession, workSession) || other.workSession == workSession)&&(identical(other.work, work) || other.work == work)&&(identical(other.chatOpen, chatOpen) || other.chatOpen == chatOpen)&&(identical(other.restoreId, restoreId) || other.restoreId == restoreId));
}


@override
int get hashCode => Object.hash(runtimeType,active,const DeepCollectionEquality().hash(pinned),workspace,workSession,work,chatOpen,restoreId);

@override
String toString() {
  return 'ShellState(active: $active, pinned: $pinned, workspace: $workspace, workSession: $workSession, work: $work, chatOpen: $chatOpen, restoreId: $restoreId)';
}


}

/// @nodoc
abstract mixin class $ShellStateCopyWith<$Res>  {
  factory $ShellStateCopyWith(ShellState value, $Res Function(ShellState) _then) = _$ShellStateCopyWithImpl;
@useResult
$Res call({
 String active, Set<String> pinned, String workspace, String workSession, WorkView work, bool chatOpen, String? restoreId
});




}
/// @nodoc
class _$ShellStateCopyWithImpl<$Res>
    implements $ShellStateCopyWith<$Res> {
  _$ShellStateCopyWithImpl(this._self, this._then);

  final ShellState _self;
  final $Res Function(ShellState) _then;

/// Create a copy of ShellState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? pinned = null,Object? workspace = null,Object? workSession = null,Object? work = null,Object? chatOpen = null,Object? restoreId = freezed,}) {
  return _then(_self.copyWith(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as String,pinned: null == pinned ? _self.pinned : pinned // ignore: cast_nullable_to_non_nullable
as Set<String>,workspace: null == workspace ? _self.workspace : workspace // ignore: cast_nullable_to_non_nullable
as String,workSession: null == workSession ? _self.workSession : workSession // ignore: cast_nullable_to_non_nullable
as String,work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as WorkView,chatOpen: null == chatOpen ? _self.chatOpen : chatOpen // ignore: cast_nullable_to_non_nullable
as bool,restoreId: freezed == restoreId ? _self.restoreId : restoreId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ShellState].
extension ShellStatePatterns on ShellState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ShellState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ShellState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ShellState value)  $default,){
final _that = this;
switch (_that) {
case _ShellState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ShellState value)?  $default,){
final _that = this;
switch (_that) {
case _ShellState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String active,  Set<String> pinned,  String workspace,  String workSession,  WorkView work,  bool chatOpen,  String? restoreId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ShellState() when $default != null:
return $default(_that.active,_that.pinned,_that.workspace,_that.workSession,_that.work,_that.chatOpen,_that.restoreId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String active,  Set<String> pinned,  String workspace,  String workSession,  WorkView work,  bool chatOpen,  String? restoreId)  $default,) {final _that = this;
switch (_that) {
case _ShellState():
return $default(_that.active,_that.pinned,_that.workspace,_that.workSession,_that.work,_that.chatOpen,_that.restoreId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String active,  Set<String> pinned,  String workspace,  String workSession,  WorkView work,  bool chatOpen,  String? restoreId)?  $default,) {final _that = this;
switch (_that) {
case _ShellState() when $default != null:
return $default(_that.active,_that.pinned,_that.workspace,_that.workSession,_that.work,_that.chatOpen,_that.restoreId);case _:
  return null;

}
}

}

/// @nodoc


class _ShellState implements ShellState {
  const _ShellState({this.active = '', final  Set<String> pinned = const <String>{}, this.workspace = '', this.workSession = '', this.work = WorkView.inbox, this.chatOpen = false, this.restoreId}): _pinned = pinned;
  

/// The session shown in Chat, or empty.
@override@JsonKey() final  String active;
 final  Set<String> _pinned;
@override@JsonKey() Set<String> get pinned {
  if (_pinned is EqualUnmodifiableSetView) return _pinned;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_pinned);
}

/// A workspace path, or empty for every workspace.
@override@JsonKey() final  String workspace;
/// Work shows only this session of the workspace; empty for all of them.
@override@JsonKey() final  String workSession;
@override@JsonKey() final  WorkView work;
/// Whether the chat page is on the stack: no bottom bar, no drawer swipe.
@override@JsonKey() final  bool chatOpen;
/// A session to open as soon as the PC lists it.
@override final  String? restoreId;

/// Create a copy of ShellState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ShellStateCopyWith<_ShellState> get copyWith => __$ShellStateCopyWithImpl<_ShellState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ShellState&&(identical(other.active, active) || other.active == active)&&const DeepCollectionEquality().equals(other._pinned, _pinned)&&(identical(other.workspace, workspace) || other.workspace == workspace)&&(identical(other.workSession, workSession) || other.workSession == workSession)&&(identical(other.work, work) || other.work == work)&&(identical(other.chatOpen, chatOpen) || other.chatOpen == chatOpen)&&(identical(other.restoreId, restoreId) || other.restoreId == restoreId));
}


@override
int get hashCode => Object.hash(runtimeType,active,const DeepCollectionEquality().hash(_pinned),workspace,workSession,work,chatOpen,restoreId);

@override
String toString() {
  return 'ShellState(active: $active, pinned: $pinned, workspace: $workspace, workSession: $workSession, work: $work, chatOpen: $chatOpen, restoreId: $restoreId)';
}


}

/// @nodoc
abstract mixin class _$ShellStateCopyWith<$Res> implements $ShellStateCopyWith<$Res> {
  factory _$ShellStateCopyWith(_ShellState value, $Res Function(_ShellState) _then) = __$ShellStateCopyWithImpl;
@override @useResult
$Res call({
 String active, Set<String> pinned, String workspace, String workSession, WorkView work, bool chatOpen, String? restoreId
});




}
/// @nodoc
class __$ShellStateCopyWithImpl<$Res>
    implements _$ShellStateCopyWith<$Res> {
  __$ShellStateCopyWithImpl(this._self, this._then);

  final _ShellState _self;
  final $Res Function(_ShellState) _then;

/// Create a copy of ShellState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,Object? pinned = null,Object? workspace = null,Object? workSession = null,Object? work = null,Object? chatOpen = null,Object? restoreId = freezed,}) {
  return _then(_ShellState(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as String,pinned: null == pinned ? _self._pinned : pinned // ignore: cast_nullable_to_non_nullable
as Set<String>,workspace: null == workspace ? _self.workspace : workspace // ignore: cast_nullable_to_non_nullable
as String,workSession: null == workSession ? _self.workSession : workSession // ignore: cast_nullable_to_non_nullable
as String,work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as WorkView,chatOpen: null == chatOpen ? _self.chatOpen : chatOpen // ignore: cast_nullable_to_non_nullable
as bool,restoreId: freezed == restoreId ? _self.restoreId : restoreId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
