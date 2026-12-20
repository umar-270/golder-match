import '../domain/face_check.dart';

/// No camera is read: the stages are played on a timer.
class DummyFaceCheck implements FaceCheckRepository {
  @override
  Stream<FaceProgress> run() async* {
    Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
    yield const FaceProgress(FaceStage.centering);
    await wait(1300);
    for (var i = 0; i <= 10; i++) {
      yield FaceProgress(FaceStage.moveCloser, i / 10);
      await wait(180);
    }
    for (var i = 0; i < 6; i++) {
      yield FaceProgress(FaceStage.holdStill, i / 6);
      await wait(320);
    }
    yield const FaceProgress(FaceStage.verifying);
    await wait(1500);
    yield const FaceProgress(FaceStage.success, 1);
  }
}
