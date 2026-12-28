// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'github_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GithubState {

/// The project it is about; empty while no PC is connected.
 String get root; bool get online;/// The PC can read GitHub.
 bool get supported; GithubCounts get counts; Map<GithubList, List<GithubRow>> get rows; Set<GithubList> get loading;/// Why the last question failed.
 Object? get error;
/// Create a copy of GithubState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GithubStateCopyWith<GithubState> get copyWith => _$GithubStateCopyWithImpl<GithubState>(this as GithubState, _$identity);





@override
String toString() {
  return 'GithubState(root: $root, online: $online, supported: $supported, counts: $counts, rows: $rows, loading: $loading, error: $error)';
}


}

/// @nodoc
abstract mixin class $GithubStateCopyWith<$Res>  {
  factory $GithubStateCopyWith(GithubState value, $Res Function(GithubState) _then) = _$GithubStateCopyWithImpl;
@useResult
$Res call({
 String root, bool online, bool supported, GithubCounts counts, Map<GithubList, List<GithubRow>> rows, Set<GithubList> loading, Object? error
});




}
/// @nodoc
class _$GithubStateCopyWithImpl<$Res>
    implements $GithubStateCopyWith<$Res> {
  _$GithubStateCopyWithImpl(this._self, this._then);

  final GithubState _self;
  final $Res Function(GithubState) _then;

/// Create a copy of GithubState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? root = null,Object? online = null,Object? supported = null,Object? counts = null,Object? rows = null,Object? loading = null,Object? error = freezed,}) {
  return _then(_self.copyWith(
root: null == root ? _self.root : root // ignore: cast_nullable_to_non_nullable
as String,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,supported: null == supported ? _self.supported : supported // ignore: cast_nullable_to_non_nullable
as bool,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as GithubCounts,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as Map<GithubList, List<GithubRow>>,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as Set<GithubList>,error: freezed == error ? _self.error : error ,
  ));
}

}


/// Adds pattern-matching-related methods to [GithubState].
extension GithubStatePatterns on GithubState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GithubState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GithubState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GithubState value)  $default,){
final _that = this;
switch (_that) {
case _GithubState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GithubState value)?  $default,){
final _that = this;
switch (_that) {
case _GithubState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String root,  bool online,  bool supported,  GithubCounts counts,  Map<GithubList, List<GithubRow>> rows,  Set<GithubList> loading,  Object? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GithubState() when $default != null:
return $default(_that.root,_that.online,_that.supported,_that.counts,_that.rows,_that.loading,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String root,  bool online,  bool supported,  GithubCounts counts,  Map<GithubList, List<GithubRow>> rows,  Set<GithubList> loading,  Object? error)  $default,) {final _that = this;
switch (_that) {
case _GithubState():
return $default(_that.root,_that.online,_that.supported,_that.counts,_that.rows,_that.loading,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String root,  bool online,  bool supported,  GithubCounts counts,  Map<GithubList, List<GithubRow>> rows,  Set<GithubList> loading,  Object? error)?  $default,) {final _that = this;
switch (_that) {
case _GithubState() when $default != null:
return $default(_that.root,_that.online,_that.supported,_that.counts,_that.rows,_that.loading,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _GithubState extends GithubState {
  const _GithubState({this.root = '', this.online = false, this.supported = false, this.counts = const GithubCounts(), final  Map<GithubList, List<GithubRow>> rows = const <GithubList, List<GithubRow>>{}, final  Set<GithubList> loading = const <GithubList>{}, this.error}): _rows = rows,_loading = loading,super._();
  

/// The project it is about; empty while no PC is connected.
@override@JsonKey() final  String root;
@override@JsonKey() final  bool online;
/// The PC can read GitHub.
@override@JsonKey() final  bool supported;
@override@JsonKey() final  GithubCounts counts;
 final  Map<GithubList, List<GithubRow>> _rows;
@override@JsonKey() Map<GithubList, List<GithubRow>> get rows {
  if (_rows is EqualUnmodifiableMapView) return _rows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_rows);
}

 final  Set<GithubList> _loading;
@override@JsonKey() Set<GithubList> get loading {
  if (_loading is EqualUnmodifiableSetView) return _loading;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_loading);
}

/// Why the last question failed.
@override final  Object? error;

/// Create a copy of GithubState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GithubStateCopyWith<_GithubState> get copyWith => __$GithubStateCopyWithImpl<_GithubState>(this, _$identity);





@override
String toString() {
  return 'GithubState(root: $root, online: $online, supported: $supported, counts: $counts, rows: $rows, loading: $loading, error: $error)';
}


}

/// @nodoc
abstract mixin class _$GithubStateCopyWith<$Res> implements $GithubStateCopyWith<$Res> {
  factory _$GithubStateCopyWith(_GithubState value, $Res Function(_GithubState) _then) = __$GithubStateCopyWithImpl;
@override @useResult
$Res call({
 String root, bool online, bool supported, GithubCounts counts, Map<GithubList, List<GithubRow>> rows, Set<GithubList> loading, Object? error
});




}
/// @nodoc
class __$GithubStateCopyWithImpl<$Res>
    implements _$GithubStateCopyWith<$Res> {
  __$GithubStateCopyWithImpl(this._self, this._then);

  final _GithubState _self;
  final $Res Function(_GithubState) _then;

/// Create a copy of GithubState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? root = null,Object? online = null,Object? supported = null,Object? counts = null,Object? rows = null,Object? loading = null,Object? error = freezed,}) {
  return _then(_GithubState(
root: null == root ? _self.root : root // ignore: cast_nullable_to_non_nullable
as String,online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,supported: null == supported ? _self.supported : supported // ignore: cast_nullable_to_non_nullable
as bool,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as GithubCounts,rows: null == rows ? _self._rows : rows // ignore: cast_nullable_to_non_nullable
as Map<GithubList, List<GithubRow>>,loading: null == loading ? _self._loading : loading // ignore: cast_nullable_to_non_nullable
as Set<GithubList>,error: freezed == error ? _self.error : error ,
  ));
}


}

// dart format on
