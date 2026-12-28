// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'photos_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PhotosState {

/// Null until Android has answered.
 PhotoAccess? get access; List<int> get photos;/// In the order they were tapped, which is the order they are sent in.
 List<int> get picked; bool get loading;/// The oldest photo is in [photos].
 bool get end;
/// Create a copy of PhotosState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhotosStateCopyWith<PhotosState> get copyWith => _$PhotosStateCopyWithImpl<PhotosState>(this as PhotosState, _$identity);





@override
String toString() {
  return 'PhotosState(access: $access, photos: $photos, picked: $picked, loading: $loading, end: $end)';
}


}

/// @nodoc
abstract mixin class $PhotosStateCopyWith<$Res>  {
  factory $PhotosStateCopyWith(PhotosState value, $Res Function(PhotosState) _then) = _$PhotosStateCopyWithImpl;
@useResult
$Res call({
 PhotoAccess? access, List<int> photos, List<int> picked, bool loading, bool end
});




}
/// @nodoc
class _$PhotosStateCopyWithImpl<$Res>
    implements $PhotosStateCopyWith<$Res> {
  _$PhotosStateCopyWithImpl(this._self, this._then);

  final PhotosState _self;
  final $Res Function(PhotosState) _then;

/// Create a copy of PhotosState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? access = freezed,Object? photos = null,Object? picked = null,Object? loading = null,Object? end = null,}) {
  return _then(_self.copyWith(
access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as PhotoAccess?,photos: null == photos ? _self.photos : photos // ignore: cast_nullable_to_non_nullable
as List<int>,picked: null == picked ? _self.picked : picked // ignore: cast_nullable_to_non_nullable
as List<int>,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PhotosState].
extension PhotosStatePatterns on PhotosState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhotosState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhotosState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhotosState value)  $default,){
final _that = this;
switch (_that) {
case _PhotosState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhotosState value)?  $default,){
final _that = this;
switch (_that) {
case _PhotosState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PhotoAccess? access,  List<int> photos,  List<int> picked,  bool loading,  bool end)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhotosState() when $default != null:
return $default(_that.access,_that.photos,_that.picked,_that.loading,_that.end);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PhotoAccess? access,  List<int> photos,  List<int> picked,  bool loading,  bool end)  $default,) {final _that = this;
switch (_that) {
case _PhotosState():
return $default(_that.access,_that.photos,_that.picked,_that.loading,_that.end);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PhotoAccess? access,  List<int> photos,  List<int> picked,  bool loading,  bool end)?  $default,) {final _that = this;
switch (_that) {
case _PhotosState() when $default != null:
return $default(_that.access,_that.photos,_that.picked,_that.loading,_that.end);case _:
  return null;

}
}

}

/// @nodoc


class _PhotosState extends PhotosState {
  const _PhotosState({this.access, this.photos = const <int>[], this.picked = const <int>[], this.loading = false, this.end = false}): super._();
  

/// Null until Android has answered.
@override final  PhotoAccess? access;
@override@JsonKey() final  List<int> photos;
/// In the order they were tapped, which is the order they are sent in.
@override@JsonKey() final  List<int> picked;
@override@JsonKey() final  bool loading;
/// The oldest photo is in [photos].
@override@JsonKey() final  bool end;

/// Create a copy of PhotosState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhotosStateCopyWith<_PhotosState> get copyWith => __$PhotosStateCopyWithImpl<_PhotosState>(this, _$identity);





@override
String toString() {
  return 'PhotosState(access: $access, photos: $photos, picked: $picked, loading: $loading, end: $end)';
}


}

/// @nodoc
abstract mixin class _$PhotosStateCopyWith<$Res> implements $PhotosStateCopyWith<$Res> {
  factory _$PhotosStateCopyWith(_PhotosState value, $Res Function(_PhotosState) _then) = __$PhotosStateCopyWithImpl;
@override @useResult
$Res call({
 PhotoAccess? access, List<int> photos, List<int> picked, bool loading, bool end
});




}
/// @nodoc
class __$PhotosStateCopyWithImpl<$Res>
    implements _$PhotosStateCopyWith<$Res> {
  __$PhotosStateCopyWithImpl(this._self, this._then);

  final _PhotosState _self;
  final $Res Function(_PhotosState) _then;

/// Create a copy of PhotosState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? access = freezed,Object? photos = null,Object? picked = null,Object? loading = null,Object? end = null,}) {
  return _then(_PhotosState(
access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as PhotoAccess?,photos: null == photos ? _self.photos : photos // ignore: cast_nullable_to_non_nullable
as List<int>,picked: null == picked ? _self.picked : picked // ignore: cast_nullable_to_non_nullable
as List<int>,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
