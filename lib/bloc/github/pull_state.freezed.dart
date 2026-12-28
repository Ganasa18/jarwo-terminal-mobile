// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pull_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PullState {

/// Null until it was read once.
 PullRequest? get pull; Object? get error;/// Null until its files were asked for.
 List<PatchFile>? get files; Object? get filesError;/// Not sent yet: they go with the review.
 List<LineDraft> get drafts;/// Something is on its way to GitHub.
 bool get sending;
/// Create a copy of PullState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullStateCopyWith<PullState> get copyWith => _$PullStateCopyWithImpl<PullState>(this as PullState, _$identity);





@override
String toString() {
  return 'PullState(pull: $pull, error: $error, files: $files, filesError: $filesError, drafts: $drafts, sending: $sending)';
}


}

/// @nodoc
abstract mixin class $PullStateCopyWith<$Res>  {
  factory $PullStateCopyWith(PullState value, $Res Function(PullState) _then) = _$PullStateCopyWithImpl;
@useResult
$Res call({
 PullRequest? pull, Object? error, List<PatchFile>? files, Object? filesError, List<LineDraft> drafts, bool sending
});




}
/// @nodoc
class _$PullStateCopyWithImpl<$Res>
    implements $PullStateCopyWith<$Res> {
  _$PullStateCopyWithImpl(this._self, this._then);

  final PullState _self;
  final $Res Function(PullState) _then;

/// Create a copy of PullState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pull = freezed,Object? error = freezed,Object? files = freezed,Object? filesError = freezed,Object? drafts = null,Object? sending = null,}) {
  return _then(_self.copyWith(
pull: freezed == pull ? _self.pull : pull // ignore: cast_nullable_to_non_nullable
as PullRequest?,error: freezed == error ? _self.error : error ,files: freezed == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<PatchFile>?,filesError: freezed == filesError ? _self.filesError : filesError ,drafts: null == drafts ? _self.drafts : drafts // ignore: cast_nullable_to_non_nullable
as List<LineDraft>,sending: null == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PullState].
extension PullStatePatterns on PullState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PullState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PullState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PullState value)  $default,){
final _that = this;
switch (_that) {
case _PullState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PullState value)?  $default,){
final _that = this;
switch (_that) {
case _PullState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PullRequest? pull,  Object? error,  List<PatchFile>? files,  Object? filesError,  List<LineDraft> drafts,  bool sending)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PullState() when $default != null:
return $default(_that.pull,_that.error,_that.files,_that.filesError,_that.drafts,_that.sending);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PullRequest? pull,  Object? error,  List<PatchFile>? files,  Object? filesError,  List<LineDraft> drafts,  bool sending)  $default,) {final _that = this;
switch (_that) {
case _PullState():
return $default(_that.pull,_that.error,_that.files,_that.filesError,_that.drafts,_that.sending);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PullRequest? pull,  Object? error,  List<PatchFile>? files,  Object? filesError,  List<LineDraft> drafts,  bool sending)?  $default,) {final _that = this;
switch (_that) {
case _PullState() when $default != null:
return $default(_that.pull,_that.error,_that.files,_that.filesError,_that.drafts,_that.sending);case _:
  return null;

}
}

}

/// @nodoc


class _PullState implements PullState {
  const _PullState({this.pull, this.error, final  List<PatchFile>? files, this.filesError, final  List<LineDraft> drafts = const <LineDraft>[], this.sending = false}): _files = files,_drafts = drafts;
  

/// Null until it was read once.
@override final  PullRequest? pull;
@override final  Object? error;
/// Null until its files were asked for.
 final  List<PatchFile>? _files;
/// Null until its files were asked for.
@override List<PatchFile>? get files {
  final value = _files;
  if (value == null) return null;
  if (_files is EqualUnmodifiableListView) return _files;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  Object? filesError;
/// Not sent yet: they go with the review.
 final  List<LineDraft> _drafts;
/// Not sent yet: they go with the review.
@override@JsonKey() List<LineDraft> get drafts {
  if (_drafts is EqualUnmodifiableListView) return _drafts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_drafts);
}

/// Something is on its way to GitHub.
@override@JsonKey() final  bool sending;

/// Create a copy of PullState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullStateCopyWith<_PullState> get copyWith => __$PullStateCopyWithImpl<_PullState>(this, _$identity);





@override
String toString() {
  return 'PullState(pull: $pull, error: $error, files: $files, filesError: $filesError, drafts: $drafts, sending: $sending)';
}


}

/// @nodoc
abstract mixin class _$PullStateCopyWith<$Res> implements $PullStateCopyWith<$Res> {
  factory _$PullStateCopyWith(_PullState value, $Res Function(_PullState) _then) = __$PullStateCopyWithImpl;
@override @useResult
$Res call({
 PullRequest? pull, Object? error, List<PatchFile>? files, Object? filesError, List<LineDraft> drafts, bool sending
});




}
/// @nodoc
class __$PullStateCopyWithImpl<$Res>
    implements _$PullStateCopyWith<$Res> {
  __$PullStateCopyWithImpl(this._self, this._then);

  final _PullState _self;
  final $Res Function(_PullState) _then;

/// Create a copy of PullState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pull = freezed,Object? error = freezed,Object? files = freezed,Object? filesError = freezed,Object? drafts = null,Object? sending = null,}) {
  return _then(_PullState(
pull: freezed == pull ? _self.pull : pull // ignore: cast_nullable_to_non_nullable
as PullRequest?,error: freezed == error ? _self.error : error ,files: freezed == files ? _self._files : files // ignore: cast_nullable_to_non_nullable
as List<PatchFile>?,filesError: freezed == filesError ? _self.filesError : filesError ,drafts: null == drafts ? _self._drafts : drafts // ignore: cast_nullable_to_non_nullable
as List<LineDraft>,sending: null == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
