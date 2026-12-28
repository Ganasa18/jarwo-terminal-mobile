// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'agent_edits_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AgentEditsState {

 bool get loading; Object? get error; List<AgentEdit> get files;/// By turn id.
 Map<String, TurnStand> get turns;/// A Kanban card's worker: the board decides, here it is only read.
 bool get locked;/// Changed files Git sees that no agent's record names.
 int get others; Map<String, EditDiff> get diffs;/// Keys of the files whose code shows.
 Set<String> get open;/// A decision is on its way to the PC.
 bool get deciding;
/// Create a copy of AgentEditsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentEditsStateCopyWith<AgentEditsState> get copyWith => _$AgentEditsStateCopyWithImpl<AgentEditsState>(this as AgentEditsState, _$identity);





@override
String toString() {
  return 'AgentEditsState(loading: $loading, error: $error, files: $files, turns: $turns, locked: $locked, others: $others, diffs: $diffs, open: $open, deciding: $deciding)';
}


}

/// @nodoc
abstract mixin class $AgentEditsStateCopyWith<$Res>  {
  factory $AgentEditsStateCopyWith(AgentEditsState value, $Res Function(AgentEditsState) _then) = _$AgentEditsStateCopyWithImpl;
@useResult
$Res call({
 bool loading, Object? error, List<AgentEdit> files, Map<String, TurnStand> turns, bool locked, int others, Map<String, EditDiff> diffs, Set<String> open, bool deciding
});




}
/// @nodoc
class _$AgentEditsStateCopyWithImpl<$Res>
    implements $AgentEditsStateCopyWith<$Res> {
  _$AgentEditsStateCopyWithImpl(this._self, this._then);

  final AgentEditsState _self;
  final $Res Function(AgentEditsState) _then;

/// Create a copy of AgentEditsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? loading = null,Object? error = freezed,Object? files = null,Object? turns = null,Object? locked = null,Object? others = null,Object? diffs = null,Object? open = null,Object? deciding = null,}) {
  return _then(_self.copyWith(
loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<AgentEdit>,turns: null == turns ? _self.turns : turns // ignore: cast_nullable_to_non_nullable
as Map<String, TurnStand>,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,others: null == others ? _self.others : others // ignore: cast_nullable_to_non_nullable
as int,diffs: null == diffs ? _self.diffs : diffs // ignore: cast_nullable_to_non_nullable
as Map<String, EditDiff>,open: null == open ? _self.open : open // ignore: cast_nullable_to_non_nullable
as Set<String>,deciding: null == deciding ? _self.deciding : deciding // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AgentEditsState].
extension AgentEditsStatePatterns on AgentEditsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AgentEditsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AgentEditsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AgentEditsState value)  $default,){
final _that = this;
switch (_that) {
case _AgentEditsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AgentEditsState value)?  $default,){
final _that = this;
switch (_that) {
case _AgentEditsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool loading,  Object? error,  List<AgentEdit> files,  Map<String, TurnStand> turns,  bool locked,  int others,  Map<String, EditDiff> diffs,  Set<String> open,  bool deciding)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AgentEditsState() when $default != null:
return $default(_that.loading,_that.error,_that.files,_that.turns,_that.locked,_that.others,_that.diffs,_that.open,_that.deciding);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool loading,  Object? error,  List<AgentEdit> files,  Map<String, TurnStand> turns,  bool locked,  int others,  Map<String, EditDiff> diffs,  Set<String> open,  bool deciding)  $default,) {final _that = this;
switch (_that) {
case _AgentEditsState():
return $default(_that.loading,_that.error,_that.files,_that.turns,_that.locked,_that.others,_that.diffs,_that.open,_that.deciding);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool loading,  Object? error,  List<AgentEdit> files,  Map<String, TurnStand> turns,  bool locked,  int others,  Map<String, EditDiff> diffs,  Set<String> open,  bool deciding)?  $default,) {final _that = this;
switch (_that) {
case _AgentEditsState() when $default != null:
return $default(_that.loading,_that.error,_that.files,_that.turns,_that.locked,_that.others,_that.diffs,_that.open,_that.deciding);case _:
  return null;

}
}

}

/// @nodoc


class _AgentEditsState extends AgentEditsState {
  const _AgentEditsState({this.loading = true, this.error, this.files = const <AgentEdit>[], this.turns = const <String, TurnStand>{}, this.locked = false, this.others = 0, this.diffs = const <String, EditDiff>{}, this.open = const <String>{}, this.deciding = false}): super._();
  

@override@JsonKey() final  bool loading;
@override final  Object? error;
@override@JsonKey() final  List<AgentEdit> files;
/// By turn id.
@override@JsonKey() final  Map<String, TurnStand> turns;
/// A Kanban card's worker: the board decides, here it is only read.
@override@JsonKey() final  bool locked;
/// Changed files Git sees that no agent's record names.
@override@JsonKey() final  int others;
@override@JsonKey() final  Map<String, EditDiff> diffs;
/// Keys of the files whose code shows.
@override@JsonKey() final  Set<String> open;
/// A decision is on its way to the PC.
@override@JsonKey() final  bool deciding;

/// Create a copy of AgentEditsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AgentEditsStateCopyWith<_AgentEditsState> get copyWith => __$AgentEditsStateCopyWithImpl<_AgentEditsState>(this, _$identity);





@override
String toString() {
  return 'AgentEditsState(loading: $loading, error: $error, files: $files, turns: $turns, locked: $locked, others: $others, diffs: $diffs, open: $open, deciding: $deciding)';
}


}

/// @nodoc
abstract mixin class _$AgentEditsStateCopyWith<$Res> implements $AgentEditsStateCopyWith<$Res> {
  factory _$AgentEditsStateCopyWith(_AgentEditsState value, $Res Function(_AgentEditsState) _then) = __$AgentEditsStateCopyWithImpl;
@override @useResult
$Res call({
 bool loading, Object? error, List<AgentEdit> files, Map<String, TurnStand> turns, bool locked, int others, Map<String, EditDiff> diffs, Set<String> open, bool deciding
});




}
/// @nodoc
class __$AgentEditsStateCopyWithImpl<$Res>
    implements _$AgentEditsStateCopyWith<$Res> {
  __$AgentEditsStateCopyWithImpl(this._self, this._then);

  final _AgentEditsState _self;
  final $Res Function(_AgentEditsState) _then;

/// Create a copy of AgentEditsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? loading = null,Object? error = freezed,Object? files = null,Object? turns = null,Object? locked = null,Object? others = null,Object? diffs = null,Object? open = null,Object? deciding = null,}) {
  return _then(_AgentEditsState(
loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<AgentEdit>,turns: null == turns ? _self.turns : turns // ignore: cast_nullable_to_non_nullable
as Map<String, TurnStand>,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,others: null == others ? _self.others : others // ignore: cast_nullable_to_non_nullable
as int,diffs: null == diffs ? _self.diffs : diffs // ignore: cast_nullable_to_non_nullable
as Map<String, EditDiff>,open: null == open ? _self.open : open // ignore: cast_nullable_to_non_nullable
as Set<String>,deciding: null == deciding ? _self.deciding : deciding // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
