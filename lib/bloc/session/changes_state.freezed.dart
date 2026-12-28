// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'changes_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChangesState {

 bool get loading; Object? get error; List<ChangedFile> get files; Map<String, FileDiff> get diffs;/// Paths whose diff is shown.
 Set<String> get open;
/// Create a copy of ChangesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChangesStateCopyWith<ChangesState> get copyWith => _$ChangesStateCopyWithImpl<ChangesState>(this as ChangesState, _$identity);





@override
String toString() {
  return 'ChangesState(loading: $loading, error: $error, files: $files, diffs: $diffs, open: $open)';
}


}

/// @nodoc
abstract mixin class $ChangesStateCopyWith<$Res>  {
  factory $ChangesStateCopyWith(ChangesState value, $Res Function(ChangesState) _then) = _$ChangesStateCopyWithImpl;
@useResult
$Res call({
 bool loading, Object? error, List<ChangedFile> files, Map<String, FileDiff> diffs, Set<String> open
});




}
/// @nodoc
class _$ChangesStateCopyWithImpl<$Res>
    implements $ChangesStateCopyWith<$Res> {
  _$ChangesStateCopyWithImpl(this._self, this._then);

  final ChangesState _self;
  final $Res Function(ChangesState) _then;

/// Create a copy of ChangesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? loading = null,Object? error = freezed,Object? files = null,Object? diffs = null,Object? open = null,}) {
  return _then(_self.copyWith(
loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<ChangedFile>,diffs: null == diffs ? _self.diffs : diffs // ignore: cast_nullable_to_non_nullable
as Map<String, FileDiff>,open: null == open ? _self.open : open // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ChangesState].
extension ChangesStatePatterns on ChangesState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChangesState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChangesState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChangesState value)  $default,){
final _that = this;
switch (_that) {
case _ChangesState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChangesState value)?  $default,){
final _that = this;
switch (_that) {
case _ChangesState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool loading,  Object? error,  List<ChangedFile> files,  Map<String, FileDiff> diffs,  Set<String> open)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChangesState() when $default != null:
return $default(_that.loading,_that.error,_that.files,_that.diffs,_that.open);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool loading,  Object? error,  List<ChangedFile> files,  Map<String, FileDiff> diffs,  Set<String> open)  $default,) {final _that = this;
switch (_that) {
case _ChangesState():
return $default(_that.loading,_that.error,_that.files,_that.diffs,_that.open);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool loading,  Object? error,  List<ChangedFile> files,  Map<String, FileDiff> diffs,  Set<String> open)?  $default,) {final _that = this;
switch (_that) {
case _ChangesState() when $default != null:
return $default(_that.loading,_that.error,_that.files,_that.diffs,_that.open);case _:
  return null;

}
}

}

/// @nodoc


class _ChangesState extends ChangesState {
  const _ChangesState({this.loading = true, this.error, this.files = const <ChangedFile>[], this.diffs = const <String, FileDiff>{}, this.open = const <String>{}}): super._();
  

@override@JsonKey() final  bool loading;
@override final  Object? error;
@override@JsonKey() final  List<ChangedFile> files;
@override@JsonKey() final  Map<String, FileDiff> diffs;
/// Paths whose diff is shown.
@override@JsonKey() final  Set<String> open;

/// Create a copy of ChangesState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChangesStateCopyWith<_ChangesState> get copyWith => __$ChangesStateCopyWithImpl<_ChangesState>(this, _$identity);





@override
String toString() {
  return 'ChangesState(loading: $loading, error: $error, files: $files, diffs: $diffs, open: $open)';
}


}

/// @nodoc
abstract mixin class _$ChangesStateCopyWith<$Res> implements $ChangesStateCopyWith<$Res> {
  factory _$ChangesStateCopyWith(_ChangesState value, $Res Function(_ChangesState) _then) = __$ChangesStateCopyWithImpl;
@override @useResult
$Res call({
 bool loading, Object? error, List<ChangedFile> files, Map<String, FileDiff> diffs, Set<String> open
});




}
/// @nodoc
class __$ChangesStateCopyWithImpl<$Res>
    implements _$ChangesStateCopyWith<$Res> {
  __$ChangesStateCopyWithImpl(this._self, this._then);

  final _ChangesState _self;
  final $Res Function(_ChangesState) _then;

/// Create a copy of ChangesState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? loading = null,Object? error = freezed,Object? files = null,Object? diffs = null,Object? open = null,}) {
  return _then(_ChangesState(
loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<ChangedFile>,diffs: null == diffs ? _self.diffs : diffs // ignore: cast_nullable_to_non_nullable
as Map<String, FileDiff>,open: null == open ? _self.open : open // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}


}

// dart format on
