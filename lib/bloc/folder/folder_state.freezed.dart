// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'folder_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FolderState {

/// The folders walked into, from a workspace down; empty at the top.
 List<PcFolder> get trail; List<PcFolder> get items; bool get loading; Object? get error;
/// Create a copy of FolderState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FolderStateCopyWith<FolderState> get copyWith => _$FolderStateCopyWithImpl<FolderState>(this as FolderState, _$identity);





@override
String toString() {
  return 'FolderState(trail: $trail, items: $items, loading: $loading, error: $error)';
}


}

/// @nodoc
abstract mixin class $FolderStateCopyWith<$Res>  {
  factory $FolderStateCopyWith(FolderState value, $Res Function(FolderState) _then) = _$FolderStateCopyWithImpl;
@useResult
$Res call({
 List<PcFolder> trail, List<PcFolder> items, bool loading, Object? error
});




}
/// @nodoc
class _$FolderStateCopyWithImpl<$Res>
    implements $FolderStateCopyWith<$Res> {
  _$FolderStateCopyWithImpl(this._self, this._then);

  final FolderState _self;
  final $Res Function(FolderState) _then;

/// Create a copy of FolderState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? trail = null,Object? items = null,Object? loading = null,Object? error = freezed,}) {
  return _then(_self.copyWith(
trail: null == trail ? _self.trail : trail // ignore: cast_nullable_to_non_nullable
as List<PcFolder>,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<PcFolder>,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,
  ));
}

}


/// Adds pattern-matching-related methods to [FolderState].
extension FolderStatePatterns on FolderState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FolderState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FolderState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FolderState value)  $default,){
final _that = this;
switch (_that) {
case _FolderState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FolderState value)?  $default,){
final _that = this;
switch (_that) {
case _FolderState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PcFolder> trail,  List<PcFolder> items,  bool loading,  Object? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FolderState() when $default != null:
return $default(_that.trail,_that.items,_that.loading,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PcFolder> trail,  List<PcFolder> items,  bool loading,  Object? error)  $default,) {final _that = this;
switch (_that) {
case _FolderState():
return $default(_that.trail,_that.items,_that.loading,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PcFolder> trail,  List<PcFolder> items,  bool loading,  Object? error)?  $default,) {final _that = this;
switch (_that) {
case _FolderState() when $default != null:
return $default(_that.trail,_that.items,_that.loading,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _FolderState extends FolderState {
  const _FolderState({this.trail = const <PcFolder>[], this.items = const <PcFolder>[], this.loading = false, this.error}): super._();
  

/// The folders walked into, from a workspace down; empty at the top.
@override@JsonKey() final  List<PcFolder> trail;
@override@JsonKey() final  List<PcFolder> items;
@override@JsonKey() final  bool loading;
@override final  Object? error;

/// Create a copy of FolderState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FolderStateCopyWith<_FolderState> get copyWith => __$FolderStateCopyWithImpl<_FolderState>(this, _$identity);





@override
String toString() {
  return 'FolderState(trail: $trail, items: $items, loading: $loading, error: $error)';
}


}

/// @nodoc
abstract mixin class _$FolderStateCopyWith<$Res> implements $FolderStateCopyWith<$Res> {
  factory _$FolderStateCopyWith(_FolderState value, $Res Function(_FolderState) _then) = __$FolderStateCopyWithImpl;
@override @useResult
$Res call({
 List<PcFolder> trail, List<PcFolder> items, bool loading, Object? error
});




}
/// @nodoc
class __$FolderStateCopyWithImpl<$Res>
    implements _$FolderStateCopyWith<$Res> {
  __$FolderStateCopyWithImpl(this._self, this._then);

  final _FolderState _self;
  final $Res Function(_FolderState) _then;

/// Create a copy of FolderState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? trail = null,Object? items = null,Object? loading = null,Object? error = freezed,}) {
  return _then(_FolderState(
trail: null == trail ? _self.trail : trail // ignore: cast_nullable_to_non_nullable
as List<PcFolder>,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<PcFolder>,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error ,
  ));
}


}

// dart format on
