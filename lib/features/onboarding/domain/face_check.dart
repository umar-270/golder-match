enum FaceStage { ready, centering, moveCloser, holdStill, verifying, success }

class FaceProgress {
  const FaceProgress(this.stage, [this.progress = 0]);
  final FaceStage stage;
  final double progress;
}

abstract class FaceCheckRepository {
  /// Walks through one liveness check.
  Stream<FaceProgress> run();
}
