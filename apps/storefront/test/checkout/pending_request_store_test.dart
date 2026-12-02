// One request id per cart content (CLAUDE.md 5.2 step 1).
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/features/checkout/data/pending_request_store.dart';

import '../helpers/fakes.dart';

void main() {
  late InMemoryKeyValueStore store;
  late PendingRequestStore requests;

  setUp(() {
    store = InMemoryKeyValueStore();
    requests = PendingRequestStore(store);
  });

  test('the same content keeps its id; new content gets a new one', () {
    final first = requests.idFor('hash-a');
    expect(first, matches(RegExp(r'^[a-z0-9]{20}$')));
    expect(requests.idFor('hash-a'), first);
    expect(requests.load(), (id: first, hash: 'hash-a'));

    final second = requests.idFor('hash-b');
    expect(second, isNot(first));
    expect(requests.load(), (id: second, hash: 'hash-b'));
  });

  test('clear forgets the request; a corrupt entry reads as none', () {
    requests.idFor('hash-a');
    requests.clear();
    expect(requests.load(), isNull);

    store.values['pendingRequest.v1'] = '{not json';
    expect(requests.load(), isNull);
    expect(requests.idFor('hash-a'), hasLength(20));
  });
}
