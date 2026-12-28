import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';

class _Store extends Fake implements CredentialRepository {}

const cartPatch = '''
@@ -12,9 +12,12 @@ class CartTotal {
 class CartTotal {
   final List<CartItem> items;

-  int total() {
-    return items.fold(0, (sum, i) => sum + i.price);
+  /// What the customer pays, shipping included.
+  int total({required Shipping shipping}) {
+    final goods = items.fold(0, (sum, i) => sum + i.price * i.count);
+    if (goods >= freeShippingFrom) return goods;
+    return goods + shipping.cost;
   }
 }
@@ -48,4 +51,5 @@ class Discounts {
 int discount(int goods, Coupon? coupon) {
   if (coupon == null) return 0;
+  if (coupon.expired) return 0;
   return goods * coupon.percent ~/ 100;
 }
''';
const shippingPatch = '''
@@ -0,0 +1,8 @@
+/// Orders from this amount on are sent for free.
+const freeShippingFrom = 250000;
+
+class Shipping {
+  const Shipping(this.city, this.cost);
+  final String city;
+  final int cost;
+}
''';
const testPatch = '''
@@ -20,5 +20,6 @@ void main() {
 test('total includes shipping', () {
-  expect(cart.total(), 45000);
+  const near = Shipping('Bandung', 9000);
+  expect(cart.total(shipping: near), 54000);
 });
''';

/// A PC with three files an agent changed, deciding as the real one does.
class EditsPc extends TerminalCubit {
  EditsPc({String status = 'idle', bool edits = true}) : super(_Store()) {
    emit(
      TerminalState(
        phase: ConnectionPhase.connected,
        capabilities: {'file_diff', if (edits) 'agent_edits_v1'},
        sessions: [
          TerminalSession.fromJson({
            'id': 's',
            'title': 'Ongkir di keranjang',
            'agent': 'claude',
            'workspace': 'toko',
            'cwd': 'D:/toko',
            'state': status,
            'alive': true,
          }),
        ],
      ),
    );
  }

  final asked = <String>[];
  final decisions = <Json>[];
  bool locked = false;
  int others = 0;

  /// Refused as many times, as while another request runs.
  int refusals = 0;
  int _running = 0;
  final files = <Json>[
    _row('lib/cart/cart_total.dart', cartPatch),
    _row('lib/cart/shipping.dart', shippingPatch, state: 'new'),
    _row('test/cart/cart_total_test.dart', testPatch),
  ];

  static Json _row(String path, String patch, {String state = 'edit'}) => {
    'path': path,
    'state': state,
    'patch': patch,
    'first': patch,
    'add': RegExp(r'^\+', multiLine: true).allMatches(patch).length,
    'del': RegExp('^-', multiLine: true).allMatches(patch).length,
    'did': '',
    'can_revert': true,
  };

  static List<String> _parts(Object? patch) => [
    for (final part in '$patch'.split(RegExp('^(?=@@ )', multiLine: true)))
      if (part.isNotEmpty) part,
  ];

  Json _list([int left = 0]) => {
    'files': [
      for (final f in files)
        {...f, 'stamp': '${f['patch'].hashCode}'}
          ..remove('patch')
          ..remove('first'),
    ],
    'turns': [
      {
        'turn': 'b',
        'files': files.length,
        'waiting': files.where((f) => f['did'] == '').length,
        'kept': files.where((f) => f['did'] == 'kept').length,
        'reverted': files.where((f) => f['did'] == 'reverted').length,
      },
    ],
    'locked': locked,
    'others': others,
    'left': left,
  };

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    asked.add(type);
    if (_running != 0) throw StateError('the PC answers one at a time');
    _running++;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    _running--;
    if (refusals > 0) {
      refusals--;
      throw StateError('Tinjauan lain masih berjalan. Coba lagi.');
    }
    final path = params['path'];
    switch (type) {
      case 'edits':
        return _list();
      case 'edit_diff':
        final f = files.firstWhere((f) => f['path'] == path);
        return {
          'patch': f['patch'],
          'stamp': '${f['patch'].hashCode}',
          'parts': f['did'] == '' && f['changed'] != true,
          if (f['changed'] == true) 'newer': '@@ -14 +14 @@\n-old\n+mine\n',
        };
      case 'edit_decide':
        decisions.add(params);
        var left = 0;
        for (final f in files) {
          if (path == null ? f['did'] != '' : f['path'] != path) continue;
          final parts = _parts(f['patch']);
          if (params['action'] == 'undo') {
            f
              ..['did'] = ''
              ..['touched'] = false
              ..['patch'] = f['first'];
          } else if (params['part'] != null && parts.length > 1) {
            parts.removeAt(params['part'] as int);
            f
              ..['patch'] = parts.join()
              ..['touched'] = true;
          } else if (params['action'] == 'revert' &&
              f['changed'] == true &&
              params['force'] != true) {
            if (path != null) throw StateError('changed');
            left++;
          } else {
            f
              ..['did'] = params['action'] == 'keep' ? 'kept' : 'reverted'
              ..['changed'] = false;
          }
        }
        return _list(left);
      case 'files':
        return {
          'changes': [
            {'path': 'lib/cart/cart_total.dart', 'status': 'M'},
            {'path': 'pubspec.lock', 'status': 'M'},
          ],
        };
      case 'file_diff':
        return {'patch': cartPatch};
    }
    return const {};
  }
}
