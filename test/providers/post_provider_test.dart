import 'package:flutter_test/flutter_test.dart';
import 'package:sunite/providers/post_provider.dart';

import '../helpers/fake_post_service.dart';

void main() {
  test('posts load again after logging out and back in', () async {
    // The first load fails, like Firestore after the user logged out
    final service = FakePostService(posts: [testPost()])..failLoading = true;
    final provider = PostProvider(service, FakeBoardFilterService());

    provider.setUser('uid-ece');
    await pumpEventQueue();
    expect(provider.latestError, isNotNull);

    service.failLoading = false;
    provider.setUser(null);
    provider.setUser('uid-ece');
    await pumpEventQueue();

    expect(provider.latestError, isNull);
    expect(provider.latestPosts, hasLength(1));
    provider.dispose();
  });

  test('nothing loads while nobody is signed in', () async {
    final provider = PostProvider(FakePostService(), FakeBoardFilterService());
    await pumpEventQueue();

    expect(provider.isLoadingLatest, isTrue);
    expect(provider.latestPosts, isEmpty);
    provider.dispose();
  });
}
