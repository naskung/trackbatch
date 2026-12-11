import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/features/site/bloc/chat_cubit.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';

import '../../helpers/fakes.dart';

void main() {
  ChatCubit cubitFor(
    FakeChatRepository repository, {
    bool Function()? isVisible,
  }) => ChatCubit(
    repository,
    openInterval: const Duration(seconds: 5),
    closedInterval: const Duration(seconds: 30),
    isVisible: isVisible ?? () => true,
  );

  testWidgets('a visitor without a conversation is not polled', (tester) async {
    final repository = FakeChatRepository();
    final cubit = cubitFor(repository)..start(active: false);
    await tester.pump(const Duration(minutes: 2));
    expect(cubit.state.enabled, isTrue);
    expect(repository.reads, isEmpty);

    cubit.openPanel();
    await tester.pump();
    expect(repository.reads, [0]);
    await tester.pump(const Duration(seconds: 30));
    expect(repository.reads, [0]);
    await cubit.close();
  });

  testWidgets('a reply while the panel is closed marks it unread', (
    tester,
  ) async {
    final repository = FakeChatRepository(active: true);
    final cubit = cubitFor(repository)..start(active: true);
    await tester.pump();
    expect(repository.reads, [0]);
    expect(cubit.state.unread, isFalse);

    repository.reply('สวัสดีครับ');
    await tester.pump(const Duration(seconds: 30));
    expect(repository.reads, [0, 0]);
    expect(cubit.state.unread, isTrue);
    expect(cubit.state.messages.single.body, 'สวัสดีครับ');

    cubit.openPanel();
    await tester.pump();
    expect(cubit.state.unread, isFalse);
    expect(repository.reads.last, 1);

    repository.reply('มีอะไรให้ช่วยไหมครับ');
    await tester.pump(const Duration(seconds: 5));
    expect(cubit.state.unread, isFalse);
    expect(cubit.state.messages, hasLength(2));
    await cubit.close();
  });

  testWidgets('sending starts polling and keeps messages in order', (
    tester,
  ) async {
    final repository = FakeChatRepository();
    final cubit =
        cubitFor(repository)
          ..start(active: false)
          ..openPanel();
    await tester.pump();

    expect(await cubit.send('   '), isFalse);
    expect(await cubit.send(' อยากสอบถามครับ '), isTrue);
    expect(repository.sent, ['อยากสอบถามครับ']);
    expect(cubit.state.active, isTrue);
    expect(cubit.state.messages.single.fromTeam, isFalse);

    repository.reply('ได้เลยครับ');
    await tester.pump(const Duration(seconds: 5));
    expect([for (final m in cubit.state.messages) m.id], [1, 2]);
    expect(cubit.state.messages.last.fromTeam, isTrue);
    await cubit.close();
  });

  testWidgets('a refused message shows why and the next one clears it', (
    tester,
  ) async {
    final repository = FakeChatRepository()..failNext = ChatSendError.tooFast;
    final cubit = cubitFor(repository)..start(active: false);

    expect(await cubit.send('hi'), isFalse);
    expect(cubit.state.error, ChatSendError.tooFast);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.messages, isEmpty);

    expect(await cubit.send('hi again'), isTrue);
    expect(cubit.state.error, isNull);
    await cubit.close();
  });

  testWidgets('a hidden page is not polled', (tester) async {
    var visible = false;
    final repository = FakeChatRepository(active: true);
    final cubit = cubitFor(repository, isVisible: () => visible)
      ..start(active: true);
    await tester.pump(const Duration(minutes: 2));
    expect(repository.reads, isEmpty);

    visible = true;
    cubit.resumed();
    await tester.pump();
    expect(repository.reads, [0]);
    await cubit.close();
    await tester.pump(const Duration(minutes: 2));
    expect(repository.reads, [0]);
  });
}
